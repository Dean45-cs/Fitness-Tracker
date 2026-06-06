import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/labels.dart';
import '../../../core/widgets/empty_state.dart';
import '../data/exercise_repository.dart';
import '../data/plan_repository.dart';
import '../data/session_repository.dart';

/// Edit a plan's exercises and their target sets/reps, then start a session.
class PlanEditorScreen extends ConsumerWidget {
  const PlanEditorScreen({required this.planId, super.key});

  final String planId;

  Future<void> _addExercise(BuildContext context, WidgetRef ref) async {
    final exercises = ref.read(exercisesProvider).valueOrNull ?? const [];
    if (exercises.isEmpty) return;

    final picked = await showModalBottomSheet<Exercise>(
      context: context,
      builder: (ctx) => ListView(
        children: [
          for (final e in exercises)
            ListTile(
              title: Text(e.name),
              subtitle: Text('${e.category.label} · ${e.primaryMuscle.label}'),
              onTap: () => Navigator.pop(ctx, e),
            ),
        ],
      ),
    );
    if (picked == null || !context.mounted) return;

    final setsCtrl = TextEditingController(text: '3');
    final repsCtrl = TextEditingController(text: '10');
    final weightCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(picked.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: setsCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Sätze'),
            ),
            TextField(
              controller: repsCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Wiederholungen'),
            ),
            TextField(
              controller: weightCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Gewicht (kg, optional)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hinzufügen'),
          ),
        ],
      ),
    );

    final sets = int.tryParse(setsCtrl.text.trim()) ?? 3;
    final reps = int.tryParse(repsCtrl.text.trim()) ?? 10;
    final weight = double.tryParse(weightCtrl.text.trim().replaceAll(',', '.'));
    setsCtrl.dispose();
    repsCtrl.dispose();
    weightCtrl.dispose();

    if (ok == true) {
      await ref
          .read(planRepositoryProvider)
          .addExercise(
            planId: planId,
            exerciseId: picked.id,
            targetSets: sets,
            targetReps: reps,
            targetWeight: weight,
          );
    }
  }

  Future<void> _start(
    BuildContext context,
    WidgetRef ref,
    WorkoutPlan plan,
  ) async {
    final session = await ref
        .read(sessionRepositoryProvider)
        .startFromPlan(plan);
    if (context.mounted) context.push('/workouts/session/${session.id}');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plansAsync = ref.watch(plansProvider);
    final exercisesAsync = ref.watch(exercisesProvider);
    final planExercises = ref.watch(planExercisesProvider(planId));

    WorkoutPlan? plan;
    for (final p in plansAsync.valueOrNull ?? const <WorkoutPlan>[]) {
      if (p.id == planId) {
        plan = p;
        break;
      }
    }
    final nameById = {
      for (final e in exercisesAsync.valueOrNull ?? const []) e.id: e.name,
    };

    return Scaffold(
      appBar: AppBar(title: Text(plan?.name ?? 'Plan')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addExercise(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Übung'),
      ),
      body: planExercises.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Fehler: $e')),
        data: (list) => Column(
          children: [
            Expanded(
              child: list.isEmpty
                  ? const EmptyState(
                      icon: Icons.fitness_center,
                      message:
                          'Noch keine Übungen.\n'
                          'Füge Übungen mit Zielvorgaben hinzu.',
                    )
                  : ListView(
                      children: [
                        for (final pe in list)
                          Dismissible(
                            key: ValueKey(pe.id),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              color: Theme.of(
                                context,
                              ).colorScheme.errorContainer,
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 24),
                              child: const Icon(Icons.delete_outline),
                            ),
                            onDismissed: (_) => ref
                                .read(planRepositoryProvider)
                                .removePlanExercise(pe.id),
                            child: ListTile(
                              title: Text(nameById[pe.exerciseId] ?? 'Übung'),
                              subtitle: Text(
                                '${pe.targetSets} × ${pe.targetReps}'
                                '${pe.targetWeight != null ? ' @ ${pe.targetWeight} kg' : ''}',
                              ),
                            ),
                          ),
                      ],
                    ),
            ),
            if (plan != null)
              Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton.icon(
                  onPressed: () => _start(context, ref, plan!),
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Training starten'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
