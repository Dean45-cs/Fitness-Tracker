import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/database/tables.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/empty_state.dart';
import '../data/activity_repository.dart';

/// Lists runs/cardio activities (Strava-imported or manual).
class ActivityListScreen extends ConsumerWidget {
  const ActivityListScreen({super.key});

  static IconData _icon(ActivityType type) => switch (type) {
    ActivityType.run => Icons.directions_run,
    ActivityType.ride => Icons.directions_bike,
    ActivityType.walk => Icons.directions_walk,
    ActivityType.other => Icons.fitness_center,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activities = ref.watch(activitiesProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Aktivität'),
        actions: [
          IconButton(
            tooltip: 'Strava',
            icon: const Icon(Icons.cloud_sync_outlined),
            onPressed: () => context.push('/activities/strava'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/activities/add'),
        icon: const Icon(Icons.add),
        label: const Text('Lauf'),
      ),
      body: activities.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Fehler: $e')),
        data: (list) => list.isEmpty
            ? const EmptyState(
                icon: Icons.directions_run,
                message:
                    'Noch keine Aktivitäten.\n'
                    'Trage einen Lauf ein oder importiere aus Strava.',
              )
            : ListView.builder(
                itemCount: list.length,
                itemBuilder: (context, i) {
                  final a = list[i];
                  return Dismissible(
                    key: ValueKey(a.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      color: Theme.of(context).colorScheme.errorContainer,
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 24),
                      child: const Icon(Icons.delete_outline),
                    ),
                    onDismissed: (_) =>
                        ref.read(activityRepositoryProvider).delete(a.id),
                    child: ListTile(
                      isThreeLine: true,
                      leading: Icon(_icon(a.type)),
                      title: Text(a.name),
                      subtitle: Text(
                        '${fmtDistance(a.distanceM)} · '
                        '${fmtDuration(a.durationS)} · '
                        '${fmtPace(a.distanceM, a.durationS)}\n'
                        '${fmtDate(DateTime.fromMillisecondsSinceEpoch(a.startedAt))}',
                      ),
                      trailing: _SourceChip(source: a.source),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class _SourceChip extends StatelessWidget {
  const _SourceChip({required this.source});

  final ActivitySource source;

  @override
  Widget build(BuildContext context) {
    final isStrava = source == ActivitySource.strava;
    return Chip(
      visualDensity: VisualDensity.compact,
      label: Text(isStrava ? 'Strava' : 'manuell'),
    );
  }
}
