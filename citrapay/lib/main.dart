import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'page/login_page.dart';
import 'page/tampilan_warga.dart';
import 'page/dashboard_pengurus.dart';
import 'page/dashboard_satpam.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CitraPay',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: const LoginPage(),
      debugShowCheckedModeBanner: false,
      routes: {
        '/tampilan_warga': (context) => const DashboardPage(),
        '/dashboard_pengurus': (context) => const AdminDashboard(),
        '/dashboard_satpam': (context) => const InputPembayaranWargaPage(),
      },
    );
  }
}
