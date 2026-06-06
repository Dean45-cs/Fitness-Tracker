import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/format.dart';
import '../../../core/utils/labels.dart';
import '../../../core/widgets/section_card.dart';
import '../../activities/data/activity_repository.dart';
import '../../nutrition/data/diary_repository.dart';
import '../../progress/data/body_metric_repository.dart';
import '../../workouts/data/session_repository.dart';

/// Overview dashboard: today's calories, latest weight, last workout & activity.
class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final summary = ref.watch(diarySummaryProvider(today));
    final weights = ref.watch(weightSeriesProvider);
    final sessions = ref.watch(sessionHistoryProvider);
    final activities = ref.watch(activitiesProvider);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Heute')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionCard(
            title: 'Kalorien heute',
            child: summary.when(
              loading: () => const _Loading(),
              error: (e, _) => Text('Fehler: $e'),
              data: (s) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(fmtKcal(s.calories), style: textTheme.headlineMedium),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      _MacroChip(label: 'Eiweiß', grams: s.protein),
                      _MacroChip(label: 'Kohlenh.', grams: s.carbs),
                      _MacroChip(label: 'Fett', grams: s.fat),
                    ],
                  ),
                ],
              ),
            ),
          ),
          SectionCard(
            title: 'Gewicht',
            trailing: TextButton(
              onPressed: () => context.go('/progress'),
              child: const Text('Mehr'),
            ),
            child: weights.when(
              loading: () => const _Loading(),
              error: (e, _) => Text('Fehler: $e'),
              data: (list) => Text(
                list.isEmpty
                    ? 'Noch kein Gewicht erfasst'
                    : fmtKg(list.last.value),
                style: textTheme.headlineSmall,
              ),
            ),
          ),
          SectionCard(
            title: 'Letztes Training',
            child: sessions.when(
              loading: () => const _Loading(),
              error: (e, _) => Text('Fehler: $e'),
              data: (list) => Text(
                list.isEmpty
                    ? 'Noch kein Training'
                    : '${list.first.name} · '
                          '${fmtDate(DateTime.fromMillisecondsSinceEpoch(list.first.startedAt))}',
              ),
            ),
          ),
          SectionCard(
            title: 'Letzte Aktivität',
            child: activities.when(
              loading: () => const _Loading(),
              error: (e, _) => Text('Fehler: $e'),
              data: (list) => Text(
                list.isEmpty
                    ? 'Noch keine Aktivität'
                    : '${list.first.type.label} · '
                          '${fmtDistance(list.first.distanceM)} · '
                          '${fmtDuration(list.first.durationS)}',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 24,
      child: Align(
        alignment: Alignment.centerLeft,
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }
}

class _MacroChip extends StatelessWidget {
  const _MacroChip({required this.label, required this.grams});

  final String label;
  final double grams;

  @override
  Widget build(BuildContext context) {
    return Chip(label: Text('$label ${fmtGrams(grams)}'));
  }
}
