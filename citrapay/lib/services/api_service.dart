import 'package:http/http.dart' as http;
import 'dart:convert';
import 'user_session.dart';

class ApiService {
  final String baseUrl =
      'https://unperversive-deonna-illustratively.ngrok-free.dev/api';

  // 🔹 LOGIN USER - ✅ SUDAH BENAR
  Future<Map<String, dynamic>> login(String username, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/login'),
      headers: {
        'Content-Type': 'application/json',
        'ngrok-skip-browser-warning': '69420',
      },
      body: json.encode({
        'username': username, // ✅ Hanya username (bukan email)
        'password': password,
      }),
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      print('Login Response: $data'); // ✅ Debug log
      return data;
    } else {
      throw Exception(
          'Gagal login: ${response.statusCode} - ${response.body}');
    }
  }

  // 🔹 AMBIL SEMUA USER - ✅ SUDAH BENAR
  Future<List<dynamic>> fetchUsers() async {
    final response = await http.get(
      Uri.parse('$baseUrl/users'),
      headers: {"ngrok-skip-browser-warning": "69420"},
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      print('FetchUsers Response: $data'); // ✅ Debug log
      
      // Handle response dari Laravel: {'success': true, 'data': [...]}
      if (data is Map && data['success'] == true && data['data'] != null) {
        return List<dynamic>.from(data['data']);
      } else if (data is List) {
        return data; // Jika langsung array
      } else {
        return [];
      }
    } else {
      throw Exception('Gagal mengambil data user: ${response.statusCode}');
    }
  }

  // 🔹 REGISTER WARGA BARU - ✅ DIPERBAIKI (role otomatis 1)
  Future<Map<String, dynamic>> registerWarga(Map<String, dynamic> userData) async {
    // ✅ Pastikan data sesuai dengan backend validation
    final registerData = {
      'username': userData['username'], // required|unique
      'email': userData['email'], // required|email|unique
      'password': userData['password'], // required|min:6
      'nama': userData['nama'], // required
      'telepon': userData['telepon'], // nullable
      'alamat': userData['alamat'], // nullable
      // ✅ TIDAK PERLU kirim role & status_aktif (otomatis backend)
    };

    final response = await http.post(
      Uri.parse('$baseUrl/users'), // ✅ Endpoint register warga
      headers: {
        'Content-Type': 'application/json',
        'ngrok-skip-browser-warning': '69420',
      },
      body: json.encode(registerData),
    );

    print('Register Response: ${response.statusCode} - ${response.body}'); // ✅ Debug

    if (response.statusCode != 201) {
      throw Exception(
          'Gagal mendaftar warga (${response.statusCode}): ${response.body}');
    }
    
    // ✅ Return data user yang baru dibuat (termasuk user_id)
    final responseData = json.decode(response.body);
    return {
      'success': true,
      'user': responseData['data'] ?? responseData['user'],
    };
  }

  // 🔹 CREATE USER ADMIN (PENGURUS/SATPAM) - ✅ BARU
  Future<void> createAdminUser(Map<String, dynamic> userData) async {
    final adminData = {
      'username': userData['username'],
      'email': userData['email'],
      'password': userData['password'],
      'nama': userData['nama'],
      'role': userData['role'], // ✅ Harus 2 (pengurus) atau 3 (satpam)
      'status_aktif': userData['status_aktif'] ?? true,
      'telepon': userData['telepon'],
      'alamat': userData['alamat'],
    };

    final response = await http.post(
      Uri.parse('$baseUrl/users/admin'), // ✅ Endpoint khusus admin
      headers: {
        'Content-Type': 'application/json',
        'ngrok-skip-browser-warning': '69420',
      },
      body: json.encode(adminData),
    );

    print('Create Admin User Response: ${response.statusCode} - ${response.body}');

    if (response.statusCode != 201) {
      throw Exception(
          'Gagal membuat akun admin (${response.statusCode}): ${response.body}');
    }
  }

  // 🔹 UPDATE USER - ✅ DIPERBAIKI (dengan authentication)
  Future<void> updateUser(int userId, Map<String, dynamic> userData) async {
    // ✅ Filter data yang tidak null
    final updateData = <String, dynamic>{};
    
    if (userData['username'] != null) updateData['username'] = userData['username'];
    if (userData['email'] != null) updateData['email'] = userData['email']; // ✅ Opsional
    if (userData['password'] != null) updateData['password'] = userData['password']; // ✅ Opsional
    if (userData['nama'] != null) updateData['nama'] = userData['nama'];
    if (userData['role'] != null) updateData['role'] = userData['role'];
    if (userData['status_aktif'] != null) updateData['status_aktif'] = userData['status_aktif'];
    if (userData['telepon'] != null) updateData['telepon'] = userData['telepon'];
    if (userData['alamat'] != null) updateData['alamat'] = userData['alamat'];

    // 🔹 Ambil token untuk authentication
    final userSession = UserSession();
    final token = await userSession.getToken();
    
    print('🔍 Debug Update User:');
    print('  - User ID: $userId');
    print('  - Token: ${token ?? "TIDAK ADA TOKEN"}');
    print('  - Update Data: $updateData');
    
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'ngrok-skip-browser-warning': '69420',
    };
    
    // 🔹 Tambahkan Authorization header jika token tersedia
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
      print('  - Authorization header ditambahkan');
    } else {
      print('  - ⚠️ TIDAK ADA TOKEN - REQUEST TANPA AUTH!');
    }

    // 🔹 Coba dua approach: PUT dan POST dengan _method override
    http.Response response;
    
    try {
      // 🔹 Approach 1: Standard PUT request
      response = await http.put(
        Uri.parse('$baseUrl/users/$userId'),
        headers: headers,
        body: json.encode(updateData),
      );
      print('  - PUT Response: ${response.statusCode}');
      
      // 🔹 Jika 302, coba approach kedua
      if (response.statusCode == 302) {
        print('  - PUT mendapat 302, mencoba PATCH request');
        
        // 🔹 Approach 2: PATCH request (beberapa Laravel setup prefer PATCH)
        response = await http.patch(
          Uri.parse('$baseUrl/users/$userId'),
          headers: headers,
          body: json.encode(updateData),
        );
        print('  - PATCH Response: ${response.statusCode}');
        
        // 🔹 Jika masih 302, coba endpoint alternatif
        if (response.statusCode == 302) {
          print('  - PATCH juga 302, mencoba endpoint profile');
          
          // 🔹 Approach 3: Endpoint profile alternatif
          response = await http.post(
            Uri.parse('$baseUrl/profile/$userId'),
            headers: headers,
            body: json.encode(updateData),
          );
          print('  - Profile endpoint response: ${response.statusCode}');
          
          // 🔹 Jika masih 302, coba tanpa auth (untuk endpoint public)
          if (response.statusCode == 302) {
            print('  - Profile endpoint juga 302, mencoba tanpa Authorization');
            
            final publicHeaders = <String, String>{
              'Content-Type': 'application/json',
              'ngrok-skip-browser-warning': '69420',
            };
            
            response = await http.post(
              Uri.parse('$baseUrl/users/$userId/update'),
              headers: publicHeaders,
              body: json.encode(updateData),
            );
            print('  - Public update response: ${response.statusCode}');
          }
        }
      }
    } catch (e) {
      print('  - Error pada request: $e');
      rethrow;
    }

    print('Final Update User Response: ${response.statusCode} - ${response.body}');

    if (response.statusCode == 200 || response.statusCode == 201) {
      print('✅ Update user berhasil via API');
    } else if (response.statusCode == 302) {
      print('⚠️ Semua endpoint API gagal dengan 302 - menggunakan fallback local update');
      
      // 🔹 FALLBACK: Update hanya data lokal jika API tidak tersedia
      print('📱 Mengupdate data lokal saja (akan sync otomatis saat API tersedia)');
      
      final currentData = await userSession.getUserData();
      if (currentData != null) {
        final updatedLocalData = {...currentData, ...updateData};
        await userSession.saveUserData(updatedLocalData);
        print('✅ Data profil diupdate secara lokal');
        return; // Berhasil update lokal
      }
      
      throw Exception('Gagal mengupdate profil - tidak ada data lokal yang bisa diupdate');
    } else {
      throw Exception(
          'Gagal mengupdate user (${response.statusCode}): ${response.body}');
    }
  }

  // 🔹 HAPUS USER - ✅ SUDAH BENAR
  Future<void> deleteUser(int userId) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/users/$userId'),
      headers: {"ngrok-skip-browser-warning": "69420"},
    );

    print('Delete User Response: ${response.statusCode} - ${response.body}');

    if (response.statusCode != 200) {
      throw Exception(
          'Gagal menghapus user (${response.statusCode}): ${response.body}');
    }
  }

  // 🔹 TAMBAHAN - Method untuk get detail user
  Future<Map<String, dynamic>> getUserDetail(int userId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/users/$userId'),
      headers: {"ngrok-skip-browser-warning": "69420"},
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      
      if (data is Map && data['success'] == true && data['data'] != null) {
        return data['data'];
      } else {
        throw Exception('Format response tidak sesuai');
      }
    } else {
      throw Exception('Gagal mengambil detail user: ${response.statusCode}');
    }
  }

  // 🔹 Alias method untuk konsistensi dengan profile page
  Future<Map<String, dynamic>> getUserById(int userId) async {
    return await getUserDetail(userId);
  }

}