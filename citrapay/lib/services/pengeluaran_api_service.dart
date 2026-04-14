import 'dart:convert';
import 'package:http/http.dart' as http;
import 'notification_service.dart';

class PengeluaranApiService {
  static const String baseUrl =
      'https://unperversive-deonna-illustratively.ngrok-free.dev/api';
  static final NotificationService _notificationService = NotificationService();

  /// 🔹 Tambah Pengeluaran Baru
  static Future<Map<String, dynamic>> tambahPengeluaran({
    required String kategori,
    required String keterangan,
    required int jumlah,
    required String tanggal, // Format: YYYY-MM-DD
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/pengeluaran'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'kategori': kategori,
          'keterangan': keterangan,
          'jumlah': jumlah,
          'tanggal': tanggal,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 201) {
        // 🔔 Kirim notifikasi ke semua warga
        try {
          await _notificationService.createNotificationForAllUsers(
            title: '💸 Pengeluaran Baru',
            message:
                'Pengeluaran $kategori sebesar Rp ${jumlah.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.')} telah dicatat.',
            type: 'expense',
          );
          print('✅ Notifikasi pengeluaran berhasil dikirim');
        } catch (e) {
          print('⚠️ Gagal mengirim notifikasi pengeluaran: $e');
        }

        return {
          'success': true,
          'message': data['message'],
          'data': data['data'],
        };
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'Gagal menambah pengeluaran',
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  /// 🔹 Ambil Semua Pengeluaran
  static Future<Map<String, dynamic>> getAllPengeluaran() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/pengeluaran'),
        headers: {'Content-Type': 'application/json'},
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return {'success': true, 'data': data['data']};
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'Gagal mengambil data',
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'Error: $e'};
    }
  }
}
