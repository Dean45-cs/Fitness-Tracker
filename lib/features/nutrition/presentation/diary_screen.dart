import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables.dart';
import '../../../core/utils/app_date.dart';
import '../../../core/utils/format.dart';
import '../../../core/utils/labels.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/section_card.dart';
import '../data/diary_repository.dart';

/// Daily food diary, grouped by meal, with a date selector.
class DiaryScreen extends ConsumerStatefulWidget {
  const DiaryScreen({super.key});

  @override
  ConsumerState<DiaryScreen> createState() => _DiaryScreenState();
}

class _DiaryScreenState extends ConsumerState<DiaryScreen> {
  late DateTime _date;

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    _date = DateTime(n.year, n.month, n.day);
  }

  void _shift(int days) =>
      setState(() => _date = _date.add(Duration(days: days)));

  Future<void> _pick() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _date = DateTime(picked.year, picked.month, picked.day));
    }
  }

  @override
  Widget build(BuildContext context) {
    final key = Day.keyOf(_date);
    final entries = ref.watch(diaryEntriesProvider(_date));
    final summary = ref.watch(diarySummaryProvider(_date));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ernährung'),
        actions: [
          IconButton(
            tooltip: 'Barcode scannen',
            icon: const Icon(Icons.qr_code_scanner),
            onPressed: () => context.push('/nutrition/scan?day=$key'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/nutrition/add?day=$key'),
        icon: const Icon(Icons.add),
        label: const Text('Hinzufügen'),
      ),
      body: Column(
        children: [
          _DateBar(
            date: _date,
            onPrev: () => _shift(-1),
            onNext: () => _shift(1),
            onTap: _pick,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: summary.when(
              loading: () => const SizedBox.shrink(),
              error: (e, _) => Text('Fehler: $e'),
              data: (s) => SectionCard(
                title: 'Tagessumme',
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      fmtKcal(s.calories),
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const Spacer(),
                    _Macro(label: 'E', grams: s.protein),
                    _Macro(label: 'K', grams: s.carbs),
                    _Macro(label: 'F', grams: s.fat),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: entries.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Fehler: $e')),
              data: (list) => list.isEmpty
                  ? const EmptyState(
                      icon: Icons.restaurant,
                      message:
                          'Noch nichts gegessen.\n'
                          'Scanne einen Barcode oder füge etwas hinzu.',
                    )
                  : _MealList(
                      entries: list,
                      onDelete: (id) =>
                          ref.read(diaryRepositoryProvider).deleteEntry(id),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DateBar extends StatelessWidget {
  const _DateBar({
    required this.date,
    required this.onPrev,
    required this.onNext,
    required this.onTap,
  });

  final DateTime date;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isToday =
        date.year == now.year && date.month == now.month && date.day == now.day;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        children: [
          IconButton(icon: const Icon(Icons.chevron_left), onPressed: onPrev),
          Expanded(
            child: TextButton(
              onPressed: onTap,
              child: Text(isToday ? 'Heute' : fmtDayLabel(date)),
            ),
          ),
          IconButton(icon: const Icon(Icons.chevron_right), onPressed: onNext),
        ],
      ),
    );
  }
}

class _Macro extends StatelessWidget {
  const _Macro({required this.label, required this.grams});

  final String label;
  final double grams;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 12),
      child: Column(
        children: [
          Text(label, style: Theme.of(context).textTheme.labelSmall),
          Text(fmtGrams(grams)),
        ],
      ),
    );
  }
}

class _MealList extends StatelessWidget {
  const _MealList({required this.entries, required this.onDelete});

  final List<FoodDiaryEntry> entries;
  final void Function(String id) onDelete;

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    for (final meal in MealType.values) {
      final items = entries.where((e) => e.mealType == meal).toList();
      if (items.isEmpty) continue;
      final total = items.fold<double>(0, (s, e) => s + e.calories);
      children.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  meal.label,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(fmtKcal(total)),
            ],
          ),
        ),
      );
      for (final e in items) {
        children.add(
          Dismissible(
            key: ValueKey(e.id),
            direction: DismissDirection.endToStart,
            background: Container(
              color: Theme.of(context).colorScheme.errorContainer,
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 24),
              child: const Icon(Icons.delete_outline),
            ),
            onDismissed: (_) => onDelete(e.id),
            child: ListTile(
              title: Text(e.foodName),
              subtitle: e.quantityG > 0 ? Text(fmtGrams(e.quantityG)) : null,
              trailing: Text(fmtKcal(e.calories)),
            ),
          ),
        );
      }
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: 96),
      children: children,
    );
  }
}
