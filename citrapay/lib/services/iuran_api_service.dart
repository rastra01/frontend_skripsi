// 📂 lib/services/iuran_api_service.dart
// ✅ SUDAH DISESUAIKAN DENGAN BACKEND LARAVEL

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'notification_service.dart';

class IuranApiService {
  static const String baseUrl =
      'https://unperversive-deonna-illustratively.ngrok-free.dev/api';
  final NotificationService _notificationService = NotificationService();

  /// 🔹 GET /api/iuran → Ambil semua iuran
  Future<List<Map<String, dynamic>>> getAllIuran() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/iuran'),
        headers: {
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': '69420',
        },
      );

      print('📋 Get All Iuran Response: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success']) {
          return List<Map<String, dynamic>>.from(data['data'] ?? []);
        } else {
          throw Exception(data['message'] ?? 'Gagal mengambil data iuran');
        }
      } else {
        throw Exception('HTTP Error: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error get all iuran: $e');
      rethrow;
    }
  }

  /// 🔹 GET /api/iuran/{id} → Ambil detail iuran
  Future<Map<String, dynamic>> getIuranById(int iuranId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/iuran/$iuranId'),
        headers: {
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': '69420',
        },
      );

      print('📄 Get Iuran By ID Response: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success']) {
          return data['data'];
        } else {
          throw Exception(data['message'] ?? 'Gagal mengambil detail iuran');
        }
      } else {
        throw Exception('HTTP Error: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error get iuran by id: $e');
      rethrow;
    }
  }

  /// 🔹 POST /api/iuran → Buat iuran baru (auto-create tagihan untuk semua warga)
  /// ✅ DISESUAIKAN: Terima data dari Flutter form apa adanya
  Future<Map<String, dynamic>> createIuran(
    Map<String, dynamic> iuranData,
  ) async {
    try {
      // ✅ Print data yang akan dikirim untuk debugging
      print('📤 Sending iuran data: $iuranData');

      final response = await http.post(
        Uri.parse('$baseUrl/iuran'),
        headers: {
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': '69420',
        },
        body: json.encode(iuranData),
      );

      print('➕ Create Iuran Response: ${response.statusCode}');
      print('📄 Response Body: ${response.body}');

      if (response.statusCode == 201) {
        final data = json.decode(response.body);
        if (data['success']) {
          print('✅ Iuran berhasil dibuat');
          print(
            '📊 Total tagihan dibuat: ${data['data']['total_tagihan_dibuat']}',
          );

          // 🔔 Kirim notifikasi ke semua warga
          try {
            final namaIuran = iuranData['nama_iuran'] ?? 'Iuran Baru';
            final jenisIuran = iuranData['jenis_iuran'] ?? '';
            await _notificationService.createNotificationForAllUsers(
              title: '💰 Iuran Baru: $namaIuran',
              message:
                  'Iuran $jenisIuran telah ditambahkan. Segera lakukan pembayaran sebelum jatuh tempo.',
              type: 'iuran',
            );
            print('✅ Notifikasi iuran baru berhasil dikirim');
          } catch (e) {
            print('⚠️ Gagal mengirim notifikasi iuran: $e');
          }

          return data['data']; // Return data untuk ditampilkan di UI
        } else {
          throw Exception(data['message'] ?? 'Gagal membuat iuran');
        }
      } else {
        // ✅ Parse error response untuk debugging
        final errorData = json.decode(response.body);
        print('❌ Error Response: $errorData');
        throw Exception(
          errorData['message'] ??
              'Gagal membuat iuran (${response.statusCode})',
        );
      }
    } catch (e) {
      print('❌ Error create iuran: $e');
      rethrow;
    }
  }

  /// 🔹 PUT /api/iuran/{id} → Update iuran
  Future<void> updateIuran(int iuranId, Map<String, dynamic> iuranData) async {
    try {
      print('📤 Updating iuran $iuranId with data: $iuranData');

      final response = await http.put(
        Uri.parse('$baseUrl/iuran/$iuranId'),
        headers: {
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': '69420',
        },
        body: json.encode(iuranData),
      );

      print('✏️ Update Iuran Response: ${response.statusCode}');
      print('📄 Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success']) {
          print('✅ Iuran berhasil diupdate');

          // 🔔 Kirim notifikasi ke semua warga
          try {
            final namaIuran = iuranData['nama_iuran'] ?? 'Iuran';
            await _notificationService.createNotificationForAllUsers(
              title: '📝 Update Iuran: $namaIuran',
              message:
                  'Iuran $namaIuran telah diperbarui. Silakan cek detail terbaru.',
              type: 'iuran',
            );
            print('✅ Notifikasi update iuran berhasil dikirim');
          } catch (e) {
            print('⚠️ Gagal mengirim notifikasi update iuran: $e');
          }
        } else {
          throw Exception(data['message'] ?? 'Gagal mengupdate iuran');
        }
      } else {
        final errorData = json.decode(response.body);
        throw Exception(
          errorData['message'] ??
              'Gagal mengupdate iuran (${response.statusCode})',
        );
      }
    } catch (e) {
      print('❌ Error update iuran: $e');
      rethrow;
    }
  }

  /// 🔹 DELETE /api/iuran/{id} → Hapus iuran
  Future<void> deleteIuran(int iuranId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/iuran/$iuranId'),
        headers: {
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': '69420',
        },
      );

      print('🗑️ Delete Iuran Response: ${response.statusCode}');
      print('📄 Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success']) {
          print('✅ Iuran berhasil dihapus');

          // 🔔 Kirim notifikasi ke semua warga
          try {
            await _notificationService.createNotificationForAllUsers(
              title: '🗑️ Iuran Dihapus',
              message: 'Sebuah iuran telah dihapus oleh pengurus.',
              type: 'info',
            );
            print('✅ Notifikasi hapus iuran berhasil dikirim');
          } catch (e) {
            print('⚠️ Gagal mengirim notifikasi hapus iuran: $e');
          }
        } else {
          throw Exception(data['message'] ?? 'Gagal menghapus iuran');
        }
      } else {
        final errorData = json.decode(response.body);
        throw Exception(
          errorData['message'] ??
              'Gagal menghapus iuran (${response.statusCode})',
        );
      }
    } catch (e) {
      print('❌ Error delete iuran: $e');
      rethrow;
    }
  }
}
