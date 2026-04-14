// 📂 lib/services/tagihan_api_service.dart
// ✅ FINAL FIX: Field mapping disesuaikan 100% dengan backend response

import 'package:http/http.dart' as http;
import 'dart:convert';

class TagihanApiService {
  static const String baseUrl = 'https://unperversive-deonna-illustratively.ngrok-free.dev/api';

  /// ✅ FIXED: Fetch tagihan belum lunas ONLY (status "Belum Bayar")
  /// Backend endpoint: GET /api/tagihan/pending/{user_id}
  /// Backend mengirim field: jumlah, jenis_iuran, nama_iuran
  Future<List<Map<String, dynamic>>> fetchTagihanBelumLunas(int userId) async {
    try {
      final url = Uri.parse('$baseUrl/tagihan/pending/$userId');
      
      print('📡 Calling: $url');
      
      final response = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'ngrok-skip-browser-warning': '69420',
        },
      ).timeout(Duration(seconds: 15));

      print('📡 fetchTagihanBelumLunas response: ${response.statusCode}');
      print('📄 Response body: ${response.body}');
      
      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        
        if (responseData['success'] == true) {
          final List<dynamic> data = responseData['data'] ?? [];
          
          final result = data.map((item) {
            // ✅ MAPPING SESUAI BACKEND RESPONSE dari TagihanController->getTagihanPending()
            return {
              'tagihan_id': item['tagihan_id'],
              'nama_iuran': item['nama_iuran'],  // ✅ Backend: nama_iuran
              'jenis_iuran': item['jenis_iuran'], // ✅ Backend: jenis_iuran
              'jumlah': item['jumlah'],          // ✅ Backend: nominal as jumlah
              'nominal': item['jumlah'],         // ✅ Alias untuk compatibility
              'bulan': item['bulan'],
              'tahun': item['tahun'],
              'status': item['status'],
              'tanggal_jatuh_tempo': item['tanggal_jatuh_tempo'],
              'periode': item['periode'],
              'created_at': item['created_at'],
              'updated_at': item['updated_at'],
            };
          }).toList();
          
          print('✅ Found ${result.length} tagihan pending for user $userId');
          for (var item in result) {
            print('   📋 ${item["nama_iuran"]} - Status: ${item["status"]} - Jumlah: ${item["jumlah"]}');
          }
          return result;
        } else {
          print('❌ API returned success=false: ${responseData['message']}');
          return [];
        }
      } else {
        print('❌ HTTP Error ${response.statusCode}: ${response.body}');
        return [];
      }
    } catch (e) {
      print('❌ Error fetching tagihan belum lunas: $e');
      return [];
    }
  }

  /// ✅ FIXED: Fetch tagihan menunggu konfirmasi
  /// Note: Endpoint /tagihan/menunggu belum ada di backend, tapi bisa pakai /tagihan/pending
  Future<List<Map<String, dynamic>>> fetchTagihanMenunggu(int userId) async {
    try {
      final url = Uri.parse('$baseUrl/tagihan/pending/$userId');
      
      print('📡 Calling: $url');
      
      final response = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'ngrok-skip-browser-warning': '69420',
        },
      ).timeout(Duration(seconds: 15));

      print('📡 fetchTagihanMenunggu response: ${response.statusCode}');
      print('📄 Response body: ${response.body}');
      
      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        
        if (responseData['success'] == true) {
          final List<dynamic> data = responseData['data'] ?? [];
          
          // Filter only "Menunggu Konfirmasi" status
          final result = data
              .where((item) => item['status'] == 'Menunggu Konfirmasi')
              .map((item) {
            return {
              'tagihan_id': item['tagihan_id'],
              'nama_iuran': item['nama_iuran'],
              'jenis_iuran': item['jenis_iuran'],
              'jumlah': item['jumlah'],
              'nominal': item['jumlah'],
              'bulan': item['bulan'],
              'tahun': item['tahun'],
              'status': item['status'],
              'tanggal_jatuh_tempo': item['tanggal_jatuh_tempo'],
              'periode': item['periode'],
            };
          }).toList();
          
          print('✅ Found ${result.length} tagihan menunggu konfirmasi for user $userId');
          return result;
        } else {
          print('❌ API returned success=false: ${responseData['message']}');
          return [];
        }
      } else {
        print('❌ HTTP Error ${response.statusCode}: ${response.body}');
        return [];
      }
    } catch (e) {
      print('❌ Error fetching tagihan menunggu: $e');
      return [];
    }
  }
  
  /// ✅ FIXED: Fetch tagihan sudah bayar (status "Lunas" / "Sudah Bayar")
  Future<List<Map<String, dynamic>>> fetchTagihanSudahBayar(int userId) async {
    try {
      final url = Uri.parse('$baseUrl/tagihan/sudah-bayar/$userId');
      
      print('📡 Calling: $url');
      
      final response = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'ngrok-skip-browser-warning': '69420',
        },
      ).timeout(Duration(seconds: 15));

      print('📡 fetchTagihanSudahBayar response: ${response.statusCode}');
      print('📄 Response body: ${response.body}');
      
      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        
        if (responseData['success'] == true) {
          final List<dynamic> data = responseData['data'] ?? [];
          
          final result = data.map((item) {
            return {
              'tagihan_id': item['tagihan_id'],
              'nama_iuran': item['nama_iuran'],
              'jenis_iuran': item['jenis_iuran'],
              'jumlah': item['jumlah'],
              'nominal': item['jumlah'],
              'bulan': item['bulan'],
              'tahun': item['tahun'],
              'status': item['status'],
              'tanggal_lunas': item['tanggal_lunas'],
              'tanggal_jatuh_tempo': item['tanggal_jatuh_tempo'],
              'periode': item['periode'],
              'bukti_transfer': item['bukti_transfer'],
            };
          }).toList();
          
          print('✅ Found ${result.length} tagihan sudah bayar for user $userId');
          return result;
        } else {
          print('❌ API returned success=false: ${responseData['message']}');
          return [];
        }
      } else {
        print('❌ HTTP Error ${response.statusCode}: ${response.body}');
        return [];
      }
    } catch (e) {
      print('❌ Error fetching tagihan sudah bayar: $e');
      return [];
    }
  }

  /// ✅ Method untuk rekapitulasi tagihan per user
  Future<List<Map<String, dynamic>>> fetchRekapitulasiTagihan(int userId) async {
    final url = Uri.parse('$baseUrl/tagihan/rekapitulasi/$userId');
    
    print('🔍 Calling URL: $url for user ID: $userId');
    
    final response = await http.get(
      url,
      headers: {
        'Content-Type': 'application/json',
        'ngrok-skip-browser-warning': '69420',
        'Accept': 'application/json',
      },
    );
    
    print('Rekapitulasi tagihan status: ${response.statusCode}');
    print('Rekapitulasi tagihan body: ${response.body}');
    
    if (response.statusCode == 200) {
      final responseData = jsonDecode(response.body);
      
      List dataList;
      if (responseData is Map && responseData['success'] == true) {
        dataList = responseData['data'] ?? [];
      } else if (responseData is List) {
        dataList = responseData;
      } else {
        print('Unexpected response format: $responseData');
        return [];
      }

      return dataList.map<Map<String, dynamic>>((item) => {
        "jenis_iuran": item["jenis_iuran"] ?? "Unknown",
        "nama_iuran": item["nama_iuran"] ?? "Unknown", 
        "sudah_bayar": (item["sudah_bayar"] ?? 0).toInt(),
        "belum_bayar": (item["belum_bayar"] ?? 0).toInt(),
        "total_tagihan": (item["total_tagihan"] ?? 0).toInt(),
      }).toList();
    } else if (response.statusCode == 404) {
      throw Exception('Endpoint tidak ditemukan. Pastikan server Laravel berjalan dan route sudah benar.');
    } else {
      throw Exception('Gagal memuat rekapitulasi tagihan (${response.statusCode}): ${response.body}');
    }
  }

  /// ✅ Method untuk ambil semua tagihan user
  Future<List<Map<String, dynamic>>> fetchAllTagihanUser(int userId) async {
    final url = Uri.parse('$baseUrl/tagihan/user/$userId');
    
    print('📡 Calling: $url');
    
    final response = await http.get(
      url,
      headers: {
        'Content-Type': 'application/json',
        'ngrok-skip-browser-warning': '69420',
        'Accept': 'application/json',
      },
    );
    
    print('📡 fetchAllTagihanUser response: ${response.statusCode}');
    print('📄 Response body: ${response.body}');
    
    if (response.statusCode == 200) {
      final responseData = jsonDecode(response.body);
      
      List dataList;
      if (responseData is Map && responseData['success'] == true) {
        dataList = responseData['data'] ?? [];
      } else if (responseData is List) {
        dataList = responseData;
      } else {
        print('Unexpected response format: $responseData');
        return [];
      }

      return dataList.map<Map<String, dynamic>>((item) => {
        "tagihan_id": item["tagihan_id"],
        "nama": item["nama_iuran"],
        "jenis": item["jenis_iuran"],
        "total": "Rp. ${item["nominal"]}", // Backend kirim 'nominal' langsung
        "jumlah": item["nominal"],         // Alias
        "waktu": item["tanggal_jatuh_tempo"],
        "status": item["status"],
        "bulan": item["bulan"],
        "tahun": item["tahun"],
        "periode": item["periode"],
      }).toList();
    } else {
      throw Exception('Gagal memuat semua tagihan user (${response.statusCode}): ${response.body}');
    }
  }

  /// ✅ Method untuk bayar tagihan
  Future<void> bayarTagihan(int tagihanId, String buktiTransfer) async {
    final url = Uri.parse('$baseUrl/tagihan/bayar/$tagihanId');
    
    print('💳 Bayar tagihan ID: $tagihanId');
    
    final response = await http.put(
      url,
      headers: {
        'Content-Type': 'application/json',
        'ngrok-skip-browser-warning': '69420',
      },
      body: jsonEncode({
        'bukti_transfer': buktiTransfer,
      }),
    );

    print('Bayar tagihan response: ${response.statusCode} - ${response.body}');

    if (response.statusCode != 200) {
      throw Exception('Gagal membayar tagihan: ${response.body}');
    }
  }
}
