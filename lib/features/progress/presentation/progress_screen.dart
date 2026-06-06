import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/format.dart';
import '../../../core/widgets/section_card.dart';
import '../../nutrition/data/diary_repository.dart';
import '../../workouts/data/session_repository.dart';
import '../data/body_metric_repository.dart';

/// Progress dashboard: weight, calorie trend, training volume and PRs.
class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weights = ref.watch(weightSeriesProvider);
    final calories = ref.watch(calorieTrendProvider);
    final volume = ref.watch(volumeTrendProvider);
    final prs = ref.watch(personalRecordsProvider);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Fortschritt')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/progress/add'),
        icon: const Icon(Icons.add),
        label: const Text('Messung'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          SectionCard(
            title: 'Gewicht',
            child: weights.when(
              loading: () => const _ChartLoading(),
              error: (e, _) => Text('Fehler: $e'),
              data: (list) => list.isEmpty
                  ? const Text('Noch keine Gewichtsdaten.')
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          fmtKg(list.last.value),
                          style: textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 12),
                        _LineSpark(values: [for (final m in list) m.value]),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: 'Kalorien (30 Tage)',
            child: calories.when(
              loading: () => const _ChartLoading(),
              error: (e, _) => Text('Fehler: $e'),
              data: (list) => list.isEmpty
                  ? const Text('Noch keine Kaloriendaten.')
                  : _LineSpark(values: [for (final d in list) d.calories]),
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: 'Trainingsvolumen (8 Wochen)',
            child: volume.when(
              loading: () => const _ChartLoading(),
              error: (e, _) => Text('Fehler: $e'),
              data: (list) => list.isEmpty
                  ? const Text('Noch keine Trainingsdaten.')
                  : _BarSpark(values: [for (final v in list) v.volume]),
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: 'Persönliche Rekorde',
            child: prs.when(
              loading: () => const _ChartLoading(),
              error: (e, _) => Text('Fehler: $e'),
              data: (list) => list.isEmpty
                  ? const Text('Noch keine Rekorde.')
                  : Column(
                      children: [
                        for (final pr in list)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.emoji_events_outlined),
                            title: Text(pr.exerciseName),
                            trailing: Text('${fmtKg(pr.weight)} × ${pr.reps}'),
                          ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChartLoading extends StatelessWidget {
  const _ChartLoading();

  @override
  Widget build(BuildContext context) => const SizedBox(
    height: 80,
    child: Center(child: CircularProgressIndicator()),
  );
}

class _LineSpark extends StatelessWidget {
  const _LineSpark({required this.values});

  final List<double> values;

  @override
  Widget build(BuildContext context) {
    if (values.length < 2) {
      return const Text('Mehr Daten nötig für ein Diagramm.');
    }
    final color = Theme.of(context).colorScheme.primary;
    final spots = [
      for (var i = 0; i < values.length; i++) FlSpot(i.toDouble(), values[i]),
    ];
    return SizedBox(
      height: 160,
      child: LineChart(
        LineChartData(
          lineTouchData: const LineTouchData(enabled: false),
          titlesData: const FlTitlesData(show: false),
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              barWidth: 3,
              color: color,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                color: color.withValues(alpha: 0.15),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BarSpark extends StatelessWidget {
  const _BarSpark({required this.values});

  final List<double> values;

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) {
      return const Text('Mehr Daten nötig für ein Diagramm.');
    }
    final color = Theme.of(context).colorScheme.primary;
    return SizedBox(
      height: 160,
      child: BarChart(
        BarChartData(
          titlesData: const FlTitlesData(show: false),
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          barGroups: [
            for (var i = 0; i < values.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(toY: values[i], color: color, width: 12),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
