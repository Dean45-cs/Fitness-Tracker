import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/database/tables.dart';
import '../../../core/utils/format.dart';
import '../../../core/utils/labels.dart';
import '../data/body_metric_repository.dart';

/// Records a body measurement (weight by default).
class BodyMetricEntryScreen extends ConsumerStatefulWidget {
  const BodyMetricEntryScreen({super.key});

  @override
  ConsumerState<BodyMetricEntryScreen> createState() =>
      _BodyMetricEntryScreenState();
}

class _BodyMetricEntryScreenState extends ConsumerState<BodyMetricEntryScreen> {
  BodyMetricType _type = BodyMetricType.weight;
  DateTime _date = DateTime.now();
  final _valueCtrl = TextEditingController();

  @override
  void dispose() {
    _valueCtrl.dispose();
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
    final value =
        double.tryParse(_valueCtrl.text.trim().replaceAll(',', '.')) ?? 0;
    if (value <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bitte einen Wert eingeben.')),
      );
      return;
    }
    await ref
        .read(bodyMetricRepositoryProvider)
        .add(type: _type, value: value, unit: _type.unit, date: _date);
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Messung gespeichert')));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Messung erfassen')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<BodyMetricType>(
            initialValue: _type,
            decoration: const InputDecoration(labelText: 'Art'),
            items: [
              for (final t in BodyMetricType.values)
                DropdownMenuItem(value: t, child: Text(t.label)),
            ],
            onChanged: (v) => setState(() => _type = v ?? _type),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _valueCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Wert',
              suffixText: _type.unit,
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
