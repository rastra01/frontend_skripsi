import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:citrapay/services/user_session.dart';

class NotificationService {
  // ✅ Updated ke ngrok URL yang sudah kita setup
  static const String baseUrl =
      'https://unperversive-deonna-illustratively.ngrok-free.dev/api';
  final UserSession _userSession = UserSession();

  // ✨ Fetch notifikasi untuk user tertentu
  Future<List<Map<String, dynamic>>> fetchNotifications(int userId) async {
    try {
      final String? token = await _userSession.getToken();

      // ✅ Prepare headers with optional token
      final Map<String, String> headers = {
        'Content-Type': 'application/json',
        'ngrok-skip-browser-warning': 'true', // ✅ Tambahkan untuk ngrok
      };

      // Add Authorization header only if token is available
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      final response = await http.get(
        Uri.parse('$baseUrl/notifications/$userId'),
        headers: headers,
      );

      print('🔔 Notification API Response Status: ${response.statusCode}');
      print('🔔 Notification API Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonResponse = json.decode(response.body);

        if (jsonResponse['success'] == true) {
          final List<dynamic> data = jsonResponse['data'] ?? [];
          print('✅ Successfully fetched ${data.length} notifications');
          return data.map((item) => item as Map<String, dynamic>).toList();
        } else {
          print('⚠️ API returned success=false: ${jsonResponse['message']}');
          // Return empty list instead of throwing
          return [];
        }
      } else if (response.statusCode == 404) {
        // Tidak ada notifikasi, return empty list
        print('ℹ️ No notifications found (404) - returning empty list');
        return [];
      } else {
        print('❌ Server error: ${response.statusCode}');
        // Return empty list instead of throwing
        return [];
      }
    } catch (e) {
      print('❌ Exception fetching notifications: $e');
      // Return empty list instead of throwing
      return [];
    }
  }

  // ✨ Mark notifikasi sebagai sudah dibaca
  Future<bool> markAsRead(int notificationId) async {
    try {
      final String? token = await _userSession.getToken();

      // ✅ Prepare headers with optional token
      final Map<String, String> headers = {
        'Content-Type': 'application/json',
        'ngrok-skip-browser-warning': 'true', // ✅ Tambahkan untuk ngrok
      };

      // Add Authorization header only if token is available
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      final response = await http.put(
        Uri.parse('$baseUrl/notifications/$notificationId/read'),
        headers: headers,
      );

      print('📖 Mark as read Response Status: ${response.statusCode}');
      print('📖 Mark as read Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonResponse = json.decode(response.body);
        return jsonResponse['success'] == true;
      } else {
        throw Exception('Server error: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error marking notification as read: $e');
      return false;
    }
  }

  // ✨ Get count notifikasi yang belum dibaca
  Future<int> getUnreadCount(int userId) async {
    try {
      print('🔢 [getUnreadCount] Fetching unread count for user $userId...');
      final notifications = await fetchNotifications(userId);
      print('   📋 Total notifications fetched: ${notifications.length}');
      
      final unreadCount = notifications
          .where((n) => n['is_read'] == false || n['is_read'] == 0)
          .length;
      
      print('   🔔 Unread count: $unreadCount');
      
      // Debug: tampilkan semua notifikasi
      for (var notif in notifications) {
        print('   📨 ID: ${notif['id']}, Title: ${notif['title']}, Read: ${notif['is_read']}');
      }
      
      return unreadCount;
    } catch (e) {
      print('❌ Error getting unread count: $e');
      print('   ⚠️ Returning 0 as fallback');
      return 0;
    }
  }

  // ✨ Tambahan: Method untuk menggunakan endpoint unread count yang lebih efisien
  Future<int> getUnreadCountFromAPI(int userId) async {
    try {
      final String? token = await _userSession.getToken();

      // ✅ Prepare headers with optional token
      final Map<String, String> headers = {
        'Content-Type': 'application/json',
        'ngrok-skip-browser-warning': 'true',
      };

      // Add Authorization header only if token is available
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      final response = await http.get(
        Uri.parse('$baseUrl/notifications/$userId/unread-count'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonResponse = json.decode(response.body);
        if (jsonResponse['success'] == true) {
          return jsonResponse['data']['unread_count'] ?? 0;
        }
      }
      return 0;
    } catch (e) {
      print('❌ Error getting unread count from API: $e');
      return 0;
    }
  }

  // ✨ Tambahan: Mark all notifications as read
  Future<bool> markAllAsRead(int userId) async {
    try {
      final String? token = await _userSession.getToken();

      // ✅ Prepare headers with optional token
      final Map<String, String> headers = {
        'Content-Type': 'application/json',
        'ngrok-skip-browser-warning': 'true',
      };

      // Add Authorization header only if token is available
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      final response = await http.put(
        Uri.parse('$baseUrl/notifications/$userId/mark-all-read'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonResponse = json.decode(response.body);
        return jsonResponse['success'] == true;
      }
      return false;
    } catch (e) {
      print('❌ Error marking all notifications as read: $e');
      return false;
    }
  }

  // ✨ Create notification for all users (broadcast)
  Future<bool> createNotificationForAllUsers({
    required String title,
    required String message,
    String type = 'info',
  }) async {
    try {
      print('📢 [BROADCAST] Creating notification for all users...');
      print('   📝 Title: $title');
      print('   💬 Message: $message');
      print('   🏷️ Type: $type');

      final String? token = await _userSession.getToken();

      final Map<String, String> headers = {
        'Content-Type': 'application/json',
        'ngrok-skip-browser-warning': 'true',
        'Accept': 'application/json',
      };

      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      final uri = Uri.parse('$baseUrl/notifications/broadcast');
      print('   🌐 URL: $uri');

      final response = await http
          .post(
            uri,
            headers: headers,
            body: json.encode({
              'title': title,
              'message': message,
              'type': type,
            }),
          )
          .timeout(const Duration(seconds: 10));

      print('📢 Response Status: ${response.statusCode}');
      print('📢 Response Body: ${response.body}');

      if (response.statusCode == 201 || response.statusCode == 200) {
        final Map<String, dynamic> jsonResponse = json.decode(response.body);
        final success = jsonResponse['success'] == true;
        if (success) {
          print('✅ Broadcast notification sent successfully!');
        }
        return success;
      } else if (response.statusCode == 404) {
        print(
          '❌ BACKEND ERROR: Endpoint /api/notifications/broadcast NOT FOUND!',
        );
        print('   ⚠️ Laravel backend belum memiliki endpoint ini.');
        print('   📋 Endpoint yang diperlukan di Laravel:');
        print('      POST /api/notifications/broadcast');
        return false;
      }
      print('❌ Unexpected status: ${response.statusCode}');
      return false;
    } catch (e) {
      print('❌ EXCEPTION creating broadcast notification: $e');
      print('   Kemungkinan: Backend tidak running atau endpoint belum ada');
      return false;
    }
  }

  // ✨ Create notification for specific user
  Future<bool> createNotification({
    required int userId,
    required String title,
    required String message,
    String type = 'info',
  }) async {
    try {
      print('🔔 [CREATE] Creating notification for user $userId...');
      print('   📝 Title: $title');
      print('   💬 Message: $message');
      print('   🏷️ Type: $type');

      final String? token = await _userSession.getToken();

      final Map<String, String> headers = {
        'Content-Type': 'application/json',
        'ngrok-skip-browser-warning': 'true',
        'Accept': 'application/json',
      };

      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      final uri = Uri.parse('$baseUrl/notifications');
      print('   🌐 URL: $uri');

      final response = await http
          .post(
            uri,
            headers: headers,
            body: json.encode({
              'user_id': userId,
              'title': title,
              'message': message,
              'type': type,
            }),
          )
          .timeout(const Duration(seconds: 10));

      print('🔔 Response Status: ${response.statusCode}');
      print('🔔 Response Body: ${response.body}');

      if (response.statusCode == 201 || response.statusCode == 200) {
        final Map<String, dynamic> jsonResponse = json.decode(response.body);
        final success = jsonResponse['success'] == true;
        if (success) {
          print('✅ Notification created successfully for user $userId!');
        }
        return success;
      } else if (response.statusCode == 404) {
        print('❌ BACKEND ERROR: Endpoint /api/notifications NOT FOUND!');
        print('   ⚠️ Laravel backend belum memiliki endpoint ini.');
        print('   📋 Endpoint yang diperlukan di Laravel:');
        print('      POST /api/notifications');
        return false;
      }
      print('❌ Unexpected status: ${response.statusCode}');
      return false;
    } catch (e) {
      print('❌ EXCEPTION creating notification: $e');
      print('   Kemungkinan: Backend tidak running atau endpoint belum ada');
      return false;
    }
  }
}
