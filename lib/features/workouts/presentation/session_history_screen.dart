import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/format.dart';
import '../../../core/widgets/empty_state.dart';
import '../data/session_repository.dart';

/// Past workout sessions.
class SessionHistoryScreen extends ConsumerWidget {
  const SessionHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(sessionHistoryProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Verlauf')),
      body: history.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Fehler: $e')),
        data: (list) => list.isEmpty
            ? const EmptyState(
                icon: Icons.history,
                message: 'Noch keine Trainingseinheiten.',
              )
            : ListView.builder(
                itemCount: list.length,
                itemBuilder: (context, i) {
                  final s = list[i];
                  final started = DateTime.fromMillisecondsSinceEpoch(
                    s.startedAt,
                  );
                  final subtitle = s.endedAt == null
                      ? '${fmtDate(started)} · läuft'
                      : '${fmtDate(started)} · '
                            '${fmtDuration((s.endedAt! - s.startedAt) ~/ 1000)}';
                  return ListTile(
                    leading: const Icon(Icons.fitness_center),
                    title: Text(s.name),
                    subtitle: Text(subtitle),
                    onTap: () => context.push('/workouts/session/${s.id}'),
                  );
                },
              ),
      ),
    );
  }
}
