import 'package:flutter/material.dart';
import 'register_page.dart'; // pastikan file RegisterPage diimport
import '../services/api_service.dart';
import '../services/user_session.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController usernameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final ApiService apiService = ApiService();
  final UserSession userSession = UserSession();
  bool _isLoading = false;

  Future<void> _login() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final data = await apiService.login(
        usernameController.text,
        passwordController.text,
      );

      // ✅ SAVE USER SESSION
      await userSession.saveUserData(data);
      
      // Debug: Print session info
      await userSession.printSessionInfo();

      final int role = int.tryParse(data['role']?.toString() ?? '0') ?? 0;

      // Navigasi berdasarkan role
      if (role == 1) {
        Navigator.pushReplacementNamed(context, '/tampilan_warga');
      } else if (role == 2) {
        Navigator.pushReplacementNamed(context, '/dashboard_pengurus');
      } else if (role == 3) {
        Navigator.pushReplacementNamed(context, '/dashboard_satpam');
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Role tidak dikenali')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Login gagal: $e')),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Logo
              Image.asset(
                'assets/images/logo.png',
                height: 150,
              ),
              const SizedBox(height: 12),

              // Judul Masuk
              const Text(
                'Masuk',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'InriaSerif',
                ),
              ),
              const SizedBox(height: 32),

              // TextField Username
              TextField(
                controller: usernameController,
                decoration: const InputDecoration(
                  hintText: 'Username',
                  prefixIcon: Icon(Icons.person_outline),
                  border: UnderlineInputBorder(),
                ),
                keyboardType: TextInputType.text,
              ),
              const SizedBox(height: 16),

              // TextField Password
              TextField(
                controller: passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  hintText: 'Password',
                  prefixIcon: Icon(Icons.lock_outline),
                  border: UnderlineInputBorder(),
                ),
              ),

              // Lupa Password
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: GestureDetector(
                  onTap: () {
                    // TODO: aksi lupa password
                  },
                  child: const Text(
                    'Lupa Password',
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFF1976D2),
                      fontFamily: 'InriaSerif',
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Belum punya akun + daftar
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'Belum punya akun ? ',
                    style: TextStyle(fontSize: 13, fontFamily: 'InriaSerif'),
                  ),
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const RegisterPage(),
                        ),
                      );
                    },
                    child: const Text(
                      'Daftar',
                      style: TextStyle(
                        fontSize: 13,
                        fontFamily: 'InriaSerif',
                        color: Color(0xFF1976D2),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Tombol Masuk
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
                  onPressed: _isLoading ? null : _login,
                  child: _isLoading
                      ? const CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        )
                      : const Text(
                          'Masuk',
                          style: TextStyle(
                            fontFamily: 'InriaSerif',
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 24),

              // Divider dengan tulisan "Atau"
              Row(
                children: const [
                  Expanded(child: Divider()),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      'Atau',
                      style: TextStyle(fontFamily: 'InriaSerif'),
                    ),
                  ),
                  Expanded(child: Divider()),
                ],
              ),

              const SizedBox(height: 20),

              // Tombol Google
              GestureDetector(
                onTap: () {
                  // TODO: login Google
                },
                child: Image.asset(
                  'assets/images/google.png',
                  height: 40,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
