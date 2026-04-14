import 'package:flutter/material.dart';
import 'package:citrapay/services/api_service.dart';
import 'package:citrapay/services/rumah_api_service.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _teleponController = TextEditingController();
  
  // Rumah selection variables
  List<Rumah> _rumahKosong = [];
  Rumah? _selectedRumah;
  bool _isLoadingRumah = false;
  String _errorMessage = '';
  bool _isLoading = false;
  
  final ApiService _apiService = ApiService();

  @override
  void initState() {
    super.initState();
    _loadRumahKosong();
  }

  @override
  void dispose() {
    _namaController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _teleponController.dispose();
    super.dispose();
  }

  Future<void> _loadRumahKosong() async {
    setState(() {
      _isLoadingRumah = true;
      _errorMessage = '';
    });

    try {
      final rumahKosong = await RumahApiService.getRumahKosong();
      setState(() {
        _rumahKosong = rumahKosong;
        _isLoadingRumah = false;
      });
    } catch (e) {
      setState(() {
        _isLoadingRumah = false;
        _errorMessage = 'Gagal memuat daftar rumah: $e';
      });
    }
  }



  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedRumah == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan pilih rumah terlebih dahulu'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }



    setState(() {
      _isLoading = true;
    });

    try {
      // Step 1: Register user dengan alamat sementara
      final userData = {
        'username': _usernameController.text.trim(),
        'email': _emailController.text.trim(),
        'password': _passwordController.text,
        'nama': _namaController.text.trim(),
        'telepon': _teleponController.text.trim(),
        'alamat': _selectedRumah!.namaLengkap, // Menggunakan nama rumah sebagai alamat
      };

      // Register user
      print('📝 Registering user...');
      final registerResult = await _apiService.registerWarga(userData);
      print('✅ User registered: $registerResult');
      
      // Step 2: Assign user to rumah with default status tetap
      if (registerResult['success'] == true && registerResult['user'] != null) {
        final userId = registerResult['user']['user_id'];
        print('🏠 Assigning rumah ${_selectedRumah!.kodeRumah} to user_id: $userId');
        print('📋 Status kepemilikan: 1 (Tetap)');
        
        try {
          // Assign rumah ke user yang baru dibuat dengan status kepemilikan tetap (1)
          final assignResult = await RumahApiService.gantiPemilikRumah(
            _selectedRumah!.kodeRumah,
            userId,
            statusKepemilikan: 1,
            tanggalMulaiKontrak: null,
            tanggalSelesaiKontrak: null,
          );
          
          if (assignResult['success']) {
            print('✅ Rumah berhasil diassign: ${assignResult['message']}');
          } else {
            print('⚠️ Warning: User berhasil dibuat tapi rumah gagal diassign: ${assignResult['message']}');
          }
        } catch (e) {
          print('❌ Error assign rumah: $e');
          // User tetap berhasil dibuat, hanya rumah yang gagal diassign
          // Bisa diassign manual nanti dari ManajemenRumahPage
        }
      }
      
      // Registration successful
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Registrasi berhasil! Rumah ${_selectedRumah!.kodeRumah} telah ditetapkan. Silakan login.'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 4),
          ),
        );
        
        print('✅ User registered successfully for rumah: ${_selectedRumah!.kodeRumah} at: ${DateTime.now()}');
        
        Navigator.pop(context); // Kembali ke halaman login
      }
    } catch (e) {
      print('Register error: $e');
      
      // Parse error message untuk menampilkan pesan yang lebih user-friendly
      String errorMessage = 'Registrasi gagal. Silakan coba lagi.';
      
      if (e.toString().contains('username') && e.toString().contains('unique')) {
        errorMessage = 'Username sudah digunakan. Pilih username lain.';
      } else if (e.toString().contains('email') && e.toString().contains('unique')) {
        errorMessage = 'Email sudah terdaftar. Gunakan email lain atau login.';
      } else if (e.toString().contains('validation')) {
        errorMessage = 'Data tidak valid. Periksa kembali input Anda.';
      } else if (e.toString().contains('network') || e.toString().contains('connection')) {
        errorMessage = 'Tidak dapat terhubung ke server. Periksa koneksi internet.';
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
          child: Form(
            key: _formKey,
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Tombol Back
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () {
                    Navigator.pop(context);
                  },
                ),
              ),

              // Logo
              Image.asset(
                'assets/images/logo.png',
                height: 150,
              ),
              const SizedBox(height: 12),

              // Judul Daftar
              const Text(
                'Daftar',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'InriaSerif',
                ),
              ),
              const SizedBox(height: 32),

              // Input Nama Lengkap
              TextFormField(
                controller: _namaController,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Nama lengkap tidak boleh kosong';
                  }
                  if (value.trim().length < 2) {
                    return 'Nama lengkap minimal 2 karakter';
                  }
                  return null;
                },
                decoration: const InputDecoration(
                  hintText: 'Nama Lengkap',
                  prefixIcon: Icon(Icons.person_outline),
                  border: UnderlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),

              // Input Username
              TextFormField(
                controller: _usernameController,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Username tidak boleh kosong';
                  }
                  if (value.trim().length < 3) {
                    return 'Username minimal 3 karakter';
                  }
                  if (!RegExp(r'^[a-zA-Z0-9_ ]+$').hasMatch(value.trim())) {
                    return 'Username hanya boleh huruf, angka, underscore, dan spasi';
                  }
                  return null;
                },
                decoration: const InputDecoration(
                  hintText: 'Username',
                  prefixIcon: Icon(Icons.account_circle_outlined),
                  border: UnderlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),

              // Input Email
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Email tidak boleh kosong';
                  }
                  if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value.trim())) {
                    return 'Format email tidak valid';
                  }
                  return null;
                },
                decoration: const InputDecoration(
                  hintText: 'Email',
                  prefixIcon: Icon(Icons.email_outlined),
                  border: UnderlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),

              // Input Password
              TextFormField(
                controller: _passwordController,
                obscureText: true,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Password tidak boleh kosong';
                  }
                  if (value.length < 6) {
                    return 'Password minimal 6 karakter';
                  }
                  return null;
                },
                decoration: const InputDecoration(
                  hintText: 'Password',
                  prefixIcon: Icon(Icons.lock_outline),
                  border: UnderlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),

              // Input Nomor Telepon
              TextFormField(
                controller: _teleponController,
                keyboardType: TextInputType.phone,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Nomor telepon tidak boleh kosong';
                  }
                  if (!RegExp(r'^[0-9+\-\s()]+$').hasMatch(value.trim())) {
                    return 'Format nomor telepon tidak valid';
                  }
                  return null;
                },
                decoration: const InputDecoration(
                  hintText: 'Nomor Telepon',
                  prefixIcon: Icon(Icons.phone_outlined),
                  border: UnderlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),

              // Pilihan Rumah
              if (_errorMessage.isNotEmpty)
                Container(
                  padding: EdgeInsets.all(12),
                  margin: EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.red[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red[300]!),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, color: Colors.red),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage,
                          style: TextStyle(color: Colors.red[700]),
                        ),
                      ),
                    ],
                  ),
                ),

              // Dropdown Pilihan Rumah
              if (_isLoadingRumah)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Row(
                    children: [
                      Icon(Icons.home_outlined, color: Colors.grey[600]),
                      SizedBox(width: 16),
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      SizedBox(width: 12),
                      Text('Memuat daftar rumah...'),
                    ],
                  ),
                )
              else if (_rumahKosong.isEmpty)
                Container(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: Colors.grey)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.home_outlined, color: Colors.grey[600]),
                      SizedBox(width: 16),
                      Icon(Icons.warning, color: Colors.orange, size: 16),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Tidak ada rumah kosong tersedia',
                          style: TextStyle(color: Colors.orange[700]),
                        ),
                      ),
                      TextButton(
                        onPressed: _loadRumahKosong,
                        child: Text('Refresh'),
                      ),
                    ],
                  ),
                )
              else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(top: 16),
                      child: Icon(Icons.home_outlined, color: Colors.grey[600]),
                    ),
                    SizedBox(width: 16),
                    Expanded(
                      child: DropdownButtonFormField<Rumah>(
                        value: _selectedRumah,
                        hint: Text('Pilih Rumah'),
                        isExpanded: true,
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 16),
                        ),
                        validator: (value) {
                          if (value == null) {
                            return 'Silakan pilih rumah';
                          }
                          return null;
                        },
                        onChanged: (Rumah? newValue) {
                          setState(() {
                            _selectedRumah = newValue;
                          });
                        },
                        items: _rumahKosong.map<DropdownMenuItem<Rumah>>((Rumah rumah) {
                          return DropdownMenuItem<Rumah>(
                            value: rumah,
                            child: Row(
                              children: [
                                Container(
                                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.orange[100],
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    rumah.kodeRumah,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.orange[800],
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Rumah ${rumah.kodeRumah} - Blok ${rumah.blok}',
                                    style: TextStyle(fontSize: 14),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 24),

              // Info rumah yang dipilih
              if (_selectedRumah != null)
                Container(
                  margin: EdgeInsets.only(top: 16),
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.green[300]!),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.check_circle, color: Colors.green),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Rumah Terpilih: ${_selectedRumah!.kodeRumah}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.green[700],
                              ),
                            ),
                            Text(
                              'Blok ${_selectedRumah!.blok}',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.green[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 32),

              // Tombol Daftar
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1976D2),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                    elevation: 4,
                  ),
                  onPressed: _isLoading ? null : _register,
                  child: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Text(
                          'Daftar',
                          style: TextStyle(
                            fontFamily: 'InriaSerif',
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 16),
              
              // Link ke Login
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'Sudah punya akun? ',
                    style: TextStyle(
                      fontFamily: 'InriaSerif',
                      color: Colors.grey,
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      Navigator.pop(context); // Kembali ke halaman login
                    },
                    child: const Text(
                      'Login',
                      style: TextStyle(
                        fontFamily: 'InriaSerif',
                        color: Color(0xFF1976D2),
                        fontWeight: FontWeight.bold,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            ),
          ),
        ),
      ),
    );
  }
}
