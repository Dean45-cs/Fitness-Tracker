import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:http/http.dart' as http;

import '../../../core/database/tables.dart';
import 'strava_config.dart';

/// A run/ride as returned by the Strava activities endpoint.
class StravaActivity {
  StravaActivity({
    required this.id,
    required this.name,
    required this.type,
    required this.startedAt,
    required this.distanceM,
    required this.durationS,
    this.elevationGainM,
    this.avgHr,
  });

  final String id;
  final String name;
  final ActivityType type;
  final DateTime startedAt;
  final double distanceM;
  final int durationS;
  final double? elevationGainM;
  final int? avgHr;
}

class StravaException implements Exception {
  const StravaException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Handles Strava OAuth2 (authorize → token → refresh) and activity fetching.
///
/// IMPORTANT (Strava API terms, 2026): a paid Strava subscription is required
/// for Standard-tier API access, and Strava data must NOT be fed into any AI
/// feature. Imported activities are tagged [ActivitySource.strava] so future
/// AI features can hard-filter them.
class StravaService {
  StravaService(this._storage, this._client);

  final FlutterSecureStorage _storage;
  final http.Client _client;

  static const _tokenKey = 'strava_tokens';

  bool get isConfigured => StravaConfig.isConfigured;

  Future<bool> isConnected() async =>
      (await _storage.read(key: _tokenKey)) != null;

  /// Runs the OAuth2 flow and stores the resulting tokens.
  Future<void> connect() async {
    if (!StravaConfig.isConfigured) {
      throw const StravaException(
        'Strava ist nicht konfiguriert. Hinterlege Client-ID und Secret per '
        '--dart-define (siehe README).',
      );
    }
    final authUrl = Uri.https('www.strava.com', '/oauth/authorize', {
      'client_id': StravaConfig.clientId,
      'redirect_uri': StravaConfig.redirectUri,
      'response_type': 'code',
      'approval_prompt': 'auto',
      'scope': 'activity:read',
    });

    final result = await FlutterWebAuth2.authenticate(
      url: authUrl.toString(),
      callbackUrlScheme: StravaConfig.redirectScheme,
    );

    final code = Uri.parse(result).queryParameters['code'];
    if (code == null) {
      throw const StravaException('Keine Strava-Autorisierung erhalten.');
    }

    final res = await _client.post(
      Uri.https('www.strava.com', '/oauth/token'),
      body: {
        'client_id': StravaConfig.clientId,
        'client_secret': StravaConfig.clientSecret,
        'code': code,
        'grant_type': 'authorization_code',
      },
    );
    if (res.statusCode != 200) {
      throw StravaException(
        'Token-Austausch fehlgeschlagen (${res.statusCode}).',
      );
    }
    await _storage.write(key: _tokenKey, value: res.body);
  }

  Future<void> disconnect() => _storage.delete(key: _tokenKey);

  /// Fetches the most recent activities (refreshing the token if needed).
  Future<List<StravaActivity>> fetchActivities({
    int perPage = 30,
    int page = 1,
    int? afterEpochS,
  }) async {
    final token = await _accessToken();
    final uri = Uri.https('www.strava.com', '/api/v3/athlete/activities', {
      'per_page': '$perPage',
      'page': '$page',
      if (afterEpochS != null) 'after': '$afterEpochS',
    });
    final res = await _client.get(
      uri,
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode != 200) {
      throw StravaException(
        'Aktivitäten konnten nicht geladen werden (${res.statusCode}).',
      );
    }
    final list = jsonDecode(res.body) as List<dynamic>;
    return list.map((e) => _mapActivity(e as Map<String, dynamic>)).toList();
  }

  Future<String> _accessToken() async {
    final raw = await _storage.read(key: _tokenKey);
    if (raw == null) {
      throw const StravaException('Nicht mit Strava verbunden.');
    }
    final tokens = jsonDecode(raw) as Map<String, dynamic>;
    final expiresAt = (tokens['expires_at'] as num?)?.toInt() ?? 0;
    final nowS = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    if (expiresAt - 60 > nowS) {
      return tokens['access_token'] as String;
    }

    final res = await _client.post(
      Uri.https('www.strava.com', '/oauth/token'),
      body: {
        'client_id': StravaConfig.clientId,
        'client_secret': StravaConfig.clientSecret,
        'grant_type': 'refresh_token',
        'refresh_token': tokens['refresh_token'] as String,
      },
    );
    if (res.statusCode != 200) {
      throw StravaException(
        'Token-Refresh fehlgeschlagen (${res.statusCode}).',
      );
    }
    await _storage.write(key: _tokenKey, value: res.body);
    return (jsonDecode(res.body) as Map<String, dynamic>)['access_token']
        as String;
  }

  StravaActivity _mapActivity(Map<String, dynamic> j) {
    final typeStr = (j['sport_type'] ?? j['type'] ?? '')
        .toString()
        .toLowerCase();
    final type = switch (typeStr) {
      'run' || 'trailrun' || 'virtualrun' => ActivityType.run,
      'ride' || 'virtualride' || 'mountainbikeride' => ActivityType.ride,
      'walk' || 'hike' => ActivityType.walk,
      _ => ActivityType.other,
    };
    final name = (j['name'] as String?)?.trim();
    return StravaActivity(
      id: '${j['id']}',
      name: (name == null || name.isEmpty) ? 'Strava-Aktivität' : name,
      type: type,
      startedAt:
          DateTime.tryParse('${j['start_date']}')?.toLocal() ?? DateTime.now(),
      distanceM: _asDouble(j['distance']),
      durationS: _asInt(j['moving_time']) ?? 0,
      elevationGainM: j['total_elevation_gain'] == null
          ? null
          : _asDouble(j['total_elevation_gain']),
      avgHr: _asInt(j['average_heartrate']),
    );
  }

  static double _asDouble(Object? v) => v is num ? v.toDouble() : 0;

  static int? _asInt(Object? v) => v is num ? v.toInt() : null;
}
