import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class UserSession {
  static const String _userDataKey = 'user_data';
  static const String _isLoggedInKey = 'is_logged_in';
  
  // Singleton pattern
  static final UserSession _instance = UserSession._internal();
  factory UserSession() => _instance;
  UserSession._internal();
  
  // In-memory cache for better performance
  Map<String, dynamic>? _cachedUserData;
  bool? _cachedIsLoggedIn;
  
  /// Save user data after successful login
  Future<void> saveUserData(Map<String, dynamic> userData) async {
    final prefs = await SharedPreferences.getInstance();
    
    // ✅ Normalize user data - handle both 'id' and 'user_id' fields
    final normalizedData = Map<String, dynamic>.from(userData);
    
    // Ensure we have 'id' field from either 'user_id' or 'id'
    if (normalizedData['user_id'] != null && normalizedData['id'] == null) {
      normalizedData['id'] = normalizedData['user_id'];
    }
    
    // Save to SharedPreferences
    await prefs.setString(_userDataKey, json.encode(normalizedData));
    await prefs.setBool(_isLoggedInKey, true);
    
    // Update cache
    _cachedUserData = normalizedData;
    _cachedIsLoggedIn = true;
    
    print('✅ User session saved: ${normalizedData['username']} (ID: ${normalizedData['id']})');
  }
  
  /// Get current user data
  Future<Map<String, dynamic>?> getUserData() async {
    // Return cached data if available
    if (_cachedUserData != null) {
      return _cachedUserData;
    }
    
    final prefs = await SharedPreferences.getInstance();
    final userDataString = prefs.getString(_userDataKey);
    
    if (userDataString != null) {
      try {
        _cachedUserData = json.decode(userDataString);
        return _cachedUserData;
      } catch (e) {
        print('❌ Error parsing user data: $e');
        await clearUserData(); // Clear corrupted data
        return null;
      }
    }
    
    return null;
  }
  
  /// Get current user ID as String (for API calls)
  Future<String?> getUserId() async {
    final userData = await getUserData();
    // ✅ Try both 'id' and 'user_id' fields
    final userId = userData?['id'] ?? userData?['user_id'];
    return userId?.toString();
  }
  
  /// Get current user ID as int
  Future<int?> getUserIdInt() async {
    final userData = await getUserData();
    // ✅ Try both 'id' and 'user_id' fields
    final userId = userData?['id'] ?? userData?['user_id'];
    return int.tryParse(userId?.toString() ?? '');
  }
  
  /// Get current user role
  Future<int?> getUserRole() async {
    final userData = await getUserData();
    return int.tryParse(userData?['role']?.toString() ?? '');
  }
  
  /// Get current username
  Future<String?> getUsername() async {
    final userData = await getUserData();
    return userData?['username']?.toString();
  }
  
  /// Get current user full name
  Future<String?> getUserName() async {
    final userData = await getUserData();
    return userData?['nama']?.toString();
  }
  
  /// Get current user token (for API authentication)
  Future<String?> getToken() async {
    final userData = await getUserData();
    // ✅ Try multiple possible token field names
    return userData?['token'] ?? userData?['access_token'] ?? userData?['api_token'];
  }
  
  /// Check if user is logged in
  Future<bool> isLoggedIn() async {
    // Return cached value if available
    if (_cachedIsLoggedIn != null) {
      return _cachedIsLoggedIn!;
    }
    
    final prefs = await SharedPreferences.getInstance();
    final isLoggedIn = prefs.getBool(_isLoggedInKey) ?? false;
    final userData = await getUserData();
    
    // User is logged in if both conditions are true
    _cachedIsLoggedIn = isLoggedIn && userData != null;
    return _cachedIsLoggedIn!;
  }
  
  /// Clear user session (logout)
  Future<void> clearUserData() async {
    final prefs = await SharedPreferences.getInstance();
    
    // Remove from SharedPreferences
    await prefs.remove(_userDataKey);
    await prefs.remove(_isLoggedInKey);
    
    // Clear cache
    _cachedUserData = null;
    _cachedIsLoggedIn = null;
    
    print('🚪 User session cleared');
  }
  
  /// Update user data (after profile update)
  Future<void> updateUserData(Map<String, dynamic> updatedData) async {
    final currentData = await getUserData();
    if (currentData != null) {
      // Merge updated data with current data
      final mergedData = {...currentData, ...updatedData};
      await saveUserData(mergedData);
    }
  }
  
  /// Debug: Print current session info
  Future<void> printSessionInfo() async {
    final userData = await getUserData();
    final isLoggedIn = await this.isLoggedIn();
    final userId = await getUserId();
    final token = await getToken();
    
    print('=== USER SESSION INFO ===');
    print('Logged in: $isLoggedIn');
    print('Token available: ${token != null ? "YA" : "TIDAK"}');
    if (token != null) print('Token: $token');
    if (userData != null) {
      print('User ID: $userId (from ${userData['id'] != null ? 'id' : 'user_id'} field)');
      print('Username: ${userData['username']}');
      print('Name: ${userData['nama']}');
      print('Role: ${userData['role']}');
      print('Email: ${userData['email']}');
      print('Raw data keys: ${userData.keys.toList()}');
    } else {
      print('No user data available');
    }
    print('========================');
  }
}