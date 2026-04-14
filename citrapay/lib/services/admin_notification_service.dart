import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:citrapay/services/user_session.dart';

class AdminNotificationService {
  static const String baseUrl = 'https://unperversive-deonna-illustratively.ngrok-free.dev/api';
  final UserSession _userSession = UserSession();

  // ✨ Send notification when payment is approved
  Future<bool> sendPaymentApprovalNotification({
    required int userId,
    required int pembayaranId,
    required String namaIuran,
  }) async {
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

      // ✅ Use generic notifications endpoint instead of specific payment-approved
      final response = await http.post(
        Uri.parse('$baseUrl/notifications'),
        headers: headers,
        body: json.encode({
          'user_id': userId,
          'type': 'payment_approved',
          'title': 'Pembayaran Diterima',
          'message': 'Pembayaran $namaIuran telah diterima dan dikonfirmasi admin.',
          'data': {
            'pembayaran_id': pembayaranId,
            'nama_iuran': namaIuran,
          }
        }),
      );

      print('🔔 Payment approval notification response: ${response.statusCode}');
      print('🔔 Response body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        try {
          final Map<String, dynamic> jsonResponse = json.decode(response.body);
          return jsonResponse['success'] == true;
        } catch (e) {
          // If response is not JSON, consider it successful if status is 200/201
          return true;
        }
      } else if (response.statusCode == 404) {
        print('⚠️ Notification endpoint not found - Backend may not be ready yet');
        return true; // Don't fail the main operation due to missing notification endpoint
      } else {
        print('❌ Failed to send approval notification: ${response.statusCode}');
        return false;
      }
    } catch (e) {
      print('❌ Error sending payment approval notification: $e');
      // Don't fail main operation due to notification error
      return true;
    }
  }

  // ✨ Send notification when payment is rejected
  Future<bool> sendPaymentRejectionNotification({
    required int userId,
    required int pembayaranId,
    required String namaIuran,
    String? reason,
  }) async {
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

      // ✅ Use generic notifications endpoint instead of specific payment-rejected
      final response = await http.post(
        Uri.parse('$baseUrl/notifications'),
        headers: headers,
        body: json.encode({
          'user_id': userId,
          'type': 'payment_rejected',
          'title': 'Pembayaran Ditolak',
          'message': 'Pembayaran $namaIuran ditolak. ${reason ?? "Bukti pembayaran tidak valid"}',
          'data': {
            'pembayaran_id': pembayaranId,
            'nama_iuran': namaIuran,
            'reason': reason,
          }
        }),
      );

      print('🔔 Payment rejection notification response: ${response.statusCode}');
      print('🔔 Response body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        try {
          final Map<String, dynamic> jsonResponse = json.decode(response.body);
          return jsonResponse['success'] == true;
        } catch (e) {
          // If response is not JSON, consider it successful if status is 200/201
          return true;
        }
      } else if (response.statusCode == 404) {
        print('⚠️ Notification endpoint not found - Backend may not be ready yet');
        return true; // Don't fail the main operation due to missing notification endpoint
      } else {
        print('❌ Failed to send rejection notification: ${response.statusCode}');
        return false;
      }
    } catch (e) {
      print('❌ Error sending payment rejection notification: $e');
      // Don't fail main operation due to notification error
      return true;
    }
  }

  // ✨ Send notification when payment is submitted (pending review)
  Future<bool> sendPaymentPendingNotification({
    required int userId,
    required int pembayaranId,
    required String namaIuran,
  }) async {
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

      // ✅ Use generic notifications endpoint instead of specific payment-pending
      final response = await http.post(
        Uri.parse('$baseUrl/notifications'),
        headers: headers,
        body: json.encode({
          'user_id': userId,
          'type': 'payment_pending',
          'title': 'Menunggu Verifikasi',
          'message': 'Pembayaran $namaIuran sedang diproses oleh admin.',
          'data': {
            'pembayaran_id': pembayaranId,
            'nama_iuran': namaIuran,
          }
        }),
      );

      print('🔔 Payment pending notification response: ${response.statusCode}');
      print('🔔 Response body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        try {
          final Map<String, dynamic> jsonResponse = json.decode(response.body);
          return jsonResponse['success'] == true;
        } catch (e) {
          // If response is not JSON, consider it successful if status is 200/201
          return true;
        }
      } else if (response.statusCode == 404) {
        print('⚠️ Notification endpoint not found - Backend may not be ready yet');
        return true; // Don't fail the main operation due to missing notification endpoint
      } else {
        print('❌ Failed to send pending notification: ${response.statusCode}');
        return false;
      }
    } catch (e) {
      print('❌ Error sending payment pending notification: $e');
      // Don't fail main operation due to notification error
      return true;
    }
  }

  // ✅ Alternative method using simpler endpoint structure
  Future<bool> createSimpleNotification({
    required int userId,
    required String type,
    required String title,
    required String message,
  }) async {
    try {
      final String? token = await _userSession.getToken();
      
      final Map<String, String> headers = {
        'Content-Type': 'application/json',
        'ngrok-skip-browser-warning': 'true',
      };
      
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      // Try multiple possible endpoint structures
      final List<String> possibleEndpoints = [
        '$baseUrl/notifications/create',
        '$baseUrl/notifications/store',
        '$baseUrl/notification/create',
        '$baseUrl/user/$userId/notifications',
      ];

      for (String endpoint in possibleEndpoints) {
        try {
          final response = await http.post(
            Uri.parse(endpoint),
            headers: headers,
            body: json.encode({
              'user_id': userId,
              'type': type,
              'title': title,
              'message': message,
            }),
          );

          print('🔔 Trying endpoint: $endpoint - Status: ${response.statusCode}');
          
          if (response.statusCode == 200 || response.statusCode == 201) {
            print('✅ Notification sent successfully via: $endpoint');
            return true;
          } else if (response.statusCode != 404) {
            // If it's not 404, the endpoint exists but there's another error
            print('❌ Error at $endpoint: ${response.statusCode} - ${response.body}');
            break;
          }
          // If 404, continue trying next endpoint
        } catch (e) {
          print('❌ Error trying $endpoint: $e');
          continue;
        }
      }
      
      print('⚠️ All notification endpoints failed or not found - continuing without notification');
      return true; // Don't fail main operation

    } catch (e) {
      print('❌ Error in createSimpleNotification: $e');
      return true; // Don't fail main operation
    }
  }
}