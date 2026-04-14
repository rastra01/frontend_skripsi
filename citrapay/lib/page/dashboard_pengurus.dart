import 'dart:async';
import 'package:citrapay/page/atur_iuran.dart';
import 'package:citrapay/page/laporan_pengurus.dart';
import 'package:citrapay/page/pantau_iuran.dart';
import 'package:citrapay/page/atur_pengumuman.dart';
import 'package:citrapay/page/profile_page.dart';
import 'package:citrapay/page/manajemen_rumah_page.dart';
import 'package:citrapay/page/notification_page.dart';
import 'package:flutter/material.dart';
import 'package:citrapay/services/admin_service.dart';
import 'package:citrapay/services/notification_service.dart';
import 'package:citrapay/services/user_session.dart';
import 'package:fl_chart/fl_chart.dart';
import 'cek_bayar.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({Key? key}) : super(key: key);

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard>
    with WidgetsBindingObserver {
  final AdminService _api = AdminService();
  final NotificationService _notificationService = NotificationService();
  final UserSession _userSession = UserSession();
  bool _loading = true;
  int totalUsers = 0;
  double pemasukan = 0;
  double pengeluaran = 0;
  List<double> pemasukanBulanan = List.filled(12, 0);
  List<double> pengeluaranBulanan = List.filled(12, 0);
  double saldo = 0;
  double persenLunas = 0;
  int kepalaKeluarga = 0;
  List<dynamic> recentPengumuman = [];
  int _unreadNotificationCount = 0;
  int? _currentUserId;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeSession();
    _loadMetrics();
    _startAutoRefresh();
  }

  Future<void> _initializeSession() async {
    _currentUserId = await _userSession.getUserIdInt();
    print('🔐 [PENGURUS SESSION] User ID: $_currentUserId');
    _loadNotificationCount();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      _loadNotificationCount();
    }
  }

  void _startAutoRefresh() {
    _refreshTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (mounted) {
        _loadNotificationCount();
      }
    });
  }

  Future<void> _loadNotificationCount() async {
    if (!mounted) return;

    // Make sure we have user ID first
    if (_currentUserId == null) {
      print('⚠️ [PENGURUS] Cannot load notifications: User ID not available yet');
      return;
    }

    try {
      print('🔄 [PENGURUS] Loading notifications for user $_currentUserId...');
      final unreadCount = await _notificationService.getUnreadCount(_currentUserId!);
      if (mounted) {
        setState(() {
          _unreadNotificationCount = unreadCount;
        });
        print('✅ [PENGURUS] Badge updated: $unreadCount unread');
      }
    } catch (e) {
      print('❌ [PENGURUS] Error loading notification count: $e');
      if (mounted) {
        setState(() {
          _unreadNotificationCount = 0;
        });
      }
    }
  }

  Future<void> _loadMetrics() async {
    try {
      print('🔥 DashboardPengurus - Starting to load metrics...');
      final data = await _api.fetchAdminMetrics();
      print('✅ DashboardPengurus - Metrics data received: $data');

      // 🐛 Debug individual field types
      print('📊 Field types debug:');
      print(
        '  total_users: ${data['total_users']} (${data['total_users'].runtimeType})',
      );
      print(
        '  pemasukan: ${data['pemasukan']} (${data['pemasukan'].runtimeType})',
      );
      print(
        '  pengeluaran: ${data['pengeluaran']} (${data['pengeluaran'].runtimeType})',
      );
      print('  saldo: ${data['saldo']} (${data['saldo'].runtimeType})');
      print(
        '  persen_lunas: ${data['persen_lunas']} (${data['persen_lunas'].runtimeType})',
      );
      print(
        '  kepala_keluarga: ${data['kepala_keluarga']} (${data['kepala_keluarga'].runtimeType})',
      );

      dynamic pemasukanData = data['pemasukan_bulanan'] ?? List.filled(12, 0);
      dynamic pengeluaranData =
          data['pengeluaran_bulanan'] ?? List.filled(12, 0);

      List<double> pemasukanBulananTemp;
      List<double> pengeluaranBulananTemp;

      if (pemasukanData is Map) {
        pemasukanBulananTemp = List<double>.generate(12, (i) {
          return _safeToDouble(pemasukanData['${i + 1}']);
        });
      } else if (pemasukanData is List) {
        pemasukanBulananTemp = pemasukanData
            .map((v) => _safeToDouble(v))
            .toList();
      } else {
        pemasukanBulananTemp = List.filled(12, 0);
      }

      if (pengeluaranData is Map) {
        pengeluaranBulananTemp = List<double>.generate(12, (i) {
          return _safeToDouble(pengeluaranData['${i + 1}']);
        });
      } else if (pengeluaranData is List) {
        pengeluaranBulananTemp = pengeluaranData
            .map((v) => _safeToDouble(v))
            .toList();
      } else {
        pengeluaranBulananTemp = List.filled(12, 0);
      }

      // ✅ Safe data conversion with detailed logging
      try {
        final convertedTotalUsers = _safeToInt(data['total_users']);
        final convertedPemasukan = _safeToDouble(data['pemasukan']);
        final convertedPengeluaran = _safeToDouble(data['pengeluaran']);
        final convertedSaldo = _safeToDouble(data['saldo']) != 0
            ? _safeToDouble(data['saldo'])
            : (convertedPemasukan - convertedPengeluaran);
        final convertedPersenLunas = _safeToDouble(data['persen_lunas']);
        final convertedKepalaKeluarga = _safeToInt(data['kepala_keluarga']);

        print('🔄 Conversion successful:');
        print('  totalUsers: $convertedTotalUsers');
        print('  pemasukan: $convertedPemasukan');
        print('  pengeluaran: $convertedPengeluaran');
        print('  saldo: $convertedSaldo');

        setState(() {
          totalUsers = convertedTotalUsers;
          pemasukan = convertedPemasukan;
          pengeluaran = convertedPengeluaran;
          saldo = convertedSaldo;
          persenLunas = convertedPersenLunas;
          kepalaKeluarga = convertedKepalaKeluarga;
          recentPengumuman = (data['recent_pengumuman'] ?? []) as List<dynamic>;
          pemasukanBulanan = pemasukanBulananTemp;
          pengeluaranBulanan = pengeluaranBulananTemp;
          _loading = false;
        });
      } catch (conversionError) {
        print('❌ Error during data conversion: $conversionError');
        rethrow;
      }
    } catch (e) {
      setState(() => _loading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal memuat data: $e')));
    }
  }

  // ✅ Helper function untuk safe conversion String/int/double ke double
  double _safeToDouble(dynamic value) {
    if (value == null) return 0.0;

    try {
      if (value is double) return value;
      if (value is int) return value.toDouble();
      if (value is String) {
        // Remove any currency formatting if present
        String cleanValue = value.replaceAll(RegExp(r'[^0-9.-]'), '');
        return double.tryParse(cleanValue) ?? 0.0;
      }
      // Try to convert any other type to String first, then to double
      String strValue = value.toString();
      String cleanValue = strValue.replaceAll(RegExp(r'[^0-9.-]'), '');
      return double.tryParse(cleanValue) ?? 0.0;
    } catch (e) {
      print('❌ Error converting value "$value" to double: $e');
      return 0.0;
    }
  }

  // ✅ Helper function untuk safe conversion String/int ke int
  int _safeToInt(dynamic value) {
    if (value == null) return 0;

    try {
      if (value is int) return value;
      if (value is double) return value.round();
      if (value is String) {
        // Remove any non-numeric characters
        String cleanValue = value.replaceAll(RegExp(r'[^0-9-]'), '');
        return int.tryParse(cleanValue) ?? 0;
      }
      // Try to convert any other type to String first, then to int
      String strValue = value.toString();
      String cleanValue = strValue.replaceAll(RegExp(r'[^0-9-]'), '');
      return int.tryParse(cleanValue) ?? 0;
    } catch (e) {
      print('❌ Error converting value "$value" to int: $e');
      return 0;
    }
  }

  String _fmt(double v) {
    // simple formatting as currency
    final intVal = v.round();
    final s = intVal.toString();
    // add thousands separator
    final reg = RegExp(r'\B(?=(\d{3})+(?!\d))');
    return 'Rp. ' + s.replaceAllMapped(reg, (m) => '.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      drawer: _buildDrawer(context),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1976D2),
        elevation: 0,
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu, color: Colors.white),
            onPressed: () {
              Scaffold.of(context).openDrawer();
            },
          ),
        ),
        actions: [
          NotificationBadge(
            count: _unreadNotificationCount,
            child: IconButton(
              icon: const Icon(
                Icons.notifications_outlined,
                color: Colors.white,
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const NotificationPage(),
                  ),
                ).then((_) {
                  _loadNotificationCount();
                });
              },
            ),
          ),
          IconButton(
            icon: const Icon(Icons.person_outline, color: Colors.white),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ProfilePage()),
              ).then((_) {
                _loadNotificationCount();
              });
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Section
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              color: Colors.white,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Halo, Dude',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'InriaSerif',
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Selamat datang di dashboard admin',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey,
                      fontFamily: 'InriaSerif',
                    ),
                  ),
                  if (_loading) ...[
                    const SizedBox(height: 12),
                    const Center(child: CircularProgressIndicator()),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Summary Card
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.1),
                      spreadRadius: 1,
                      blurRadius: 5,
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Ringkasan Keuangan Bulanan',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'InriaSerif',
                      ),
                    ),
                    const SizedBox(height: 20),
                    _buildInfoRow(
                      Icons.calendar_today,
                      Colors.blue,
                      'Data Hingga: ${DateTime.now().toLocal().toString().split(' ')[0]}',
                    ),
                    const SizedBox(height: 12),
                    _buildInfoRow(
                      Icons.arrow_upward,
                      Colors.green,
                      'Pemasukan: ${_fmt(pemasukan)}',
                    ),
                    const SizedBox(height: 12),
                    _buildInfoRow(
                      Icons.arrow_downward,
                      Colors.red,
                      'Pengeluaran: ${_fmt(pengeluaran)}',
                    ),
                    const SizedBox(height: 12),
                    _buildInfoRow(
                      Icons.account_balance_wallet,
                      Colors.amber,
                      'Saldo Kas: ${_fmt(saldo)}',
                    ),
                    const SizedBox(height: 12),
                    _buildInfoRow(
                      Icons.people,
                      Colors.pink,
                      '$kepalaKeluarga Kepala Keluarga',
                    ),
                    const SizedBox(height: 12),
                    _buildInfoRow(
                      Icons.check,
                      Colors.green,
                      '${persenLunas.toStringAsFixed(1)}% Iuran sudah dibayar',
                    ),
                    const SizedBox(height: 12),
                    _buildInfoRow(
                      Icons.close,
                      Colors.red,
                      '${(100 - persenLunas).toStringAsFixed(1)}% Iuran belum dibayar',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Chart Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.1),
                      spreadRadius: 1,
                      blurRadius: 5,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    const Text(
                      'Tren Keuangan',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'InriaSerif',
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 250,
                      child: LineChart(
                        LineChartData(
                          gridData: FlGridData(show: true),
                          titlesData: FlTitlesData(
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 60,
                                getTitlesWidget: (value, meta) {
                                  return Text(
                                    '${(value / 1000000).toStringAsFixed(1)}jt',
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontFamily: 'InriaSerif',
                                    ),
                                  );
                                },
                              ),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget: (value, meta) {
                                  const months = [
                                    'Jan',
                                    'Feb',
                                    'Mar',
                                    'Apr',
                                    'Mei',
                                    'Jun',
                                    'Jul',
                                    'Agu',
                                    'Sep',
                                    'Okt',
                                    'Nov',
                                    'Des',
                                  ];
                                  if (value.toInt() >= 0 &&
                                      value.toInt() < months.length) {
                                    return Transform.rotate(
                                      angle: -0.5,
                                      child: Text(
                                        months[value.toInt()],
                                        style: const TextStyle(
                                          fontSize: 10,
                                          fontFamily: 'InriaSerif',
                                        ),
                                      ),
                                    );
                                  }
                                  return const Text('');
                                },
                              ),
                            ),
                            topTitles: AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            rightTitles: AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                          ),
                          borderData: FlBorderData(show: false),
                          lineBarsData: [
                            // Pemasukan Line (Blue)
                            LineChartBarData(
                              spots: List.generate(
                                12,
                                (i) =>
                                    FlSpot(i.toDouble(), pemasukanBulanan[i]),
                              ),
                              isCurved: true,
                              color: Colors.blue,
                              barWidth: 3,
                              dotData: FlDotData(show: true),
                            ),
                            // Pengeluaran Line (Red)
                            LineChartBarData(
                              spots: List.generate(
                                12,
                                (i) =>
                                    FlSpot(i.toDouble(), pengeluaranBulanan[i]),
                              ),
                              isCurved: true,
                              color: Colors.red,
                              barWidth: 3,
                              dotData: FlDotData(show: true),
                            ),
                          ],
                          minY: 0,
                          maxY: 8000000,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          children: [
                            Container(width: 16, height: 4, color: Colors.blue),
                            const SizedBox(width: 6),
                            Text(
                              'Pemasukan',
                              style: TextStyle(
                                fontFamily: 'InriaSerif',
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 24),
                        Row(
                          children: [
                            Container(width: 16, height: 4, color: Colors.red),
                            const SizedBox(width: 6),
                            Text(
                              'Pengeluaran',
                              style: TextStyle(
                                fontFamily: 'InriaSerif',
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, Color color, String text) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 14, fontFamily: 'InriaSerif'),
          ),
        ),
      ],
    );
  }

  Widget _buildMenuItem(
    BuildContext context, {
    required IconData icon,
    required String text,
    bool selected = false,
    VoidCallback? onTap,
  }) {
    return Container(
      color: selected ? Colors.blue.shade100 : Colors.white,
      child: ListTile(
        leading: Icon(icon, color: Colors.black87),
        title: Text(
          text,
          style: const TextStyle(fontSize: 14, fontFamily: 'InriaSerif'),
        ),
        onTap: onTap,
      ),
    );
  }

  Widget _buildDrawer(BuildContext context) {
    return Drawer(
      child: Container(
        color: Colors.white,
        child: SafeArea(
          child: Column(
            children: [
              Container(
                color: Colors.white,
                padding: const EdgeInsets.only(top: 40, bottom: 20),
                child: Column(
                  children: [
                    Image.asset('assets/images/logo.png', height: 100),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    _buildMenuItem(
                      context,
                      icon: Icons.dashboard_outlined,
                      text: 'Dashboard',
                      selected: true,
                      onTap: () {
                        Navigator.pop(context);
                      },
                    ),
                    _buildMenuItem(
                      context,
                      icon: Icons.check_circle_outline,
                      text: 'Cek Bayar',
                      selected: false,
                      onTap: () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const CekPembayaranWarga(),
                          ),
                        );
                      },
                    ),
                    _buildMenuItem(
                      context,
                      icon: Icons.edit,
                      text: 'Atur Iuran',
                      selected: false,
                      onTap: () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ManajemenIuranPage(),
                          ),
                        );
                      },
                    ),
                    _buildMenuItem(
                      context,
                      icon: Icons.receipt_long_outlined,
                      text: 'Laporan Keuangan',
                      selected: false,
                      onTap: () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                const KeuanganPengurusScreen(),
                          ),
                        );
                      },
                    ),
                    _buildMenuItem(
                      context,
                      icon: Icons.visibility_outlined,
                      text: 'Pantau Iuran',
                      selected: false,
                      onTap: () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const PemantauanIuran(),
                          ),
                        );
                      },
                    ),
                    _buildMenuItem(
                      context,
                      icon: Icons.campaign_outlined,
                      text: 'Atur Pengumuman',
                      selected: false,
                      onTap: () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const KelolaPengumumanPage(),
                          ),
                        );
                      },
                    ),
                    _buildMenuItem(
                      context,
                      icon: Icons.apartment,
                      text: 'Manajemen Warga',
                      selected: false,
                      onTap: () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const ManajemenRumahPage(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Widget untuk notification badge dengan desain yang menarik dan animasi
class NotificationBadge extends StatefulWidget {
  final int count;
  final Widget child;

  const NotificationBadge({Key? key, required this.count, required this.child})
    : super(key: key);

  @override
  State<NotificationBadge> createState() => _NotificationBadgeState();
}

class _NotificationBadgeState extends State<NotificationBadge>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  late AnimationController _scaleController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _pulseAnimation = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.elasticOut),
    );

    if (widget.count > 0) {
      _scaleController.forward();
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(NotificationBadge oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.count > 0 && oldWidget.count == 0) {
      _scaleController.forward();
      _pulseController.repeat(reverse: true);
    } else if (widget.count == 0 && oldWidget.count > 0) {
      _scaleController.reverse();
      _pulseController.stop();
    } else if (widget.count != oldWidget.count && widget.count > 0) {
      _scaleController.reverse().then((_) {
        if (mounted) {
          _scaleController.forward();
        }
      });
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _scaleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (widget.count > 0)
          Positioned(
            right: 6,
            top: 6,
            child: AnimatedBuilder(
              animation: Listenable.merge([_pulseAnimation, _scaleAnimation]),
              builder: (context, child) {
                return Transform.scale(
                  scale: _scaleAnimation.value,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFF3030), Color(0xFFFF6B6B)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.red.withOpacity(
                            0.4 * _pulseAnimation.value,
                          ),
                          blurRadius: 8 * _pulseAnimation.value,
                          offset: const Offset(0, 2),
                          spreadRadius: 1 * _pulseAnimation.value,
                        ),
                      ],
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 20,
                      minHeight: 20,
                    ),
                    child: Center(
                      child: Text(
                        widget.count > 99 ? '99+' : '${widget.count}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'InriaSerif',
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
