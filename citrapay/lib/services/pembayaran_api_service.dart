import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';
import 'notification_service.dart';

class PembayaranApiService {
  static const String baseUrl =
      'https://unperversive-deonna-illustratively.ngrok-free.dev/api';
  static final NotificationService _notificationService = NotificationService();

  // ✅ Test koneksi ke Laravel server
  static Future<Map<String, dynamic>> testConnection() async {
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/test'),
            headers: {
              'Accept': 'application/json',
              'ngrok-skip-browser-warning': '69420',
            },
          )
          .timeout(Duration(seconds: 10));

      if (response.statusCode == 200) {
        return {
          'success': true,
          'message': 'Laravel server connected successfully',
          'status_code': response.statusCode,
        };
      } else {
        return {
          'success': false,
          'message': 'Laravel server error: ${response.statusCode}',
          'status_code': response.statusCode,
          'body': response.body.substring(0, 200), // First 200 chars
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Connection failed: $e',
        'status_code': 0,
      };
    }
  }

  // ✅ Submit pembayaran MODERN dengan file upload (ONE REQUEST - RECOMMENDED)
  static Future<Map<String, dynamic>> submitPembayaranWithFile({
    required File buktiImage,
    required String userId,
    required String namaIuran,
    required String jenisIuran, // Required sesuai Laravel
    required String bulan,
    required double totalTagihan,
  }) async {
    try {
      // Single request ke Laravel endpoint
      final uri = Uri.parse('$baseUrl/pembayaran');
      final request = http.MultipartRequest('POST', uri);

      // Add headers for ngrok and Laravel
      request.headers.addAll({
        'Accept': 'application/json',
        'ngrok-skip-browser-warning': '69420',
      });

      // Add file
      final multipartFile = await http.MultipartFile.fromPath(
        'bukti_transfer', // Sesuai Laravel validation
        buktiImage.path,
      );
      request.files.add(multipartFile);

      // Add form fields sesuai Laravel validation
      request.fields.addAll({
        'user_id': userId,
        'jenis_iuran': jenisIuran, // 'Iuran tetap' atau 'Iuran Variabel'
        'nama_iuran': namaIuran,
        'bulan': bulan, // Format: 'Oktober 2025'
        'total_tagihan': totalTagihan.toString(),
        'status': 'menunggu_konfirmasi', // Fixed status
      });

      // Send request dengan timeout
      final streamedResponse = await request.send().timeout(
        Duration(seconds: 30),
      );
      final response = await http.Response.fromStream(streamedResponse);

      print('📊 Response Status: ${response.statusCode}');
      print('📊 Response Body: ${response.body}');

      if (response.statusCode == 201 || response.statusCode == 200) {
        try {
          final responseData = json.decode(response.body);
          return {
            'success': true,
            'message':
                responseData['message'] ?? 'Pembayaran berhasil disubmit',
            'data': responseData['data'] ?? responseData,
          };
        } catch (e) {
          // Jika response bukan JSON valid
          return {
            'success': true,
            'message': 'Pembayaran berhasil dikirim (Non-JSON response)',
            'data': {'raw_response': response.body},
          };
        }
      } else if (response.statusCode == 404) {
        return {
          'success': false,
          'message':
              '❌ Endpoint /api/pembayaran tidak ditemukan.\n\nPastikan Laravel server berjalan dan endpoint sudah dibuat!',
          'status_code': 404,
        };
      } else if (response.statusCode == 500) {
        return {
          'success': false,
          'message':
              '❌ Server Error 500.\n\nCek log Laravel untuk detail error.',
          'status_code': 500,
          'details': response.body.substring(0, 300),
        };
      } else {
        try {
          final errorData = json.decode(response.body);
          return {
            'success': false,
            'message':
                errorData['message'] ??
                'Gagal submit pembayaran (${response.statusCode})',
            'status_code': response.statusCode,
          };
        } catch (e) {
          return {
            'success': false,
            'message':
                'HTTP Error ${response.statusCode}: ${response.body.substring(0, 100)}',
            'status_code': response.statusCode,
          };
        }
      }
    } catch (e) {
      if (e.toString().contains('TimeoutException')) {
        return {
          'success': false,
          'message':
              '⏰ Timeout - Server tidak merespons dalam 30 detik.\n\nCek koneksi internet atau server Laravel.',
        };
      } else if (e.toString().contains('SocketException')) {
        return {
          'success': false,
          'message':
              '🌐 Tidak dapat terhubung ke server.\n\nPastikan ngrok atau Laravel server berjalan.',
        };
      } else {
        return {'success': false, 'message': '❌ Error: $e'};
      }
    }
  }

  // ✅ Method untuk mengupdate status tagihan menjadi lunas setelah pembayaran
  static Future<Map<String, dynamic>> updateTagihanStatus({
    required String tagihanId,
    required String status, // 'lunas' atau 'belum_lunas'
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/tagihan/update-status');

      final response = await http
          .put(
            uri,
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'ngrok-skip-browser-warning': '69420',
            },
            body: json.encode({'tagihan_id': tagihanId, 'status': status}),
          )
          .timeout(Duration(seconds: 15));

      print('📊 Update tagihan status - Response: ${response.statusCode}');
      print('📊 Update tagihan body: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        return {
          'success': true,
          'message':
              responseData['message'] ?? 'Status tagihan berhasil diupdate',
          'data': responseData['data'] ?? responseData,
        };
      } else {
        return {
          'success': false,
          'message': 'Failed to update tagihan status: ${response.statusCode}',
          'status_code': response.statusCode,
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'Error updating tagihan status: $e'};
    }
  }

  // ✅ Method untuk submit pembayaran iuran (LEGACY - JSON only)
  Future<Map<String, dynamic>> submitPembayaran({
    required int userId,
    required String jenisIuran,
    required String namaIuran,
    required String bulan,
    required double totalTagihan,
    required String buktiTransferUrl,
    String status = 'menunggu_konfirmasi',
  }) async {
    final url = Uri.parse('$baseUrl/pembayaran');

    print('🔍 Calling URL: $url');
    print(
      '📤 Request data: {userId: $userId, jenisIuran: $jenisIuran, namaIuran: $namaIuran, bulan: $bulan, totalTagihan: $totalTagihan}',
    );

    try {
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'ngrok-skip-browser-warning': '69420',
        },
        body: jsonEncode({
          'user_id': userId,
          'jenis_iuran': jenisIuran,
          'nama_iuran': namaIuran,
          'bulan': bulan,
          'total_tagihan': totalTagihan,
          'bukti_transfer_url': buktiTransferUrl,
          'status': status,
        }),
      );

      print('📥 Response status: ${response.statusCode}');
      print('📥 Response body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseData = jsonDecode(response.body);
        return {
          'success': true,
          'message': responseData['message'] ?? 'Pembayaran berhasil dikirim',
          'data': responseData['data'],
        };
      } else {
        final errorData = jsonDecode(response.body);
        return {
          'success': false,
          'message': errorData['message'] ?? 'Gagal mengirim pembayaran',
          'errors': errorData['errors'],
        };
      }
    } catch (e) {
      print('❌ Error in submitPembayaran: $e');
      return {'success': false, 'message': 'Terjadi kesalahan jaringan: $e'};
    }
  }

  // ✅ Bayar tagihan yang sudah ada dengan upload bukti transfer
  static Future<Map<String, dynamic>> bayarTagihan({
    required File buktiImage,
    required String tagihanId,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/tagihan/$tagihanId/bayar');
      final request = http.MultipartRequest('PUT', uri);

      // Add headers for ngrok and Laravel
      request.headers.addAll({
        'Accept': 'application/json',
        'ngrok-skip-browser-warning': '69420',
      });

      // Add file
      final multipartFile = await http.MultipartFile.fromPath(
        'bukti_transfer',
        buktiImage.path,
      );
      request.files.add(multipartFile);

      // Send request
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        return {
          'success': true,
          'message': responseData['message'],
          'data': responseData['data'],
        };
      } else {
        final errorData = json.decode(response.body);
        return {
          'success': false,
          'message': errorData['message'] ?? 'Gagal bayar tagihan',
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  // ✅ Get tagihan pending dari LocalStorageService
  static Future<List<Map<String, dynamic>>> getTagihanPending({
    required String userId,
  }) async {
    try {
      print(
        '🔥 PembayaranApiService.getTagihanPending called for user: $userId',
      );
      final url = Uri.parse('$baseUrl/tagihan/pending/$userId');
      print('🔍 PembayaranApiService URL: $url');

      final response = await http.get(
        url,
        headers: {
          'Accept': 'application/json',
          'ngrok-skip-browser-warning': '69420',
        },
      );

      print('📡 PembayaranApiService response: ${response.statusCode}');
      print('📋 PembayaranApiService body: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        if (responseData['success'] == true) {
          final result = List<Map<String, dynamic>>.from(responseData['data']);
          print('✅ PembayaranApiService found ${result.length} items');
          return result;
        }
      }

      print(
        '❌ PembayaranApiService returned empty (status: ${response.statusCode})',
      );
      return [];
    } catch (e) {
      print('❌ Error get tagihan pending: $e');
      return [];
    }
  }

  // ✅ NEW: Get tagihan dengan status "Menunggu Konfirmasi" ONLY
  static Future<List<Map<String, dynamic>>> getTagihanMenungguKonfirmasi({
    required String userId,
  }) async {
    try {
      print(
        '🟡 PembayaranApiService.getTagihanMenungguKonfirmasi called for user: $userId',
      );
      final url = Uri.parse('$baseUrl/tagihan/menunggu/$userId');
      print('🔍 PembayaranApiService URL: $url');

      final response = await http.get(
        url,
        headers: {
          'Accept': 'application/json',
          'ngrok-skip-browser-warning': '69420',
        },
      );

      print(
        '📡 PembayaranApiService menunggu response: ${response.statusCode}',
      );
      print('📋 PembayaranApiService menunggu body: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        if (responseData['success'] == true) {
          final result = List<Map<String, dynamic>>.from(responseData['data']);
          print(
            '✅ PembayaranApiService found ${result.length} menunggu konfirmasi items',
          );
          return result;
        }
      }

      print(
        '❌ PembayaranApiService menunggu returned empty (status: ${response.statusCode})',
      );
      return [];
    } catch (e) {
      print('❌ Error get tagihan menunggu konfirmasi: $e');
      return [];
    }
  }

  // ✅ Get tagihan sudah bayar dari LocalStorageService
  static Future<List<Map<String, dynamic>>> getTagihanSudahBayar({
    required String userId,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/tagihan/sudah-bayar/$userId'),
        headers: {
          'Accept': 'application/json',
          'ngrok-skip-browser-warning': '69420',
        },
      );

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        if (responseData['success'] == true) {
          return List<Map<String, dynamic>>.from(responseData['data']);
        }
      }

      return [];
    } catch (e) {
      print('❌ Error get tagihan sudah bayar: $e');
      return [];
    }
  }

  // ✅ Get rekapitulasi tagihan dari LocalStorageService
  static Future<Map<String, dynamic>> getRekapitulasiTagihan() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/tagihan/rekapitulasi'),
        headers: {
          'Accept': 'application/json',
          'ngrok-skip-browser-warning': '69420',
        },
      );

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        if (responseData['success'] == true) {
          return responseData['data'];
        }
      }

      return {};
    } catch (e) {
      print('❌ Error get rekapitulasi: $e');
      return {};
    }
  }

  // ✅ Get daftar iuran yang tersedia dari LocalStorageService
  static Future<List<Map<String, dynamic>>> getDaftarIuran() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/iuran/list'),
        headers: {
          'Accept': 'application/json',
          'ngrok-skip-browser-warning': '69420',
        },
      );

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        if (responseData['success'] == true) {
          return List<Map<String, dynamic>>.from(responseData['data']);
        }
      }

      return [];
    } catch (e) {
      print('❌ Error get daftar iuran: $e');
      return [];
    }
  }

  // ⚠️ Method simulasi upload (DEPRECATED - gunakan submitPembayaranWithFile)
  Future<String?> uploadImageToFirebase(File imageFile) async {
    try {
      print('📤 Simulasi upload gambar...');

      // DEPRECATION: Method ini tidak digunakan lagi
      // Gunakan LocalStorageService.uploadBuktiPembayaran() sebagai gantinya
      final fileName =
          'bukti_transfer_${DateTime.now().millisecondsSinceEpoch}.jpg';

      // Simulasi delay upload (2 detik)
      await Future.delayed(const Duration(seconds: 2));

      // Return simulasi URL Firebase
      final firebaseUrl =
          'https://firebasestorage.googleapis.com/v0/b/citrapay-app.appspot.com/o/bukti_transfer%2F$fileName?alt=media';

      print('✅ Image uploaded successfully: $firebaseUrl');
      return firebaseUrl;
    } catch (e) {
      print('❌ Error uploading to Firebase: $e');
      return null;
    }
  }

  // ✅ Get riwayat pembayaran dari MySQL database (ENHANCED)
  static Future<List<Map<String, dynamic>>> getRiwayatPembayaran({
    required String userId,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/pembayaran/user/$userId'),
        headers: {
          'Accept': 'application/json',
          'ngrok-skip-browser-warning': '69420',
        },
      );

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        if (responseData['success'] == true) {
          List<Map<String, dynamic>> dataList = List<Map<String, dynamic>>.from(
            responseData['data'],
          );

          // Enhanced mapping dengan null safety
          return dataList
              .map<Map<String, dynamic>>(
                (item) => {
                  "pembayaran_id": item["id"] ?? item["pembayaran_id"] ?? 0,
                  "jenis_iuran": item["jenis_iuran"] ?? '',
                  "nama_iuran": item["nama_iuran"] ?? '',
                  "bulan": item["bulan"] ?? '',
                  "total_tagihan": item["total_tagihan"] ?? 0.0,
                  "bukti_transfer_url":
                      item["bukti_transfer_url"] ?? item["bukti_url"] ?? '',
                  "status": item["status"] ?? 'pending',
                  "tanggal_submit": item["created_at"] ?? '',
                  "tanggal_konfirmasi": item["updated_at"] ?? '',
                },
              )
              .toList();
        }
      }

      return [];
    } catch (e) {
      print('❌ Error get riwayat pembayaran: $e');
      return [];
    }
  }

  // ✅ Method untuk mendapatkan status pembayaran spesifik
  Future<Map<String, dynamic>?> getStatusPembayaran(int pembayaranId) async {
    final url = Uri.parse('$baseUrl/pembayaran/$pembayaranId');

    try {
      final response = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'ngrok-skip-browser-warning': '69420',
        },
      );

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);

        if (responseData['success'] == true) {
          return responseData['data'];
        }
      }
      return null;
    } catch (e) {
      print('❌ Error getting payment status: $e');
      return null;
    }
  }

  // ✅ DEPRECATED: Gunakan getTagihanPending sebagai gantinya
  @deprecated
  Future<List<Map<String, dynamic>>> getTagihanBelumBayar(int userId) async {
    // Redirect ke method yang lebih modern
    return await getTagihanPending(userId: userId.toString());
  }

  // ✅ NEW: Get ALL pembayaran dengan status "Menunggu Validasi" untuk pengurus
  static Future<List<Map<String, dynamic>>>
  getAllPembayaranMenungguValidasi() async {
    try {
      print('🔥 PembayaranApiService.getAllPembayaranMenungguValidasi called');
      final url = Uri.parse('$baseUrl/pembayaran/menunggu-validasi');
      print('🔍 URL: $url');

      final response = await http.get(
        url,
        headers: {
          'Accept': 'application/json',
          'ngrok-skip-browser-warning': '69420',
        },
      );

      print('📡 Response status: ${response.statusCode}');
      print('📋 Response body: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        if (responseData['success'] == true) {
          final result = List<Map<String, dynamic>>.from(responseData['data']);
          print('✅ Found ${result.length} pembayaran menunggu validasi');
          return result;
        }
      }

      print('❌ No data found or error (status: ${response.statusCode})');
      return [];
    } catch (e) {
      print('❌ Error getAllPembayaranMenungguValidasi: $e');
      return [];
    }
  }

  // ✅ Validasi data pembayaran via API (untuk development) dari LocalStorageService
  static Future<Map<String, dynamic>> validatePembayaranViaAPI({
    required String userId,
    required String namaIuran,
    required String jenisIuran,
    required String bulan,
    required double totalTagihan,
    required bool hasBuktiTransfer,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/pembayaran/validate');
      final response = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'ngrok-skip-browser-warning': '69420',
        },
        body: json.encode({
          'user_id': userId,
          'nama_iuran': namaIuran,
          'jenis_iuran': jenisIuran,
          'bulan': bulan,
          'total_tagihan': totalTagihan,
          'has_bukti_transfer': hasBuktiTransfer,
        }),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        final errorData = json.decode(response.body);
        return {
          'success': false,
          'message': errorData['message'] ?? 'Validasi gagal',
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'Error validasi: $e'};
    }
  }

  // ✅ Method untuk validasi data CLIENT-SIDE sebelum submit (QUICK VALIDATION)
  static bool validatePembayaranData({
    required String namaIuran,
    required String bulan,
    required String totalTagihan,
    required bool hasBuktiTransfer,
  }) {
    if (namaIuran.trim().isEmpty) {
      return false;
    }
    if (bulan.trim().isEmpty) {
      return false;
    }
    if (totalTagihan.trim().isEmpty) {
      return false;
    }
    final amount = double.tryParse(totalTagihan.trim());
    if (amount == null || amount <= 0) {
      return false;
    }
    if (!hasBuktiTransfer) {
      return false;
    }
    return true;
  }

  // ✅ Method untuk format error message yang user-friendly
  static String getErrorMessage(dynamic error) {
    final errorString = error.toString().toLowerCase();

    if (errorString.contains('network') || errorString.contains('connection')) {
      return 'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.';
    }
    if (errorString.contains('timeout')) {
      return 'Koneksi timeout. Silakan coba lagi.';
    }
    if (errorString.contains('validation')) {
      return 'Data tidak valid. Periksa kembali input Anda.';
    }
    if (errorString.contains('user') && errorString.contains('not found')) {
      return 'User tidak ditemukan. Silakan login ulang.';
    }
    if (errorString.contains('duplicate') ||
        errorString.contains('already exists')) {
      return 'Pembayaran untuk periode ini sudah ada.';
    }
    if (errorString.contains('firebase')) {
      return 'Gagal mengupload bukti transfer. Silakan coba lagi.';
    }

    return 'Terjadi kesalahan. Silakan coba lagi.';
  }

  // ✅ NEW: Validasi pembayaran oleh pengurus
  static Future<Map<String, dynamic>> validasiPembayaran({
    required String pembayaranId,
  }) async {
    try {
      print(
        '🟢 PembayaranApiService.validasiPembayaran called for ID: $pembayaranId',
      );
      final url = Uri.parse('$baseUrl/pembayaran/$pembayaranId/validasi');
      print('🔍 URL: $url');

      final response = await http.put(
        url,
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': '69420',
        },
      );

      print('📡 Validasi response: ${response.statusCode}');
      print('📋 Validasi body: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        if (responseData['success'] == true) {
          print('✅ Pembayaran berhasil divalidasi');

          // 🔔 Kirim notifikasi ke user terkait
          try {
            final userId = responseData['data']?['user_id'] ?? 0;
            if (userId > 0) {
              await _notificationService.createNotification(
                userId: userId,
                title: '✅ Pembayaran Disetujui',
                message:
                    'Pembayaran Anda telah divalidasi dan disetujui oleh pengurus.',
                type: 'payment_approved',
              );
              print('✅ Notifikasi validasi pembayaran berhasil dikirim');
            }
          } catch (e) {
            print('⚠️ Gagal mengirim notifikasi validasi: $e');
          }

          return {
            'success': true,
            'message':
                responseData['message'] ?? 'Pembayaran berhasil divalidasi',
            'data': responseData['data'],
          };
        }
      }

      print('❌ Validasi failed (status: ${response.statusCode})');
      return {'success': false, 'message': 'Gagal memvalidasi pembayaran'};
    } catch (e) {
      print('❌ Error validasiPembayaran: $e');
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  // ✅ NEW: Tolak pembayaran oleh pengurus
  static Future<Map<String, dynamic>> tolakPembayaran({
    required String pembayaranId,
  }) async {
    try {
      print(
        '🔴 PembayaranApiService.tolakPembayaran called for ID: $pembayaranId',
      );
      final url = Uri.parse('$baseUrl/pembayaran/$pembayaranId/tolak');
      print('🔍 URL: $url');

      final response = await http.put(
        url,
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': '69420',
        },
      );

      print('📡 Tolak response: ${response.statusCode}');
      print('📋 Tolak body: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        if (responseData['success'] == true) {
          print('✅ Pembayaran berhasil ditolak');

          // 🔔 Kirim notifikasi ke user terkait
          try {
            final userId = responseData['data']?['user_id'] ?? 0;
            if (userId > 0) {
              await _notificationService.createNotification(
                userId: userId,
                title: '❌ Pembayaran Ditolak',
                message:
                    'Pembayaran Anda ditolak. Silakan hubungi pengurus untuk informasi lebih lanjut.',
                type: 'payment_rejected',
              );
              print('✅ Notifikasi penolakan pembayaran berhasil dikirim');
            }
          } catch (e) {
            print('⚠️ Gagal mengirim notifikasi penolakan: $e');
          }

          return {
            'success': true,
            'message': responseData['message'] ?? 'Pembayaran berhasil ditolak',
            'data': responseData['data'],
          };
        }
      }

      print('❌ Tolak failed (status: ${response.statusCode})');
      return {'success': false, 'message': 'Gagal menolak pembayaran'};
    } catch (e) {
      print('❌ Error tolakPembayaran: $e');
      return {'success': false, 'message': 'Error: $e'};
    }
  }
}
