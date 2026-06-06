/// Strava OAuth configuration.
///
/// Provide the client id/secret of YOUR Strava API application at build time:
///
/// ```sh
/// flutter run \
///   --dart-define=STRAVA_CLIENT_ID=12345 \
///   --dart-define=STRAVA_CLIENT_SECRET=abcdef...
/// ```
///
/// The secret must NOT be committed. For a public release it should live behind
/// a small token-exchange backend instead of shipping in the app (see README).
class StravaConfig {
  const StravaConfig._();

  static const clientId = String.fromEnvironment('STRAVA_CLIENT_ID');
  static const clientSecret = String.fromEnvironment('STRAVA_CLIENT_SECRET');

  /// Custom-scheme deep link registered in AndroidManifest.xml / Info.plist.
  static const redirectScheme = 'fittracker';
  static const redirectUri = 'fittracker://strava-callback';

  static bool get isConfigured =>
      clientId.isNotEmpty && clientSecret.isNotEmpty;
}
