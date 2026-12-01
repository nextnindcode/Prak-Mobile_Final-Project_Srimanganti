import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class CurrencyService {
  static Future<Map<String, double>> getRates() async {
    try {
      final url = Uri.parse('https://open.er-api.com/v6/latest/IDR');

      final response = await http.get(url).timeout(const Duration(seconds: 15));

      if (response.statusCode != 200) {
        debugPrint('Gagal mengambil kurs: HTTP ${response.statusCode}');
        return {};
      }

      final data = jsonDecode(response.body);

      if (data['result'] != 'success' || data['rates'] is! Map) {
        debugPrint('Format data kurs tidak valid.');
        return {};
      }

      final Map<String, dynamic> rawRates = Map<String, dynamic>.from(
        data['rates'],
      );

      final Map<String, double> validRates = {};

      for (final entry in rawRates.entries) {
        final value = entry.value;

        if (value is num && value > 0 && value.isFinite) {
          validRates[entry.key] = value.toDouble();
        }
      }

      return validRates;
    } catch (e) {
      debugPrint('Error fetching currency rates: $e');
      return {};
    }
  }
}
