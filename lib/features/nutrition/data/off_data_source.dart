import 'dart:convert';

import 'package:http/http.dart' as http;

/// A nutrition lookup result from Open Food Facts (values per 100 g).
class OffProduct {
  OffProduct({
    required this.barcode,
    required this.name,
    required this.caloriesPer100g,
    required this.proteinPer100g,
    required this.carbsPer100g,
    required this.fatPer100g,
    this.brand,
    this.imageUrl,
    this.servingSizeG,
  });

  final String barcode;
  final String name;
  final String? brand;
  final double caloriesPer100g;
  final double proteinPer100g;
  final double carbsPer100g;
  final double fatPer100g;
  final String? imageUrl;
  final double? servingSizeG;
}

/// Thin client over the Open Food Facts v2 REST API.
///
/// We call the REST endpoint directly (instead of a wrapper package) to stay
/// independent of a third-party API surface. OFF asks every client to identify
/// itself via a descriptive User-Agent.
class OffDataSource {
  OffDataSource(this._client);

  final http.Client _client;

  static const _base = 'https://world.openfoodfacts.org/api/v2';
  static const _userAgent =
      'FitnessTracker/0.1 (https://github.com/dean45-cs/fitness-tracker)';

  /// Returns nutrition for [barcode], or null if the product is unknown.
  Future<OffProduct?> fetchByBarcode(String barcode) async {
    final uri = Uri.parse(
      '$_base/product/$barcode.json'
      '?fields=code,product_name,brands,nutriments,image_url,serving_quantity',
    );
    final res = await _client.get(uri, headers: {'User-Agent': _userAgent});
    if (res.statusCode != 200) return null;

    final body = jsonDecode(res.body) as Map<String, dynamic>;
    final product = body['product'] as Map<String, dynamic>?;
    if (product == null) return null;

    final nutriments =
        (product['nutriments'] as Map<String, dynamic>?) ?? const {};

    final name = (product['product_name'] as String?)?.trim();
    return OffProduct(
      barcode: barcode,
      name: (name == null || name.isEmpty) ? 'Unbekanntes Produkt' : name,
      brand: (product['brands'] as String?)?.trim(),
      caloriesPer100g: _asDouble(nutriments['energy-kcal_100g']),
      proteinPer100g: _asDouble(nutriments['proteins_100g']),
      carbsPer100g: _asDouble(nutriments['carbohydrates_100g']),
      fatPer100g: _asDouble(nutriments['fat_100g']),
      imageUrl: product['image_url'] as String?,
      servingSizeG: product['serving_quantity'] == null
          ? null
          : _asDouble(product['serving_quantity']),
    );
  }

  static double _asDouble(Object? v) {
    if (v is num) return v.toDouble();
    return double.tryParse('$v') ?? 0;
  }
}
