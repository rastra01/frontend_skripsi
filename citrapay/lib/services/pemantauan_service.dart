import 'package:http/http.dart' as http;
import 'dart:convert';

class PemantauanService {
  static const String baseUrl = 'https://unperversive-deonna-illustratively.ngrok-free.dev/api';

  // ✨ Get pemantauan iuran data
  Future<Map<String, dynamic>> getPemantauanIuran({
    required int bulan,
    required int tahun,
    String? status,
  }) async {
    try {
      final queryParams = {
        'bulan': bulan.toString(),
        'tahun': tahun.toString(),
      };

      if (status != null && status.isNotEmpty) {
        queryParams['status'] = status;
      }

      // ✅ Fix: gunakan endpoint yang benar dengan dash
      final uri = Uri.parse('$baseUrl/pemantauan-iuran').replace(queryParameters: queryParams);

      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': 'true', // ✅ Fix: gunakan 'true'
        },
      );

      print('🔍 Pemantauan API Response Status: ${response.statusCode}');
      print('🔍 Pemantauan API Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonResponse = json.decode(response.body);
        
        if (jsonResponse['success'] == true) {
          return jsonResponse;
        } else {
          throw Exception(jsonResponse['message'] ?? 'Gagal mengambil data pemantauan');
        }
      } else {
        throw Exception('Server error: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error fetching pemantauan data: $e');
      throw Exception('Gagal mengambil data pemantauan: $e');
    }
  }

  // ✨ Get available months and years
  Future<List<Map<String, dynamic>>> getAvailableMonthsYears() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/pemantauan/months-years'),
        headers: {
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': 'true',
        },
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonResponse = json.decode(response.body);
        
        if (jsonResponse['success'] == true) {
          final List<dynamic> data = jsonResponse['data'] ?? [];
          return data.map((item) => item as Map<String, dynamic>).toList();
        } else {
          throw Exception(jsonResponse['message'] ?? 'Gagal mengambil data bulan/tahun');
        }
      } else {
        throw Exception('Server error: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error fetching months/years: $e');
      throw Exception('Gagal mengambil data bulan/tahun: $e');
    }
  }

  // ✨ Get summary statistics
  Future<Map<String, dynamic>> getPemantauanSummary() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/pemantauan/summary'),
        headers: {
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': 'true',
        },
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonResponse = json.decode(response.body);
        
        if (jsonResponse['success'] == true) {
          return jsonResponse['data'] ?? {};
        } else {
          throw Exception(jsonResponse['message'] ?? 'Gagal mengambil ringkasan data');
        }
      } else {
        throw Exception('Server error: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error fetching summary: $e');
      throw Exception('Gagal mengambil ringkasan data: $e');
    }
  }
}