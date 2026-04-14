import 'dart:convert';
import 'package:http/http.dart' as http;

// Model Classes
class Rumah {
  final int rumahId;
  final String blok;
  final int nomor;
  final String kodeRumah;
  final int? userId;
  final String? namaPemilik;
  final String? teleponPemilik;
  final String statusHunian;
  final int statusKepemilikan; // 0=kosong, 1=tetap, 2=kontrak
  final DateTime? tanggalMulaiKontrak;
  final DateTime? tanggalSelesaiKontrak;
  final DateTime? tanggalHuni;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Rumah({
    required this.rumahId,
    required this.blok,
    required this.nomor,
    required this.kodeRumah,
    this.userId,
    this.namaPemilik,
    this.teleponPemilik,
    required this.statusHunian,
    this.statusKepemilikan = 0,
    this.tanggalMulaiKontrak,
    this.tanggalSelesaiKontrak,
    this.tanggalHuni,
    this.createdAt,
    this.updatedAt,
  });

  factory Rumah.fromJson(Map<String, dynamic> json) {
    return Rumah(
      rumahId: json['rumah_id'] ?? 0,
      blok: json['blok'] ?? '',
      nomor: json['nomor'] ?? 0,
      kodeRumah: json['kode_rumah'] ?? '',
      userId: json['user_id'],
      namaPemilik: json['nama_pemilik'],
      teleponPemilik: json['telepon_pemilik'],
      statusHunian: json['status_hunian'] ?? 'kosong',
      statusKepemilikan: json['status_kepemilikan'] ?? 0,
      tanggalMulaiKontrak: json['tanggal_mulai_kontrak'] != null
          ? DateTime.parse(json['tanggal_mulai_kontrak'])
          : null,
      tanggalSelesaiKontrak: json['tanggal_selesai_kontrak'] != null
          ? DateTime.parse(json['tanggal_selesai_kontrak'])
          : null,
      tanggalHuni: json['tanggal_huni'] != null 
          ? DateTime.parse(json['tanggal_huni']) 
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'])
          : null,
    );
  }

  bool get isKosong => statusHunian == 'kosong';
  bool get isBerpenghuni => statusHunian == 'berpenghuni';
  bool get isTetap => statusKepemilikan == 1;
  bool get isKontrak => statusKepemilikan == 2;
  bool get belumDitempati => statusKepemilikan == 0;
  
  String get statusEmoji => isBerpenghuni ? '🏠' : '🏚️';
  String get kepemilikanEmoji {
    if (isKontrak) return '📋';
    if (isTetap) return '🏡';
    return '🏚️'; // kosong
  }
  String get namaLengkap => 'Rumah $kodeRumah';
  
  // Cek apakah kontrak akan segera habis (dalam 30 hari)
  bool get kontrakAkanHabis {
    if (!isKontrak || tanggalSelesaiKontrak == null) return false;
    final diff = tanggalSelesaiKontrak!.difference(DateTime.now()).inDays;
    return diff > 0 && diff <= 30;
  }
  
  // Cek apakah kontrak sudah habis
  bool get kontrakHabis {
    if (!isKontrak || tanggalSelesaiKontrak == null) return false;
    return tanggalSelesaiKontrak!.isBefore(DateTime.now());
  }
}

class RumahSummary {
  final int totalRumah;
  final int berpenghuni;
  final int kosong;
  final int blokA;
  final int blokB;
  final int blokC;

  RumahSummary({
    required this.totalRumah,
    required this.berpenghuni,
    required this.kosong,
    required this.blokA,
    required this.blokB,
    required this.blokC,
  });

  factory RumahSummary.fromJson(Map<String, dynamic> json) {
    return RumahSummary(
      totalRumah: json['total_rumah'] ?? 0,
      berpenghuni: json['berpenghuni'] ?? 0,
      kosong: json['kosong'] ?? 0,
      blokA: json['blok_a'] ?? 0,
      blokB: json['blok_b'] ?? 0,
      blokC: json['blok_c'] ?? 0,
    );
  }
}

class WargaTanpaRumah {
  final int userId;
  final String nama;
  final String? email;
  final String? telepon;
  final String? alamat;

  WargaTanpaRumah({
    required this.userId,
    required this.nama,
    this.email,
    this.telepon,
    this.alamat,
  });

  factory WargaTanpaRumah.fromJson(Map<String, dynamic> json) {
    return WargaTanpaRumah(
      userId: json['user_id'] ?? 0,
      nama: json['nama'] ?? '',
      email: json['email'],
      telepon: json['telepon'],
      alamat: json['alamat'],
    );
  }
}

class RumahApiService {
  // Update BASE_URL sesuai dengan IP/domain server Laravel Anda
  static const String BASE_URL = 'https://unperversive-deonna-illustratively.ngrok-free.dev/api';

  /// 🏠 GET /api/rumah
  /// Mengambil semua data rumah (65 rumah) dengan status
  /// 
  /// Returns:
  /// {
  ///   "success": true,
  ///   "message": "Data rumah berhasil diambil",
  ///   "data": [List<Rumah>],
  ///   "summary": RumahSummary
  /// }
  static Future<Map<String, dynamic>> getAllRumah() async {
    try {
      final response = await http.get(
        Uri.parse('$BASE_URL/rumah'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'ngrok-skip-browser-warning': '69420',
        },
      );

      print('📡 Response status: ${response.statusCode}');
      print('📄 Response body: ${response.body}');
      
      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        
        print('✅ Response decoded successfully');
        print('📊 Data type: ${responseData['data'].runtimeType}');
        
        final List<Rumah> rumahList = (responseData['data'] as List)
            .map((item) => Rumah.fromJson(item))
            .toList();
        
        print('✅ Rumah list created: ${rumahList.length} items');
        
        final RumahSummary summary = RumahSummary.fromJson(responseData['summary'] ?? {});
        
        print('✅ Summary created: ${summary.totalRumah} total rumah');
        
        return {
          'success': true,
          'message': responseData['message'] ?? 'Data berhasil diambil',
          'rumah_list': rumahList,
          'summary': summary,
        };
      } else {
        print('❌ HTTP Error: ${response.statusCode}');
        print('📄 Error body: ${response.body}');
        throw Exception('Failed to load rumah: ${response.statusCode}\nResponse: ${response.body}');
      }
    } catch (e, stackTrace) {
      print('❌ Exception in getAllRumah: $e');
      print('📍 Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// 🏘️ GET /api/rumah/kosong
  /// Mengambil daftar rumah yang kosong saja
  static Future<List<Rumah>> getRumahKosong() async {
    try {
      final response = await http.get(
        Uri.parse('$BASE_URL/rumah/kosong'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'ngrok-skip-browser-warning': '69420',
        },
      );

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        
        return (responseData['data'] as List)
            .map((item) => Rumah.fromJson(item))
            .toList();
      } else {
        throw Exception('Failed to load rumah kosong: ${response.statusCode}');
      }
    } catch (e) {
      print('Error getting rumah kosong: $e');
      return [];
    }
  }

  /// 👥 GET /api/warga/tanpa-rumah
  /// Mengambil daftar warga yang belum punya rumah
  static Future<List<WargaTanpaRumah>> getWargaTanpaRumah() async {
    try {
      final response = await http.get(
        Uri.parse('$BASE_URL/warga/tanpa-rumah'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'ngrok-skip-browser-warning': '69420',
        },
      );

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        
        return (responseData['data'] as List)
            .map((item) => WargaTanpaRumah.fromJson(item))
            .toList();
      } else {
        throw Exception('Failed to load warga tanpa rumah: ${response.statusCode}');
      }
    } catch (e) {
      print('Error getting warga tanpa rumah: $e');
      return [];
    }
  }

  /// 🔄 PUT /api/rumah/{kode_rumah}/ganti-pemilik
  /// Transfer kepemilikan rumah ke warga lain
  /// 
  /// Parameters:
  /// - kodeRumah: Kode rumah yang akan diganti pemiliknya (e.g., "C5")
  /// - userIdBaru: User ID warga yang akan menempati rumah
  /// - statusKepemilikan: Status kepemilikan (0=kosong, 1=tetap, 2=kontrak)
  /// - tanggalMulaiKontrak: Tanggal mulai kontrak (optional, untuk kontrak)
  /// - tanggalSelesaiKontrak: Tanggal selesai kontrak (optional, untuk kontrak)
  static Future<Map<String, dynamic>> gantiPemilikRumah(
  String kodeRumah,
  int userIdBaru, {
  int? statusKepemilikan,
  DateTime? tanggalMulaiKontrak,
  DateTime? tanggalSelesaiKontrak,
  }) async {
    try {
      print('');
      print('🔷🔷🔷 RUMAH API SERVICE 🔷🔷🔷');
      print('📍 Endpoint: $BASE_URL/rumah/$kodeRumah/ganti-pemilik');
      print('📊 Input Parameters:');
      print('   - kodeRumah             : $kodeRumah');
      print('   - userIdBaru            : $userIdBaru');
      print('   - statusKepemilikan     : $statusKepemilikan (type: ${statusKepemilikan.runtimeType})');
      print('   - tanggalMulaiKontrak   : $tanggalMulaiKontrak');
      print('   - tanggalSelesaiKontrak : $tanggalSelesaiKontrak');
      
      final statusToSend = statusKepemilikan ?? 1;
      print('   - statusToSend (final)  : $statusToSend');
      
      final body = {
        'user_id_baru': userIdBaru,
        'status_kepemilikan': statusToSend, // SELALU kirim
        if (tanggalMulaiKontrak != null) 
          'tanggal_mulai_kontrak': tanggalMulaiKontrak.toIso8601String().split('T')[0],
        if (tanggalSelesaiKontrak != null) 
          'tanggal_selesai_kontrak': tanggalSelesaiKontrak.toIso8601String().split('T')[0],
      };
      
      print('');
      print('📤 REQUEST BODY (JSON):');
      print(json.encode(body));
      print('');
      
      final response = await http.put(
        Uri.parse('$BASE_URL/rumah/$kodeRumah/ganti-pemilik'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'ngrok-skip-browser-warning': '69420',
        },
        body: json.encode(body),
      );

      print('📥 Response Status: ${response.statusCode}');
      print('📥 Response Body: ${response.body}');
      print('🔷🔷🔷🔷🔷🔷🔷🔷🔷🔷🔷🔷🔷🔷🔷🔷');
      print('');    final responseData = json.decode(response.body);

    if (response.statusCode == 200) {
      return {
        'success': responseData['success'],
        'message': responseData['message'],
        'data': responseData['data'],
      };
    } else {
      return {
        'success': false,
        'message': responseData['message'] ?? 'Gagal mengganti pemilik',
      };
    }
  } catch (e) {
    print('❌ Error: $e');
    throw Exception('Error ganti pemilik rumah: $e');
  }
}

  /// 🗑️ PUT /api/rumah/{kode_rumah}/kosongkan
  /// Kosongkan rumah (reset ke placeholder)
  static Future<Map<String, dynamic>> kosongkanRumah(String kodeRumah) async {
    try {
      final response = await http.put(
        Uri.parse('$BASE_URL/rumah/$kodeRumah/kosongkan'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'ngrok-skip-browser-warning': '69420',
        },
      );

      final responseData = json.decode(response.body);

      if (response.statusCode == 200) {
        return {
          'success': responseData['success'],
          'message': responseData['message'],
        };
      } else {
        return {
          'success': false,
          'message': responseData['message'] ?? 'Gagal mengosongkan rumah',
        };
      }
    } catch (e) {
      throw Exception('Error kosongkan rumah: $e');
    }
  }
}
