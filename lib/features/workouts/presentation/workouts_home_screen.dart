import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/database/app_database.dart';
import '../../../core/widgets/empty_state.dart';
import '../data/plan_repository.dart';
import '../data/session_repository.dart';

/// Lists reusable training plans and lets the user start a session.
class WorkoutsHomeScreen extends ConsumerWidget {
  const WorkoutsHomeScreen({super.key});

  Future<void> _createPlan(BuildContext context, WidgetRef ref) async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Neuer Plan'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Erstellen'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (name == null || name.isEmpty) return;
    final plan = await ref.read(planRepositoryProvider).createPlan(name: name);
    if (context.mounted) context.push('/workouts/plan/${plan.id}');
  }

  Future<void> _startPlan(
    BuildContext context,
    WidgetRef ref,
    WorkoutPlan plan,
  ) async {
    final session = await ref
        .read(sessionRepositoryProvider)
        .startFromPlan(plan);
    if (context.mounted) context.push('/workouts/session/${session.id}');
  }

  Future<void> _startFree(BuildContext context, WidgetRef ref) async {
    final session = await ref.read(sessionRepositoryProvider).startEmpty();
    if (context.mounted) context.push('/workouts/session/${session.id}');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plans = ref.watch(plansProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Training'),
        actions: [
          IconButton(
            tooltip: 'Übungen',
            icon: const Icon(Icons.list_alt),
            onPressed: () => context.push('/workouts/exercises'),
          ),
          IconButton(
            tooltip: 'Verlauf',
            icon: const Icon(Icons.history),
            onPressed: () => context.push('/workouts/history'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _createPlan(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Plan'),
      ),
      body: plans.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Fehler: $e')),
        data: (list) {
          return ListView(
            padding: const EdgeInsets.only(bottom: 96),
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: OutlinedButton.icon(
                  onPressed: () => _startFree(context, ref),
                  icon: const Icon(Icons.bolt),
                  label: const Text('Freies Training starten'),
                ),
              ),
              if (list.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 48),
                  child: EmptyState(
                    icon: Icons.fitness_center,
                    message:
                        'Noch keine Trainingspläne.\n'
                        'Erstelle einen Plan, den du wiederholen kannst.',
                  ),
                )
              else
                for (final plan in list)
                  ListTile(
                    title: Text(plan.name),
                    subtitle: plan.description == null
                        ? null
                        : Text(plan.description!),
                    onTap: () => context.push('/workouts/plan/${plan.id}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Starten',
                          icon: const Icon(Icons.play_arrow),
                          onPressed: () => _startPlan(context, ref, plan),
                        ),
                        IconButton(
                          tooltip: 'Löschen',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => ref
                              .read(planRepositoryProvider)
                              .deletePlan(plan.id),
                        ),
                      ],
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}
