import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables.dart';
import '../../../core/utils/app_date.dart';
import '../../../core/utils/format.dart';
import '../../../core/utils/labels.dart';
import '../data/diary_repository.dart';
import '../data/food_repository.dart';

/// Adds a food to the diary via three paths: a scanned barcode (Open Food Facts
/// lookup), a local search, or a free "quick" entry.
class AddFoodScreen extends ConsumerStatefulWidget {
  const AddFoodScreen({this.barcode, this.dayKey, super.key});

  final String? barcode;
  final String? dayKey;

  @override
  ConsumerState<AddFoodScreen> createState() => _AddFoodScreenState();
}

class _AddFoodScreenState extends ConsumerState<AddFoodScreen> {
  late MealType _meal;

  // Barcode mode.
  bool _loading = false;
  bool _notFound = false;
  Food? _food;
  final _qtyCtrl = TextEditingController(text: '100');

  // Search mode.
  final _searchCtrl = TextEditingController();
  List<Food> _results = const [];

  // Quick mode.
  final _nameCtrl = TextEditingController();
  final _kcalCtrl = TextEditingController();
  final _proteinCtrl = TextEditingController();
  final _carbsCtrl = TextEditingController();
  final _fatCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _meal = _defaultMeal();
    if (widget.barcode != null) _lookup();
  }

  @override
  void dispose() {
    _qtyCtrl.dispose();
    _searchCtrl.dispose();
    _nameCtrl.dispose();
    _kcalCtrl.dispose();
    _proteinCtrl.dispose();
    _carbsCtrl.dispose();
    _fatCtrl.dispose();
    super.dispose();
  }

  DateTime? get _day =>
      widget.dayKey == null ? null : Day.toDate(int.parse(widget.dayKey!));

  static MealType _defaultMeal() {
    final h = DateTime.now().hour;
    if (h < 11) return MealType.breakfast;
    if (h < 15) return MealType.lunch;
    if (h < 21) return MealType.dinner;
    return MealType.snack;
  }

  static double _parse(String s) =>
      double.tryParse(s.trim().replaceAll(',', '.')) ?? 0;

  Future<void> _lookup() async {
    setState(() {
      _loading = true;
      _notFound = false;
    });
    final food = await ref
        .read(foodRepositoryProvider)
        .lookupByBarcode(widget.barcode!);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _food = food;
      _notFound = food == null;
    });
  }

  Future<void> _runSearch(String q) async {
    if (q.trim().isEmpty) {
      setState(() => _results = const []);
      return;
    }
    final results = await ref
        .read(foodRepositoryProvider)
        .searchLocal(q.trim());
    if (!mounted) return;
    setState(() => _results = results);
  }

  Future<void> _logFromFood(Food food, double qty) async {
    await ref
        .read(diaryRepositoryProvider)
        .addFromFood(food: food, meal: _meal, quantityG: qty, day: _day);
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('${food.name} hinzugefügt')));
    context.pop();
  }

  Future<void> _logQuick() async {
    final name = _nameCtrl.text.trim();
    final kcal = _parse(_kcalCtrl.text);
    if (name.isEmpty || kcal <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bitte Name und Kalorien angeben.')),
      );
      return;
    }
    await ref
        .read(diaryRepositoryProvider)
        .addQuick(
          name: name,
          meal: _meal,
          calories: kcal,
          protein: _parse(_proteinCtrl.text),
          carbs: _parse(_carbsCtrl.text),
          fat: _parse(_fatCtrl.text),
          day: _day,
        );
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$name hinzugefügt')));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.barcode != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Produkt hinzufügen')),
        body: _buildBarcodeBody(),
      );
    }
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Hinzufügen'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Suche'),
              Tab(text: 'Schnell'),
            ],
          ),
        ),
        body: TabBarView(children: [_buildSearchTab(), _buildQuickTab()]),
      ),
    );
  }

  Widget _mealChips() {
    return Wrap(
      spacing: 8,
      children: [
        for (final m in MealType.values)
          ChoiceChip(
            label: Text(m.label),
            selected: _meal == m,
            onSelected: (_) => setState(() => _meal = m),
          ),
      ],
    );
  }

  Widget _buildBarcodeBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    final food = _food;
    if (_notFound || food == null) {
      return Column(
        children: [
          const MaterialBanner(
            content: Text(
              'Produkt nicht gefunden. Open Food Facts ist eine offene '
              'Datenbank – du kannst es manuell eintragen.',
            ),
            actions: [SizedBox.shrink()],
          ),
          Expanded(child: _buildQuickTab()),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(food.name, style: Theme.of(context).textTheme.headlineSmall),
        if (food.brand != null && food.brand!.isNotEmpty)
          Text(food.brand!, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 8),
        Text(
          'Pro 100 g: ${fmtKcal(food.caloriesPer100g)} · '
          'E ${fmtGrams(food.proteinPer100g)} · '
          'K ${fmtGrams(food.carbsPer100g)} · '
          'F ${fmtGrams(food.fatPer100g)}',
        ),
        const SizedBox(height: 24),
        TextField(
          controller: _qtyCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Menge (g)',
            suffixText: 'g',
          ),
        ),
        const SizedBox(height: 16),
        Text('Mahlzeit', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        _mealChips(),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: () => _logFromFood(food, _parse(_qtyCtrl.text)),
          icon: const Icon(Icons.add),
          label: const Text('Zum Tagebuch hinzufügen'),
        ),
      ],
    );
  }

  Widget _buildSearchTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            controller: _searchCtrl,
            textInputAction: TextInputAction.search,
            onChanged: _runSearch,
            decoration: const InputDecoration(
              labelText: 'Lebensmittel suchen',
              prefixIcon: Icon(Icons.search),
            ),
          ),
        ),
        Expanded(
          child: _results.isEmpty
              ? const Center(
                  child: Text('Tippe, um gespeicherte Lebensmittel zu finden.'),
                )
              : ListView.builder(
                  itemCount: _results.length,
                  itemBuilder: (context, i) {
                    final food = _results[i];
                    return ListTile(
                      title: Text(food.name),
                      subtitle: Text(
                        '${fmtKcal(food.caloriesPer100g)} / 100 g',
                      ),
                      trailing: const Icon(Icons.add),
                      onTap: () => _showQuantitySheet(food),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Future<void> _showQuantitySheet(Food food) async {
    final qtyCtrl = TextEditingController(
      text: (food.servingSizeG ?? 100).toStringAsFixed(0),
    );
    var meal = _meal;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            return Padding(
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
                  Text(food.name, style: Theme.of(ctx).textTheme.titleLarge),
                  Text('${fmtKcal(food.caloriesPer100g)} / 100 g'),
                  const SizedBox(height: 12),
                  TextField(
                    controller: qtyCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Menge (g)',
                      suffixText: 'g',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final m in MealType.values)
                        ChoiceChip(
                          label: Text(m.label),
                          selected: meal == m,
                          onSelected: (_) => setSheet(() => meal = m),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () {
                      final qty = _parse(qtyCtrl.text);
                      Navigator.pop(ctx);
                      _meal = meal;
                      _logFromFood(food, qty);
                    },
                    child: const Text('Hinzufügen'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    qtyCtrl.dispose();
  }

  Widget _buildQuickTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          controller: _nameCtrl,
          decoration: const InputDecoration(labelText: 'Name'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _kcalCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Kalorien',
            suffixText: 'kcal',
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _proteinCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Eiweiß',
                  suffixText: 'g',
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _carbsCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Kohlenh.',
                  suffixText: 'g',
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _fatCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Fett',
                  suffixText: 'g',
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text('Mahlzeit', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        _mealChips(),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: _logQuick,
          icon: const Icon(Icons.add),
          label: const Text('Zum Tagebuch hinzufügen'),
        ),
      ],
    );
  }
}
