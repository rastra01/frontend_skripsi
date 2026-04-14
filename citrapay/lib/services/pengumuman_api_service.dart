import 'package:http/http.dart' as http;
import 'dart:convert';
import 'notification_service.dart';

class PengumumanApiService {
  final String baseUrl =
      'https://unperversive-deonna-illustratively.ngrok-free.dev/api';
  final NotificationService _notificationService = NotificationService();

  // 🔹 AMBIL SEMUA PENGUMUMAN
  Future<List<Map<String, dynamic>>> ambilSemuaPengumuman() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/pengumuman'),
        headers: {"ngrok-skip-browser-warning": "69420"},
      );

      print('Ambil Pengumuman Response: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data is Map && data['success'] == true && data['data'] != null) {
          return List<Map<String, dynamic>>.from(data['data']);
        } else if (data is List) {
          return List<Map<String, dynamic>>.from(data);
        } else {
          throw Exception('Format response tidak sesuai');
        }
      } else {
        throw Exception(
          'Gagal mengambil data pengumuman: ${response.statusCode}',
        );
      }
    } catch (e) {
      print('Error mengambil pengumuman: $e');
      // Return data dummy jika API gagal
      return _getDataDummy();
    }
  }

  // 🔹 TAMBAH PENGUMUMAN BARU - ✅ PERBAIKI - Jangan kirim kategori
  Future<void> tambahPengumuman({
    required String judul,
    required String isi,
    String? tanggal, // ✅ GANTI kategori dengan tanggal
    String? status, // ✅ Tambahkan parameter status
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/pengumuman'),
        headers: {
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': '69420',
        },
        body: json.encode({
          'judul': judul,
          'isi': isi,
          'tanggal': tanggal ?? DateTime.now().toString().split(' ')[0],
          'status':
              status ??
              'aktif', // ✅ Gunakan parameter status atau default 'aktif'
        }),
      );

      print('Tambah Pengumuman Response: ${response.statusCode}');

      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception('Gagal menambah pengumuman: ${response.statusCode}');
      }

      // 🔔 Kirim notifikasi ke semua warga
      try {
        await _notificationService.createNotificationForAllUsers(
          title: '📢 Pengumuman Baru: $judul',
          message: isi.length > 100 ? '${isi.substring(0, 100)}...' : isi,
          type: 'announcement',
        );
        print('✅ Notifikasi pengumuman baru berhasil dikirim');
      } catch (e) {
        print('⚠️ Gagal mengirim notifikasi pengumuman: $e');
      }
    } catch (e) {
      print('Error menambah pengumuman: $e');
      throw Exception('Gagal menambah pengumuman: $e');
    }
  }

  // 🔹 UPDATE PENGUMUMAN - ✅ PERBAIKI - Jangan kirim kategori
  Future<void> updatePengumuman({
    required int id,
    required String judul,
    required String isi,
    String? tanggal, // ✅ GANTI kategori dengan tanggal
  }) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/pengumuman/$id'),
        headers: {
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': '69420',
        },
        body: json.encode({
          'judul': judul,
          'isi': isi,
          'tanggal': tanggal ?? DateTime.now().toString().split(' ')[0],
        }),
      );

      print('Update Pengumuman Response: ${response.statusCode}');

      if (response.statusCode != 200) {
        throw Exception('Gagal mengupdate pengumuman: ${response.statusCode}');
      }

      // 🔔 Kirim notifikasi ke semua warga
      try {
        await _notificationService.createNotificationForAllUsers(
          title: '📝 Pengumuman Diperbarui: $judul',
          message:
              'Pengumuman telah diperbarui. Silakan cek informasi terbaru.',
          type: 'announcement',
        );
        print('✅ Notifikasi update pengumuman berhasil dikirim');
      } catch (e) {
        print('⚠️ Gagal mengirim notifikasi update pengumuman: $e');
      }
    } catch (e) {
      print('Error mengupdate pengumuman: $e');
      throw Exception('Gagal mengupdate pengumuman: $e');
    }
  }

  // 🔹 UBAH STATUS PENGUMUMAN
  Future<void> ubahStatusPengumuman(int id, String status) async {
    try {
      final response = await http.patch(
        Uri.parse('$baseUrl/pengumuman/$id/status'),
        headers: {
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': '69420',
        },
        body: json.encode({'status': status}),
      );

      print('Ubah Status Pengumuman Response: ${response.statusCode}');

      if (response.statusCode != 200) {
        throw Exception(
          'Gagal mengubah status pengumuman: ${response.statusCode}',
        );
      }
    } catch (e) {
      print('Error mengubah status pengumuman: $e');
      throw Exception('Gagal mengubah status pengumuman: $e');
    }
  }

  // 🔹 HAPUS PENGUMUMAN
  Future<void> hapusPengumuman(int id) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/pengumuman/$id'),
        headers: {"ngrok-skip-browser-warning": "69420"},
      );

      print('Hapus Pengumuman Response: ${response.statusCode}');

      if (response.statusCode != 200) {
        throw Exception('Gagal menghapus pengumuman: ${response.statusCode}');
      }
    } catch (e) {
      print('Error menghapus pengumuman: $e');
      throw Exception('Gagal menghapus pengumuman: $e');
    }
  }

  // 🔹 DATA DUMMY SEBAGAI FALLBACK - ✅ PERBAIKI - Hapus kategori
  List<Map<String, dynamic>> _getDataDummy() {
    return [
      {
        'id': 1,
        'judul': 'Pengumuman Rapat RT',
        'isi':
            'Rapat RT akan dilaksanakan pada tanggal 15 November 2025 di Balai RT.',
        'status': 'aktif',
        'tanggal': '2025-11-01',
      },
      {
        'id': 2,
        'judul': 'Pemberitahuan Iuran Bulanan',
        'isi':
            'Harap segera melakukan pembayaran iuran bulanan sebelum tanggal 31.',
        'status': 'aktif',
        'tanggal': '2025-11-01',
      },
      {
        'id': 3,
        'judul': 'Kegiatan Gotong Royong',
        'isi':
            'Gotong royong pembersihan lingkungan akan dilakukan setiap Minggu.',
        'status': 'nonaktif',
        'tanggal': '2025-10-28',
      },
    ];
  }
}
