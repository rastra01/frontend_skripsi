// 📂 Letakkan di: lib/services/satpam_api_service.dart
// ✅ SUDAH DISESUAIKAN DENGAN BACKEND LARAVEL

import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

class SatpamApiService {
  // ✅ Ganti dengan URL server Laravel Anda
  static const String baseUrl = 'https://unperversive-deonna-illustratively.ngrok-free.dev/api'; // Emulator Android
  // static const String baseUrl = 'http://localhost:8000/api'; // iOS Simulator
  // static const String baseUrl = 'https://your-ngrok-url.ngrok-free.app/api'; // Ngrok

  // 🔹 CARI WARGA BERDASARKAN KODE RUMAH
  Future<List<Map<String, dynamic>>> cariWarga(String kodeRumah) async {
    try {
      // ✅ Endpoint yang benar: /api/satpam/cari-warga (menggunakan kode_rumah sebagai keyword)
      final response = await http.get(
        Uri.parse('$baseUrl/satpam/cari-warga?keyword=$kodeRumah'),
        headers: {
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': '69420', // Untuk ngrok
        },
      );

      print('🔍 Cari Warga Response: ${response.statusCode}');
      print('📄 Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success']) {
          return List<Map<String, dynamic>>.from(data['data'] ?? []);
        } else {
          throw Exception(data['message'] ?? 'Gagal mencari warga');
        }
      } else {
        throw Exception('HTTP Error: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error cari warga: $e');
      rethrow; // Lempar error ke UI untuk ditangani
    }
  }

  // 🔹 AMBIL TAGIHAN WARGA (yang belum lunas)
  Future<List<Map<String, dynamic>>> ambilTagihanWarga(int idWarga) async {
    try {
      // ✅ Endpoint yang benar: /api/satpam/tagihan-warga/{userId}
      final response = await http.get(
        Uri.parse('$baseUrl/satpam/tagihan-warga/$idWarga'),
        headers: {
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': '69420',
        },
      );

      print('📋 Ambil Tagihan Response: ${response.statusCode}');
      print('📄 Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success']) {
          return List<Map<String, dynamic>>.from(data['data'] ?? []);
        } else {
          throw Exception(data['message'] ?? 'Gagal mengambil tagihan');
        }
      } else {
        throw Exception('HTTP Error: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error ambil tagihan: $e');
      rethrow;
    }
  }

  // 🔹 KIRIM PEMBAYARAN ATAS NAMA WARGA
  Future<void> kirimPembayaran({
    required int idWarga,
    required int idTagihan,
    required String metodePembayaran,
    required double jumlahBayar,
    File? buktiTransfer,
  }) async {
    try {
      // ✅ Endpoint yang benar: /api/satpam/kirim-pembayaran
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/satpam/kirim-pembayaran'),
      );

      // Headers
      request.headers['ngrok-skip-browser-warning'] = '69420';

      // Form fields (sesuai dengan validation backend)
      request.fields['id_warga'] = idWarga.toString();
      request.fields['id_tagihan'] = idTagihan.toString();
      request.fields['metode_pembayaran'] = metodePembayaran; // 'Tunai' atau 'Transfer'
      request.fields['jumlah_bayar'] = jumlahBayar.toString();

      // Upload bukti transfer jika metode = Transfer
      if (buktiTransfer != null && metodePembayaran == 'Transfer') {
        request.files.add(
          await http.MultipartFile.fromPath(
            'bukti_transfer', // Sesuai dengan validation backend
            buktiTransfer.path,
          ),
        );
      }

      print('📤 Mengirim pembayaran...');
      print('📝 Data: id_warga=$idWarga, id_tagihan=$idTagihan, metode=$metodePembayaran, jumlah=$jumlahBayar');

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      print('💳 Kirim Pembayaran Response: ${response.statusCode}');
      print('📄 Response Body: ${response.body}');

      final data = json.decode(response.body);

      if (response.statusCode == 201 && data['success']) {
        print('✅ Pembayaran berhasil dikirim');
      } else {
        throw Exception(data['message'] ?? 'Gagal mengirim pembayaran');
      }
    } catch (e) {
      print('❌ Error kirim pembayaran: $e');
      rethrow;
    }
  }

  // 🔹 AMBIL RIWAYAT PEMBAYARAN YANG DIINPUT SATPAM
  Future<List<Map<String, dynamic>>> ambilRiwayatPembayaran() async {
    try {
      // ✅ Endpoint yang benar: /api/satpam/riwayat-pembayaran
      final response = await http.get(
        Uri.parse('$baseUrl/satpam/riwayat-pembayaran'),
        headers: {
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': '69420',
        },
      );

      print('📜 Ambil Riwayat Response: ${response.statusCode}');
      print('📄 Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success']) {
          final listData = List<Map<String, dynamic>>.from(data['data'] ?? []);
          print('✅ Total riwayat: ${listData.length}');
          if (listData.isNotEmpty) {
            print('🔍 Sample data pertama:');
            print('   - status_pembayaran: "${listData[0]['status_pembayaran']}"');
            print('   - nama_warga: "${listData[0]['nama_warga']}"');
          }
          return listData;
        } else {
          throw Exception(data['message'] ?? 'Gagal mengambil riwayat');
        }
      } else {
        throw Exception('HTTP Error: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error ambil riwayat: $e');
      rethrow;
    }
  }
}
