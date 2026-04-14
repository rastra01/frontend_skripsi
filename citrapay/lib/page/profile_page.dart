import 'package:flutter/material.dart';
import 'package:citrapay/services/user_session.dart';
import 'package:citrapay/services/api_service.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final UserSession _userSession = UserSession();
  final ApiService _apiService = ApiService();
  
  Map<String, dynamic>? _userData;
  bool _isLoading = true;
  bool _isUpdating = false;
  
  // Controllers for editable fields
  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _teleponController = TextEditingController();
  final TextEditingController _alamatController = TextEditingController();
  
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  @override
  void dispose() {
    _namaController.dispose();
    _emailController.dispose();
    _teleponController.dispose();
    _alamatController.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Get user data from session first
      final userData = await _userSession.getUserData();
      
      if (userData != null) {
        // Fetch fresh data from API if we have user ID
        final userId = userData['id'] ?? userData['user_id'];
        if (userId != null) {
          try {
            final freshData = await _apiService.getUserById(int.parse(userId.toString()));
            setState(() {
              _userData = freshData;
              _populateControllers(freshData);
              _isLoading = false;
            });
            return;
          } catch (e) {
            print('❌ Failed to fetch fresh user data: $e');
            // Fall back to session data
          }
        }
        
        // Use session data as fallback
        setState(() {
          _userData = userData;
          _populateControllers(userData);
          _isLoading = false;
        });
      } else {
        // No user data - redirect to login
        if (mounted) {
          Navigator.pushReplacementNamed(context, '/');
        }
      }
    } catch (e) {
      print('❌ Error loading user data: $e');
      setState(() {
        _isLoading = false;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal memuat data profil: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _populateControllers(Map<String, dynamic> userData) {
    _namaController.text = userData['nama']?.toString() ?? '';
    _emailController.text = userData['email']?.toString() ?? '';
    _teleponController.text = userData['telepon']?.toString() ?? '';
    _alamatController.text = userData['alamat']?.toString() ?? '';
  }

  Future<void> _updateProfile() async {
    if (_userData == null) return;
    
    setState(() {
      _isUpdating = true;
    });

    try {
      // 🔍 Debug: Cek token sebelum update
      final userSession = UserSession();
      final token = await userSession.getToken();
      print('🔍 Profile Update Debug:');
      print('  - Token tersedia: ${token != null ? "YA" : "TIDAK"}');
      if (token != null) print('  - Token: $token');
      
      final userId = _userData!['id'] ?? _userData!['user_id'];
      if (userId == null) {
        throw Exception('User ID not found');
      }

      final updatedData = {
        'nama': _namaController.text,
        'email': _emailController.text,
        'telepon': _teleponController.text,
        'alamat': _alamatController.text,
      };

      // Update via API
      await _apiService.updateUser(int.parse(userId.toString()), updatedData);
      
      // Update session data
      final newUserData = {..._userData!, ...updatedData};
      await _userSession.updateUserData(newUserData);
      
      setState(() {
        _userData = newUserData;
        _isEditing = false;
        _isUpdating = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Profil berhasil diperbarui'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      print('❌ Error updating profile: $e');
      setState(() {
        _isUpdating = false;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Gagal memperbarui profil: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _logout() async {
    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          title: Row(
            children: const [
              Icon(Icons.logout, color: Colors.red),
              SizedBox(width: 8),
              Text(
                'Konfirmasi Logout',
                style: TextStyle(
                  fontFamily: 'InriaSerif',
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          content: const Text(
            'Apakah Anda yakin ingin keluar dari aplikasi?',
            style: TextStyle(
              fontFamily: 'InriaSerif',
              fontSize: 16,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text(
                'Batal',
                style: TextStyle(
                  fontFamily: 'InriaSerif',
                  color: Colors.grey,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text(
                'Ya, Keluar',
                style: TextStyle(
                  fontFamily: 'InriaSerif',
                  color: Colors.white,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      try {
        // Clear user session
        await _userSession.clearUserData();
        
        // Navigate to login page and clear all previous routes
        if (mounted) {
          Navigator.of(context).pushNamedAndRemoveUntil(
            '/', // Login page route
            (Route<dynamic> route) => false, // Remove all previous routes
          );
        }
      } catch (e) {
        print('❌ Error during logout: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error saat logout: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF1976D2),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Profil Saya',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
            fontFamily: 'InriaSerif',
          ),
        ),
        actions: [
          if (!_isEditing && !_isLoading)
            IconButton(
              icon: const Icon(Icons.edit, color: Colors.white),
              onPressed: () {
                setState(() {
                  _isEditing = true;
                });
              },
              tooltip: 'Edit Profil',
            ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF1976D2)),
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Memuat data profil...',
                    style: TextStyle(
                      fontFamily: 'InriaSerif',
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            )
          : _userData == null
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: 64,
                        color: Colors.red,
                      ),
                      SizedBox(height: 16),
                      Text(
                        'Gagal memuat data profil',
                        style: TextStyle(
                          fontSize: 18,
                          fontFamily: 'InriaSerif',
                          color: Colors.red,
                        ),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadUserData,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        // Profile Header
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF1976D2), Color(0xFF42A5F5)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.blue.withOpacity(0.3),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              // Profile Avatar
                              Container(
                                width: 100,
                                height: 100,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.1),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.person,
                                  size: 50,
                                  color: Color(0xFF1976D2),
                                ),
                              ),
                              const SizedBox(height: 16),
                              
                              // Name
                              Text(
                                _userData!['nama']?.toString() ?? 'Nama tidak tersedia',
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                  fontFamily: 'InriaSerif',
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 8),
                              
                              // Username & Role
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '@${_userData!['username']}',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Colors.white,
                                    fontFamily: 'InriaSerif',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        
                        const SizedBox(height: 24),
                        
                        // Profile Details
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(15),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.grey.withOpacity(0.1),
                                blurRadius: 10,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Section Title
                              Row(
                                children: [
                                  const Icon(
                                    Icons.info_outline,
                                    color: Color(0xFF1976D2),
                                    size: 24,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    _isEditing ? 'Edit Informasi Profil' : 'Informasi Profil',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF1976D2),
                                      fontFamily: 'InriaSerif',
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              
                              // Form Fields
                              _buildProfileField(
                                'Nama Lengkap',
                                Icons.person_outline,
                                _isEditing ? _namaController : null,
                                _userData!['nama']?.toString() ?? '-',
                              ),
                              
                              _buildProfileField(
                                'Email',
                                Icons.email_outlined,
                                _isEditing ? _emailController : null,
                                _userData!['email']?.toString() ?? '-',
                              ),
                              
                              _buildProfileField(
                                'No. Telepon',
                                Icons.phone_outlined,
                                _isEditing ? _teleponController : null,
                                _userData!['telepon']?.toString() ?? '-',
                              ),
                              
                              _buildProfileField(
                                'Alamat',
                                Icons.location_on_outlined,
                                _isEditing ? _alamatController : null,
                                _userData!['alamat']?.toString() ?? '-',
                                maxLines: 3,
                              ),
                              
                              // Read-only fields
                              _buildProfileField(
                                'Username',
                                Icons.account_circle_outlined,
                                null,
                                '@${_userData!['username']?.toString() ?? '-'}',
                              ),
                              
                              // Action Buttons
                              if (_isEditing) ...[
                                const SizedBox(height: 24),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: _isUpdating ? null : () {
                                          setState(() {
                                            _isEditing = false;
                                          });
                                          _populateControllers(_userData!);
                                        },
                                        style: OutlinedButton.styleFrom(
                                          side: const BorderSide(color: Colors.grey),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          padding: const EdgeInsets.symmetric(vertical: 12),
                                        ),
                                        child: const Text(
                                          'Batal',
                                          style: TextStyle(
                                            fontFamily: 'InriaSerif',
                                            color: Colors.grey,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: ElevatedButton(
                                        onPressed: _isUpdating ? null : _updateProfile,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: const Color(0xFF1976D2),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          padding: const EdgeInsets.symmetric(vertical: 12),
                                        ),
                                        child: _isUpdating
                                            ? const SizedBox(
                                                width: 20,
                                                height: 20,
                                                child: CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                                ),
                                              )
                                            : const Text(
                                                'Simpan',
                                                style: TextStyle(
                                                  fontFamily: 'InriaSerif',
                                                  color: Colors.white,
                                                ),
                                              ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                        
                        const SizedBox(height: 24),
                        
                        // Logout Button
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(15),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.grey.withOpacity(0.1),
                                blurRadius: 10,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: const [
                                  Icon(
                                    Icons.settings_outlined,
                                    color: Color(0xFF1976D2),
                                    size: 24,
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'Pengaturan Akun',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF1976D2),
                                      fontFamily: 'InriaSerif',
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              
                              // Logout Button
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: _logout,
                                  icon: const Icon(Icons.logout, color: Colors.white),
                                  label: const Text(
                                    'Keluar dari Akun',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontFamily: 'InriaSerif',
                                      color: Colors.white,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    padding: const EdgeInsets.symmetric(vertical: 14),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _buildProfileField(
    String label,
    IconData icon,
    TextEditingController? controller,
    String value, {
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 18,
                color: Colors.grey[600],
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey[600],
                  fontFamily: 'InriaSerif',
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          
          if (controller != null)
            // Editable field
            TextFormField(
              controller: controller,
              maxLines: maxLines,
              style: const TextStyle(
                fontSize: 16,
                fontFamily: 'InriaSerif',
              ),
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Color(0xFF1976D2)),
                ),
                filled: true,
                fillColor: Colors.grey[50],
              ),
            )
          else
            // Read-only field
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 16,
                  fontFamily: 'InriaSerif',
                ),
              ),
            ),
        ],
      ),
    );
  }
}