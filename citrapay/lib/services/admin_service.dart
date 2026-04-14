
import 'package:http/http.dart' as http;
import 'dart:convert';

class AdminService {
  // ⚠️ Ganti URL sesuai dengan alamat ngrok aktif kamu
  final String baseUrl =
      'https://unperversive-deonna-illustratively.ngrok-free.dev/api';

  /// 🔹 Ambil data statistik / metrics dashboard pengurus (admin)
  /// Contoh response JSON:
  /// {
  ///   "total_users": 40,
  ///   "pemasukan": 7700000,
  ///   "pengeluaran": 5700000,
  ///   "saldo": 2000000,
  ///   "persen_lunas": 80.0,
  ///   "kepala_keluarga": 40,
  ///   "recent_pengumuman": [ ... ]
  /// }
  Future<Map<String, dynamic>> fetchAdminMetrics() async {
    try {
      final uri = Uri.parse('$baseUrl/metrics');
      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': '69420',
        },
      );

      if (response.statusCode == 200) {
        return json.decode(response.body) as Map<String, dynamic>;
      } else {
        throw Exception(
          'Gagal memuat data metrics (${response.statusCode}): ${response.body}',
        );
      }
    } catch (e) {
      throw Exception('Terjadi kesalahan saat mengambil data metrics: $e');
    }
  }
}
