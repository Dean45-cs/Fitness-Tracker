import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/section_card.dart';
import '../data/exercise_repository.dart';
import '../data/plan_repository.dart';
import '../data/session_repository.dart';

final _sessionProvider = FutureProvider.family<WorkoutSession?, String>((
  ref,
  id,
) {
  return ref.watch(sessionRepositoryProvider).getById(id);
});

/// Live workout logger: log sets per exercise, optionally guided by a plan.
class ActiveSessionScreen extends ConsumerWidget {
  const ActiveSessionScreen({required this.sessionId, super.key});

  final String sessionId;

  Future<void> _finish(BuildContext context, WidgetRef ref) async {
    await ref.read(sessionRepositoryProvider).finish(sessionId);
    if (context.mounted) context.pop();
  }

  Future<void> _addSet(
    BuildContext context,
    WidgetRef ref,
    List<Exercise> exercises, {
    Exercise? prefill,
    int reps = 10,
    double weight = 0,
  }) async {
    if (exercises.isEmpty) return;
    var exercise = prefill ?? exercises.first;
    final repsCtrl = TextEditingController(text: reps > 0 ? '$reps' : '');
    final weightCtrl = TextEditingController(
      text: weight > 0 ? weight.toStringAsFixed(1) : '',
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (prefill == null)
                DropdownButtonFormField<Exercise>(
                  initialValue: exercise,
                  decoration: const InputDecoration(labelText: 'Übung'),
                  items: [
                    for (final e in exercises)
                      DropdownMenuItem(value: e, child: Text(e.name)),
                  ],
                  onChanged: (v) => setSheet(() => exercise = v ?? exercise),
                )
              else
                Text(exercise.name, style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: repsCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Wiederholungen',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: weightCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Gewicht (kg)',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  final r = int.tryParse(repsCtrl.text.trim()) ?? 0;
                  final w =
                      double.tryParse(
                        weightCtrl.text.trim().replaceAll(',', '.'),
                      ) ??
                      0;
                  if (r <= 0) return;
                  final sets =
                      ref.read(sessionSetsProvider(sessionId)).valueOrNull ??
                      const [];
                  final idx =
                      sets.where((s) => s.exerciseId == exercise.id).length + 1;
                  Navigator.pop(ctx);
                  ref
                      .read(sessionRepositoryProvider)
                      .logSet(
                        sessionId: sessionId,
                        exerciseId: exercise.id,
                        setIndex: idx,
                        reps: r,
                        weight: w,
                      );
                },
                child: const Text('Satz speichern'),
              ),
            ],
          ),
        ),
      ),
    );

    repsCtrl.dispose();
    weightCtrl.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionAsync = ref.watch(_sessionProvider(sessionId));
    final exercises = ref.watch(exercisesProvider).valueOrNull ?? const [];
    final setsAsync = ref.watch(sessionSetsProvider(sessionId));
    final exById = {for (final e in exercises) e.id: e};

    final session = sessionAsync.valueOrNull;
    final planId = session?.planId;

    return Scaffold(
      appBar: AppBar(
        title: Text(session?.name ?? 'Training'),
        actions: [
          TextButton(
            onPressed: () => _finish(context, ref),
            child: const Text('Beenden'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addSet(context, ref, exercises),
        icon: const Icon(Icons.add),
        label: const Text('Satz'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          if (planId != null)
            _PlanTargets(
              planId: planId,
              exById: exById,
              onAdd: (ex, reps, weight) => _addSet(
                context,
                ref,
                exercises,
                prefill: ex,
                reps: reps,
                weight: weight,
              ),
            ),
          setsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('Fehler: $e'),
            data: (sets) => _SetLogList(
              sets: sets,
              exById: exById,
              onDelete: (id) =>
                  ref.read(sessionRepositoryProvider).deleteSet(id),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanTargets extends ConsumerWidget {
  const _PlanTargets({
    required this.planId,
    required this.exById,
    required this.onAdd,
  });

  final String planId;
  final Map<String, Exercise> exById;
  final void Function(Exercise exercise, int reps, double weight) onAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final targets = ref.watch(planExercisesProvider(planId));
    return targets.when(
      loading: () => const SizedBox.shrink(),
      error: (e, _) => const SizedBox.shrink(),
      data: (list) {
        if (list.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: SectionCard(
            title: 'Plan',
            child: Column(
              children: [
                for (final pe in list)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(exById[pe.exerciseId]?.name ?? 'Übung'),
                    subtitle: Text(
                      '${pe.targetSets} × ${pe.targetReps}'
                      '${pe.targetWeight != null ? ' @ ${pe.targetWeight} kg' : ''}',
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.add_circle_outline),
                      onPressed: () {
                        final ex = exById[pe.exerciseId];
                        if (ex == null) return;
                        onAdd(ex, pe.targetReps, pe.targetWeight ?? 0);
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SetLogList extends StatelessWidget {
  const _SetLogList({
    required this.sets,
    required this.exById,
    required this.onDelete,
  });

  final List<SetLog> sets;
  final Map<String, Exercise> exById;
  final void Function(String id) onDelete;

  @override
  Widget build(BuildContext context) {
    if (sets.isEmpty) {
      return const Padding(
        padding: EdgeInsets.only(top: 32),
        child: Center(child: Text('Noch keine Sätze protokolliert.')),
      );
    }

    // Group by exercise, preserving first-seen order.
    final order = <String>[];
    final grouped = <String, List<SetLog>>{};
    for (final s in sets) {
      grouped
          .putIfAbsent(s.exerciseId, () {
            order.add(s.exerciseId);
            return [];
          })
          .add(s);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final exId in order) ...[
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 4),
            child: Text(
              exById[exId]?.name ?? 'Übung',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          for (final s in grouped[exId]!)
            Dismissible(
              key: ValueKey(s.id),
              direction: DismissDirection.endToStart,
              background: Container(
                color: Theme.of(context).colorScheme.errorContainer,
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 24),
                child: const Icon(Icons.delete_outline),
              ),
              onDismissed: (_) => onDelete(s.id),
              child: ListTile(
                dense: true,
                leading: CircleAvatar(child: Text('${s.setIndex}')),
                title: Text('${s.reps} Wdh. × ${fmtKg(s.weight)}'),
              ),
            ),
        ],
      ],
    );
  }
}
