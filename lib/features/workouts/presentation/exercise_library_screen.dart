import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/tables.dart';
import '../../../core/utils/labels.dart';
import '../data/exercise_repository.dart';

/// Browse the exercise library and add custom exercises.
class ExerciseLibraryScreen extends ConsumerWidget {
  const ExerciseLibraryScreen({super.key});

  Future<void> _addCustom(BuildContext context, WidgetRef ref) async {
    final nameCtrl = TextEditingController();
    var category = ExerciseCategory.barbell;
    var muscle = MuscleGroup.chest;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('Neue Übung'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Name'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<ExerciseCategory>(
                initialValue: category,
                decoration: const InputDecoration(labelText: 'Art'),
                items: [
                  for (final c in ExerciseCategory.values)
                    DropdownMenuItem(value: c, child: Text(c.label)),
                ],
                onChanged: (v) => setDialog(() => category = v ?? category),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<MuscleGroup>(
                initialValue: muscle,
                decoration: const InputDecoration(labelText: 'Muskelgruppe'),
                items: [
                  for (final m in MuscleGroup.values)
                    DropdownMenuItem(value: m, child: Text(m.label)),
                ],
                onChanged: (v) => setDialog(() => muscle = v ?? muscle),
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
              child: const Text('Speichern'),
            ),
          ],
        ),
      ),
    );

    final name = nameCtrl.text.trim();
    nameCtrl.dispose();
    if (saved == true && name.isNotEmpty) {
      await ref
          .read(exerciseRepositoryProvider)
          .addCustom(name: name, category: category, muscle: muscle);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exercises = ref.watch(exercisesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Übungen')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addCustom(context, ref),
        child: const Icon(Icons.add),
      ),
      body: exercises.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Fehler: $e')),
        data: (list) => ListView.builder(
          itemCount: list.length,
          itemBuilder: (context, i) {
            final ex = list[i];
            return ListTile(
              leading: const Icon(Icons.fitness_center),
              title: Text(ex.name),
              subtitle: Text(
                '${ex.category.label} · ${ex.primaryMuscle.label}',
              ),
            );
          },
        ),
      ),
    );
  }
}
