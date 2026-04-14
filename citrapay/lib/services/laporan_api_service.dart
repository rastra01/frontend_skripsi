import 'dart:convert';
import 'package:http/http.dart' as http;

class LaporanApiService {
  // ✅ Ganti dengan URL ngrok Laravel Anda
  static const String baseUrl = 'https://unperversive-deonna-illustratively.ngrok-free.dev/api';

  // 🔹 AMBIL LAPORAN KEUANGAN BERDASARKAN BULAN & TAHUN
  Future<Map<String, dynamic>> ambilLaporanKeuangan({
    required int bulan,
    required int tahun,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/laporan-keuangan?bulan=$bulan&tahun=$tahun'),
        headers: {
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': '69420',
        },
      );

      print('📊 Ambil Laporan Response: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['data'] ?? data;
      } else {
        throw Exception('Gagal mengambil laporan: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error ambil laporan: $e');
      // Return data dummy jika error
      return _getDataDummy();
    }
  }

  // 🔹 AMBIL DAFTAR PEMASUKAN (dari pembayaran terverifikasi)
  Future<List<Map<String, dynamic>>> ambilPemasukan({
    required int bulan,
    required int tahun,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/laporan/pemasukan?bulan=$bulan&tahun=$tahun'),
        headers: {
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': '69420',
        },
      );

      print('💰 Ambil Pemasukan Response: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return List<Map<String, dynamic>>.from(data['data'] ?? []);
      } else {
        throw Exception('Gagal mengambil pemasukan: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error ambil pemasukan: $e');
      return [];
    }
  }

  // 🔹 AMBIL DAFTAR PENGELUARAN
  Future<List<Map<String, dynamic>>> ambilPengeluaran({
    required int bulan,
    required int tahun,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/laporan/pengeluaran?bulan=$bulan&tahun=$tahun'),
        headers: {
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': '69420',
        },
      );

      print('💸 Ambil Pengeluaran Response: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return List<Map<String, dynamic>>.from(data['data'] ?? []);
      } else {
        throw Exception('Gagal mengambil pengeluaran: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error ambil pengeluaran: $e');
      return [];
    }
  }

  // 🔹 TAMBAH PENGELUARAN BARU
  Future<void> tambahPengeluaran({
    required String kategori,
    required String keterangan,
    required double jumlah,
    required String tanggal,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/pengeluaran'),
        headers: {
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': '69420',
        },
        body: json.encode({
          'kategori': kategori,
          'keterangan': keterangan,
          'jumlah': jumlah,
          'tanggal': tanggal,
        }),
      );

      print('➕ Tambah Pengeluaran Response: ${response.statusCode}');

      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception('Gagal menambah pengeluaran: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error tambah pengeluaran: $e');
      throw Exception('Gagal menambah pengeluaran: $e');
    }
  }

  // 🔹 UPDATE PENGELUARAN
  Future<void> updatePengeluaran({
    required int id,
    required String kategori,
    required String keterangan,
    required double jumlah,
    required String tanggal,
  }) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/pengeluaran/$id'),
        headers: {
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': '69420',
        },
        body: json.encode({
          'kategori': kategori,
          'keterangan': keterangan,
          'jumlah': jumlah,
          'tanggal': tanggal,
        }),
      );

      print('✏️ Update Pengeluaran Response: ${response.statusCode}');

      if (response.statusCode != 200) {
        throw Exception('Gagal update pengeluaran: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error update pengeluaran: $e');
      throw Exception('Gagal update pengeluaran: $e');
    }
  }

  // 🔹 HAPUS PENGELUARAN
  Future<void> hapusPengeluaran(int id) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/pengeluaran/$id'),
        headers: {
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': '69420',
        },
      );

      print('🗑️ Hapus Pengeluaran Response: ${response.statusCode}');

      if (response.statusCode != 200 && response.statusCode != 204) {
        throw Exception('Gagal menghapus pengeluaran: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error hapus pengeluaran: $e');
      throw Exception('Gagal menghapus pengeluaran: $e');
    }
  }

  // 🔹 DATA DUMMY untuk fallback
  Map<String, dynamic> _getDataDummy() {
    return {
      'totalPemasukan': 8670000,
      'totalPengeluaran': 5200000,
      'saldoAkhir': 3470000,
      'rincianPemasukan': [
        {
          'id': 1,
          'nama_warga': 'Ahmad Sudrajat',
          'jenis_iuran': 'Iuran Satpam',
          'jumlah': 700000,
          'tanggal': '2024-10-05',
        },
        {
          'id': 2,
          'nama_warga': 'Budi Santoso',
          'jenis_iuran': 'Iuran Kebersihan',
          'jumlah': 650000,
          'tanggal': '2024-10-08',
        },
        {
          'id': 3,
          'nama_warga': 'Citra Dewi',
          'jenis_iuran': 'Iuran Limba',
          'jumlah': 900000,
          'tanggal': '2024-10-12',
        },
      ],
      'rincianPengeluaran': [
        {
          'id': 1,
          'kategori': 'Gaji',
          'keterangan': 'Gaji Satpam',
          'jumlah': 2500000,
          'tanggal': '2024-10-01',
        },
        {
          'id': 2,
          'kategori': 'Operasional',
          'keterangan': 'Kebersihan Lingkungan',
          'jumlah': 1350000,
          'tanggal': '2024-10-15',
        },
        {
          'id': 3,
          'kategori': 'Perbaikan',
          'keterangan': 'Perbaikan Jalan Blok A',
          'jumlah': 950000,
          'tanggal': '2024-10-20',
        },
      ],
    };
  }
}
