import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/database/tables.dart';
import '../../../core/utils/format.dart';
import '../../../core/utils/labels.dart';
import '../data/activity_repository.dart';

/// Manual entry for a run / cardio activity.
class ManualRunEntryScreen extends ConsumerStatefulWidget {
  const ManualRunEntryScreen({super.key});

  @override
  ConsumerState<ManualRunEntryScreen> createState() =>
      _ManualRunEntryScreenState();
}

class _ManualRunEntryScreenState extends ConsumerState<ManualRunEntryScreen> {
  ActivityType _type = ActivityType.run;
  DateTime _date = DateTime.now();
  final _nameCtrl = TextEditingController(text: 'Lauf');
  final _distanceCtrl = TextEditingController();
  final _durationCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _distanceCtrl.dispose();
    _durationCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    final km =
        double.tryParse(_distanceCtrl.text.trim().replaceAll(',', '.')) ?? 0;
    final minutes =
        double.tryParse(_durationCtrl.text.trim().replaceAll(',', '.')) ?? 0;
    if (km <= 0 || minutes <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bitte Distanz und Dauer angeben.')),
      );
      return;
    }
    await ref
        .read(activityRepositoryProvider)
        .addManual(
          type: _type,
          name: _nameCtrl.text.trim().isEmpty
              ? _type.label
              : _nameCtrl.text.trim(),
          distanceM: km * 1000,
          durationS: (minutes * 60).round(),
          startedAt: _date,
        );
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Aktivität gespeichert')));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final km =
        double.tryParse(_distanceCtrl.text.trim().replaceAll(',', '.')) ?? 0;
    final minutes =
        double.tryParse(_durationCtrl.text.trim().replaceAll(',', '.')) ?? 0;
    return Scaffold(
      appBar: AppBar(title: const Text('Lauf eintragen')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 8,
            children: [
              for (final t in ActivityType.values)
                ChoiceChip(
                  label: Text(t.label),
                  selected: _type == t,
                  onSelected: (_) => setState(() => _type = t),
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(labelText: 'Name'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _distanceCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Distanz',
              suffixText: 'km',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _durationCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Dauer',
              suffixText: 'min',
            ),
          ),
          const SizedBox(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.calendar_today),
            title: Text(fmtDate(_date)),
            trailing: TextButton(
              onPressed: _pickDate,
              child: const Text('Ändern'),
            ),
          ),
          if (km > 0 && minutes > 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'Tempo: ${fmtPace(km * 1000, (minutes * 60).round())}',
              ),
            ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.save),
            label: const Text('Speichern'),
          ),
        ],
      ),
    );
  }
}
