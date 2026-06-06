import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/section_card.dart';
import '../data/activity_repository.dart';
import '../data/strava_service.dart';

/// Connect to Strava (OAuth) and import activities.
class StravaConnectScreen extends ConsumerStatefulWidget {
  const StravaConnectScreen({super.key});

  @override
  ConsumerState<StravaConnectScreen> createState() =>
      _StravaConnectScreenState();
}

class _StravaConnectScreenState extends ConsumerState<StravaConnectScreen> {
  bool _busy = false;

  void _snack(String message) {
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _connect() async {
    setState(() => _busy = true);
    try {
      await ref.read(stravaServiceProvider).connect();
      ref.invalidate(stravaConnectedProvider);
      await _import();
    } on StravaException catch (e) {
      _snack(e.message);
    } on Object catch (e) {
      _snack('Fehler: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _import() async {
    try {
      final count = await ref
          .read(activityRepositoryProvider)
          .importFromStrava();
      _snack(
        count == 0
            ? 'Keine neuen Aktivitäten'
            : '$count Aktivitäten importiert',
      );
    } on StravaException catch (e) {
      _snack(e.message);
    }
  }

  Future<void> _runImport() async {
    setState(() => _busy = true);
    await _import();
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _disconnect() async {
    await ref.read(stravaServiceProvider).disconnect();
    ref.invalidate(stravaConnectedProvider);
    _snack('Strava getrennt');
  }

  @override
  Widget build(BuildContext context) {
    final configured = ref.read(stravaServiceProvider).isConfigured;
    final connected = ref.watch(stravaConnectedProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Strava')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SectionCard(
            title: 'Strava-Import',
            child: Text(
              'Zeichne Läufe in Strava auf und importiere sie hier. Strava '
              'übernimmt das GPS-Tracking, dein Fortschritt erscheint in der App.',
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: 'Wichtig',
            child: Text(
              'Seit 01.06.2026 ist für den Strava-API-Zugriff ein '
              'kostenpflichtiges Strava-Abo nötig. Außerdem dürfen '
              'Strava-Daten nicht in KI-Funktionen verwendet werden – '
              'importierte Aktivitäten sind dafür markiert.',
              style: TextStyle(color: Theme.of(context).colorScheme.outline),
            ),
          ),
          const SizedBox(height: 12),
          if (_busy) const LinearProgressIndicator(),
          const SizedBox(height: 12),
          if (!configured)
            const SectionCard(
              title: 'Noch nicht konfiguriert',
              child: Text(
                'Lege unter strava.com/settings/api eine API-Anwendung an und '
                'starte die App mit:\n\n'
                'flutter run \\\n'
                '  --dart-define=STRAVA_CLIENT_ID=DEINE_ID \\\n'
                '  --dart-define=STRAVA_CLIENT_SECRET=DEIN_SECRET\n\n'
                'Details stehen im README.',
              ),
            )
          else
            connected.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text('Fehler: $e'),
              data: (isConnected) => isConnected
                  ? Column(
                      children: [
                        FilledButton.icon(
                          onPressed: _busy ? null : _runImport,
                          icon: const Icon(Icons.download),
                          label: const Text('Aktivitäten importieren'),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: _busy ? null : _disconnect,
                          icon: const Icon(Icons.link_off),
                          label: const Text('Verbindung trennen'),
                        ),
                      ],
                    )
                  : FilledButton.icon(
                      onPressed: _busy ? null : _connect,
                      icon: const Icon(Icons.link),
                      label: const Text('Mit Strava verbinden'),
                    ),
            ),
        ],
      ),
    );
  }
}
