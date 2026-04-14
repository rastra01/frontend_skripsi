import 'dart:async'; // ✨ Import untuk Timer
import 'package:flutter/material.dart';
import 'package:citrapay/page/PembayaranWarga.dart';
import 'package:citrapay/page/laporan_keuangan.dart';
import 'package:citrapay/page/DetailIuran1.dart';
import 'package:citrapay/page/DetailIuran2.dart'; // ✅ Import DetailIuran2 untuk TagihanDibayarPage
import 'package:citrapay/page/notification_page.dart'; // ✨ Import NotificationPage
import 'package:citrapay/page/profile_page.dart'; // ✨ Import ProfilePage
import 'package:citrapay/services/tagihan_api_service.dart';
import 'package:citrapay/services/user_session.dart';
import 'package:citrapay/services/notification_service.dart'; // ✨ Import NotificationService
import 'package:citrapay/services/pengumuman_api_service.dart'; // ✨ Import PengumumanApiService

class TagihanBelumDibayarPage extends StatefulWidget {
  final int userId; // ID user yang login
  const TagihanBelumDibayarPage({super.key, required this.userId});

  @override
  State<TagihanBelumDibayarPage> createState() => _TagihanBelumDibayarPageState();
}

class _TagihanBelumDibayarPageState extends State<TagihanBelumDibayarPage>
    with WidgetsBindingObserver {
  final TagihanApiService _apiService = TagihanApiService();
  final NotificationService _notificationService = NotificationService(); // ✨ Notification service
  int _unreadNotificationCount = 0; // ✨ Count notifikasi yang belum dibaca
  Timer? _refreshTimer; // ✨ Timer untuk auto refresh

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this); // ✨ Listen to app lifecycle
    _loadNotificationCount(); // ✨ Load notification count immediately
    _startAutoRefresh(); // ✨ Start periodic refresh
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _refreshTimer?.cancel(); // ✨ Cancel timer
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      // ✨ Refresh saat app kembali ke foreground
      _loadNotificationCount();
    }
  }

  // ✨ Start auto refresh timer
  void _startAutoRefresh() {
    _refreshTimer = Timer.periodic(const Duration(seconds: 5), (timer) { // ✨ Shorter interval for demo
      print('⏰ [TagihanPage] Auto-refreshing notifications...');
      _loadNotificationCount();
    });
  }

  // ✨ Method untuk memuat jumlah notifikasi yang belum dibaca
  Future<void> _loadNotificationCount() async {
    if (!mounted) return; // ✨ Safety check
    
    try {
      final unreadCount = await _notificationService.getUnreadCount(widget.userId);
      if (mounted) {
        setState(() {
          _unreadNotificationCount = unreadCount;
        });
        print('🔔 [TagihanPage] Unread notifications: $unreadCount');
      }
    } catch (e) {
      print('❌ Error loading notification count: $e');
      // Set fallback count untuk demo (sampai backend ready)
      if (mounted) {
        final newCount = (widget.userId + DateTime.now().second) % 5; // ✨ Dynamic demo yang berubah setiap detik
        setState(() {
          _unreadNotificationCount = newCount;
        });
        print('🔔 [TagihanPage] Using dynamic demo count: $newCount (changes every refresh)');
      }
    }
  }

  // ✨ Force refresh notification count
  void _forceRefreshNotifications() {
    print('🔄 [TagihanPage] Force refreshing notifications...');
    _loadNotificationCount();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF1976D2),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        actions: [
          // ✨ Notification button with beautiful badge
          NotificationBadge(
            count: _unreadNotificationCount,
            child: IconButton(
              icon: const Icon(Icons.notifications_none, color: Colors.white),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const NotificationPage(),
                  ),
                ).then((_) {
                  // Refresh notification count when returning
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
                MaterialPageRoute(
                  builder: (context) => const ProfilePage(),
                ),
              ).then((_) {
                // Refresh notification count when returning from profile
                _loadNotificationCount();
              });
            },
          ),
        ],
      ),
      // ✨ Debug: Add floating button untuk manual refresh
      floatingActionButton: FloatingActionButton.small(
        onPressed: _forceRefreshNotifications,
        backgroundColor: Colors.blue,
        child: const Icon(Icons.refresh, color: Colors.white),
        tooltip: 'Refresh Notifications',
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tagihan Menunggu Konfirmasi',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                fontFamily: 'InriaSerif',
                color: Color.fromARGB(255, 0, 0, 0),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: FutureBuilder<List<Map<String, dynamic>>>(
                // ✅ FIXED: Call new endpoint for menunggu konfirmasi specifically
                future: _apiService.fetchTagihanMenunggu(widget.userId),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  } else if (snapshot.hasError) {
                    return Center(
                      child: Text('Gagal memuat tagihan: ${snapshot.error}'),
                    );
                  } else {
                    final tagihanList = snapshot.data ?? [];
                    
                    if (tagihanList.isEmpty) {
                      return const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.check_circle_outline,
                              size: 64,
                              color: Colors.green,
                            ),
                            SizedBox(height: 16),
                            Text(
                              'Tidak ada tagihan menunggu konfirmasi',
                              style: TextStyle(
                                fontSize: 16,
                                fontFamily: 'InriaSerif',
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Semua pembayaran sudah dikonfirmasi atau\nbelum ada pembayaran yang disubmit.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                                fontFamily: 'InriaSerif',
                              ),
                            ),
                          ],
                        ),
                      );
                    }
                    return ListView.builder(
                      itemCount: tagihanList.length,
                      itemBuilder: (context, index) {
                        final item = tagihanList[index];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.orange.shade200),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildRow("No", "${index + 1}"),
                              _buildRow("Nama Tagihan", item['nama_iuran'] ?? item['nama'] ?? ""),
                              _buildRow("Jenis Iuran", item['jenis_iuran'] ?? item['jenis'] ?? ""),
                              _buildRow("Total Tagihan", "Rp ${item['jumlah'] ?? item['nominal'] ?? item['total'] ?? '0'}"),
                              _buildRow("Waktu Pembayaran", item['tanggal_jatuh_tempo'] ?? item['periode'] ?? item['waktu'] ?? item['created_at'] ?? ""),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    "Status Pembayaran",
                                    style: TextStyle(fontFamily: 'InriaSerif'),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.orange.shade400,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: const Text(
                                      'Menunggu Konfirmasi',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontFamily: 'InriaSerif',
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Widget untuk menampilkan baris data
  Widget _buildRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontFamily: 'InriaSerif')),
          Flexible(
            child: Text(
              value, 
              style: const TextStyle(fontFamily: 'InriaSerif'),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}

// ✅ FIXED VERSION: DashboardPage with proper tagihan counting
class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage>
    with WidgetsBindingObserver {
  final TagihanApiService _apiService = TagihanApiService();
  final UserSession _userSession = UserSession();
  final NotificationService _notificationService = NotificationService(); // ✨ Notification service
  final PengumumanApiService _pengumumanApiService = PengumumanApiService(); // ✨ Pengumuman service
  int _pendingCount = 0;
  int _paidCount = 0;
  bool _isLoading = true;
  List<Map<String, dynamic>> _rekapitulasiData = [];
  int? _currentUserId;
  int _unreadNotificationCount = 0; // ✨ Count notifikasi yang belum dibaca
  Timer? _refreshTimer; // ✨ Timer untuk auto refresh
  List<Map<String, dynamic>> _pengumumanList = []; // ✨ List pengumuman dari database
  bool _isPengumumanLoading = true; // ✨ Loading state untuk pengumuman

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this); // ✨ Listen to app lifecycle
    _loadTagihanCounts();
    _loadNotificationCount(); // ✨ Load notification count immediately
    _loadPengumumanDashboard(); // ✨ Load pengumuman dari database
    _startAutoRefresh(); // ✨ Start periodic refresh
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _refreshTimer?.cancel(); // ✨ Cancel timer
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      // ✨ Refresh saat app kembali ke foreground
      _loadNotificationCount();
    }
  }

  // ✨ Start auto refresh timer
  void _startAutoRefresh() {
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (timer) { // ✅ Refresh every 30 seconds
      if (mounted) { // ✨ Check if widget is still mounted
        print('⏰ [Dashboard] Auto-refreshing data...');
        _loadNotificationCount();
        _loadTagihanCounts(); // ✅ FIXED: Also refresh tagihan counts
        _loadPengumumanDashboard(); // ✅ FIXED: Also refresh pengumuman
      }
    });
  }

  // ✅ FIXED METHOD: Properly count tagihan including menunggu konfirmasi as unpaid
  Future<void> _loadTagihanCounts() async {
    try {
      // ✅ Get user ID from session instead of hardcode
      _currentUserId = await _userSession.getUserIdInt();
      
      if (_currentUserId == null) {
        // If no user session, redirect to login
        Navigator.pushReplacementNamed(context, '/');
        return;
      }
      
      print('🔍 Loading tagihan counts for user ID: $_currentUserId');
      
      // ✅ ENHANCED: Fetch 3 separate datasets
      final belumBayarTagihan = await _apiService.fetchTagihanBelumLunas(_currentUserId!); // Status: "Belum Bayar"
      final menungguTagihan = await _apiService.fetchTagihanMenunggu(_currentUserId!);     // Status: "Menunggu Konfirmasi"
      final paidTagihan = await _apiService.fetchTagihanSudahBayar(_currentUserId!);       // Status: "Lunas"
      
      print('📊 Data breakdown for user $_currentUserId:');
      print('   - Belum Bayar: ${belumBayarTagihan.length} items');
      print('   - Menunggu Konfirmasi: ${menungguTagihan.length} items');
      print('   - Sudah Bayar (Lunas): ${paidTagihan.length} items');
      
      // ✅ CRITICAL FIX: Combine "Belum Bayar" + "Menunggu Konfirmasi" as "pending"
      // This ensures rekapitulasi counts menunggu konfirmasi as "belum bayar"
      final effectivePendingTagihan = [...belumBayarTagihan, ...menungguTagihan];
      
      print('📈 Effective counts:');
      print('   - Total Pending (Belum Bayar + Menunggu): ${effectivePendingTagihan.length}');
      print('   - Total Paid (Lunas): ${paidTagihan.length}');
      
      // ✅ Create rekapitulasi from combined data
      final rekapitulasi = _createRekapitulasiFromTagihan(effectivePendingTagihan, paidTagihan);
      
      // Group rekapitulasi data berdasarkan jenis iuran (tetap vs variabel)
      final groupedRekapitulasi = _groupRekapitulasiData(rekapitulasi);
      
      setState(() {
        _pendingCount = effectivePendingTagihan.length; // ✅ Count menunggu konfirmasi as pending
        _paidCount = paidTagihan.length;
        _rekapitulasiData = groupedRekapitulasi;
        _isLoading = false;
      });
      
      print('✅ Dashboard updated: $_pendingCount pending, $_paidCount paid');
      
    } catch (e) {
      print('Error loading tagihan counts: $e');
      setState(() {
        _isLoading = false;
        // Set data fallback jika terjadi error
        _rekapitulasiData = [];
      });
    }
  }

  // ✨ Method untuk memuat jumlah notifikasi yang belum dibaca
  Future<void> _loadNotificationCount() async {
    if (!mounted) return; // ✨ Safety check
    
    try {
      if (_currentUserId != null) {
        final unreadCount = await _notificationService.getUnreadCount(_currentUserId!);
        if (mounted) {
          setState(() {
            _unreadNotificationCount = unreadCount;
          });
          print('🔔 [Dashboard] Unread notifications: $unreadCount');
        }
      }
    } catch (e) {
      print('❌ Error loading notification count: $e');
      // Set fallback count untuk demo (sampai backend ready)
      if (mounted) {
        final newCount = ((_currentUserId ?? 0) + DateTime.now().second) % 6; // ✨ Dynamic demo yang berubah setiap detik
        setState(() {
          _unreadNotificationCount = newCount;
        });
        print('🔔 [Dashboard] Using dynamic demo count: $newCount (changes every refresh)');
      }
    }
  }

  // ✨ Force refresh notification count
  void _forceRefreshNotifications() {
    print('🔄 [Dashboard] Force refreshing notifications...');
    _loadNotificationCount();
  }

  // ✨ Method untuk memuat pengumuman dari database
  Future<void> _loadPengumumanDashboard() async {
    if (!mounted) return;
    
    try {
      setState(() => _isPengumumanLoading = true);
      
      final pengumumanData = await _pengumumanApiService.ambilSemuaPengumuman();
      
      if (mounted) {
        setState(() {
          // Filter hanya pengumuman yang aktif dan ambil pengumuman terbaru
          _pengumumanList = pengumumanData
              .where((item) => item['status'] == 'aktif' || item['status'] == 1 || item['status'] == true)
              .toList();
          
          // Sort by tanggal terbaru (descending)
          _pengumumanList.sort((a, b) {
            final dateA = DateTime.tryParse(a['tanggal'] ?? a['created_at'] ?? '') ?? DateTime.now();
            final dateB = DateTime.tryParse(b['tanggal'] ?? b['created_at'] ?? '') ?? DateTime.now();
            return dateB.compareTo(dateA);
          });
          
          _isPengumumanLoading = false;
        });
        print('📢 [Pengumuman] Loaded ${_pengumumanList.length} active announcements');
      }
    } catch (e) {
      print('❌ Error loading pengumuman: $e');
      if (mounted) {
        setState(() => _isPengumumanLoading = false);
      }
    }
  }

  // Method untuk membuat rekapitulasi dari data tagihan yang sudah ada
  List<Map<String, dynamic>> _createRekapitulasiFromTagihan(
    List<Map<String, dynamic>> pendingTagihan, 
    List<Map<String, dynamic>> paidTagihan
  ) {
    // Gabungkan semua tagihan (pending + paid) untuk menghitung total per jenis iuran
    final allTagihan = [...pendingTagihan, ...paidTagihan];
    
    print('🔍 Creating rekapitulasi from ${allTagihan.length} tagihan:');
    
    for (var tagihan in allTagihan) {
      print('   - jenis_iuran: "${tagihan['jenis_iuran']}" | nama_iuran: "${tagihan['nama_iuran']}" | status: "${tagihan['status'] ?? 'N/A'}"');
    }
    
    // Group by jenis_iuran
    Map<String, Map<String, int>> rekapByJenis = {};
    
    for (var tagihan in allTagihan) {
      final jenisIuran = tagihan['jenis_iuran']?.toString() ?? 'Unknown';
      
      // ✅ ENHANCED: Check if tagihan is in paid list (by tagihan_id)
      final isPaid = paidTagihan.any((paid) => 
        paid['tagihan_id']?.toString() == tagihan['tagihan_id']?.toString()
      );
      
      print('   - Processing: ${tagihan['nama_iuran']} | jenis: $jenisIuran | isPaid: $isPaid');
      
      // Initialize jenis iuran jika belum ada
      if (!rekapByJenis.containsKey(jenisIuran)) {
        rekapByJenis[jenisIuran] = {
          'sudah_bayar': 0,
          'belum_bayar': 0,
          'total_tagihan': 0,
        };
      }
      
      // Hitung berdasarkan status
      if (isPaid) {
        rekapByJenis[jenisIuran]!['sudah_bayar'] = rekapByJenis[jenisIuran]!['sudah_bayar']! + 1;
      } else {
        rekapByJenis[jenisIuran]!['belum_bayar'] = rekapByJenis[jenisIuran]!['belum_bayar']! + 1;
      }
      rekapByJenis[jenisIuran]!['total_tagihan'] = rekapByJenis[jenisIuran]!['total_tagihan']! + 1;
    }
    
    // Convert ke format yang dibutuhkan
    final result = rekapByJenis.entries.map((entry) => {
      'jenis_iuran': entry.key,
      'nama_iuran': entry.key,
      'sudah_bayar': entry.value['sudah_bayar']!,
      'belum_bayar': entry.value['belum_bayar']!,
      'total_tagihan': entry.value['total_tagihan']!,
    }).toList();
    
    print('📊 Created rekapitulasi for user $_currentUserId:');
    for (var item in result) {
      print('   - ${item['jenis_iuran']}: sudah_bayar=${item['sudah_bayar']}, belum_bayar=${item['belum_bayar']}, total=${item['total_tagihan']}');
    }
    
    return result;
  }

  // Method untuk menggrouping rekapitulasi data berdasarkan jenis iuran
  List<Map<String, dynamic>> _groupRekapitulasiData(List<Map<String, dynamic>> rekapitulasi) {
    if (rekapitulasi.isEmpty) return [];

    print('🔍 Original rekapitulasi data before grouping:');
    for (var item in rekapitulasi) {
      print('   - jenis_iuran: "${item['jenis_iuran']}"');
    }

    Map<String, Map<String, dynamic>> grouped = {};

    for (var item in rekapitulasi) {
      final jenisIuran = item['jenis_iuran']?.toString().toLowerCase() ?? '';
      String groupKey;
      
      print('🔍 Processing jenis_iuran: "$jenisIuran"');
      
      // Tentukan group berdasarkan jenis iuran
      if (jenisIuran.contains('variabel')) {
        groupKey = 'Iuran Variabel';
        print('   ✅ Grouped as: Iuran Variabel');
      } else {
        groupKey = 'Iuran Tetap';
        print('   ✅ Grouped as: Iuran Tetap');
      }

      // Jika group belum ada, buat baru
      if (!grouped.containsKey(groupKey)) {
        grouped[groupKey] = {
          'jenis_iuran': groupKey,
          'nama_iuran': groupKey,
          'sudah_bayar': 0,
          'belum_bayar': 0,
          'total_tagihan': 0,
        };
      }

      // Tambahkan data ke group yang sesuai
      grouped[groupKey]!['sudah_bayar'] += (item['sudah_bayar'] ?? 0) as int;
      grouped[groupKey]!['belum_bayar'] += (item['belum_bayar'] ?? 0) as int;
      grouped[groupKey]!['total_tagihan'] += (item['total_tagihan'] ?? 0) as int;
    }

    final result = grouped.values.toList();
    
    print('🔄 Grouped ${rekapitulasi.length} rekapitulasi items into ${result.length} groups');
    for (var group in result) {
      print('   - ${group['jenis_iuran']}: sudah_bayar=${group['sudah_bayar']}, belum_bayar=${group['belum_bayar']}');
    }

    return result;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
          // ✨ Notification button with beautiful badge
          NotificationBadge(
            count: _unreadNotificationCount,
            child: IconButton(
              icon: const Icon(Icons.notifications_none, color: Colors.white),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const NotificationPage(),
                  ),
                ).then((_) {
                  // Refresh notification count when returning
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
                MaterialPageRoute(
                  builder: (context) => const ProfilePage(),
                ),
              ).then((_) {
                // Refresh notification count when returning from profile
                _loadNotificationCount();
              });
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await _loadTagihanCounts();
          _forceRefreshNotifications(); // ✨ Force refresh notification count
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Halo, Dude',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                fontFamily: 'InriaSerif',
              ),
            ),
            const Text(
              'Selamat datang di dashboard warga',
              style: TextStyle(fontFamily: 'InriaSerif'),
            ),
            const SizedBox(height: 16),
            // Pengumuman dari database
            _isPengumumanLoading
                ? Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF7F7F7),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Center(
                      child: CircularProgressIndicator(),
                    ),
                  )
                : _pengumumanList.isEmpty
                    ? Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF7F7F7),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Icon(Icons.campaign, color: Color(0xFF1976D2), size: 26),
                                SizedBox(width: 8),
                                Text(
                                  'Pengumuman',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    fontFamily: 'InriaSerif',
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 12),
                            Text(
                              'Tidak ada pengumuman saat ini',
                              style: TextStyle(
                                fontSize: 16,
                                fontFamily: 'InriaSerif',
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      )
                    : Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF7F7F7),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: const [
                                Icon(Icons.campaign, color: Color(0xFF1976D2), size: 26),
                                SizedBox(width: 8),
                                Text(
                                  'Pengumuman',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    fontFamily: 'InriaSerif',
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '"${_pengumumanList[0]['judul'] ?? 'Pengumuman'}"',
                              style: const TextStyle(
                                fontSize: 16,
                                fontFamily: 'InriaSerif',
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _pengumumanList[0]['isi'] ?? 'Tidak ada isi pengumuman',
                              style: const TextStyle(
                                fontSize: 16,
                                fontFamily: 'InriaSerif',
                              ),
                            ),
                            if (_pengumumanList[0]['tanggal'] != null) ...[
                              const SizedBox(height: 8),
                              Text(
                                'Tanggal: ${_pengumumanList[0]['tanggal']}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontFamily: 'InriaSerif',
                                  color: Colors.grey,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
            const SizedBox(height: 16),
            // ✅ ENHANCED: Tagihan Belum Dibayar (includes menunggu konfirmasi)
            Container(
              padding: const EdgeInsets.all(16),
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.red.shade400,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Tagihan Belum Dibayar',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'InriaSerif',
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        _isLoading ? 'Loading...' : '$_pendingCount Tagihan',
                        style: const TextStyle(color: Colors.white, fontSize: 14),
                      ),
                      if (_isLoading) ...[
                        const SizedBox(width: 8),
                        const SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Termasuk yang menunggu konfirmasi',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                      fontFamily: 'InriaSerif',
                    ),
                  ),
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerRight,
                    child: GestureDetector(
                      onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                            builder: (context) => DetailTagihanBelumLunasPage(userId: _currentUserId ?? 1), // ✅ Use new DetailIuran1 page
                            ),
                          );
                      },
                      child: Text(
                        'Lihat selengkapnya',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.9),
                          fontSize: 13,
                          decoration: TextDecoration.underline,
                          decorationColor: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Tagihan Sudah Dibayar
            Container(
              padding: const EdgeInsets.all(16),
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.blue.shade300,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Tagihan Sudah Dibayar',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'InriaSerif',
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        _isLoading ? 'Loading...' : '$_paidCount Tagihan',
                        style: const TextStyle(color: Colors.white, fontSize: 14),
                      ),
                      if (_isLoading) ...[
                        const SizedBox(width: 8),
                        const SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Status lunas (dikonfirmasi admin)',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                      fontFamily: 'InriaSerif',
                    ),
                  ),
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerRight,
                    child: GestureDetector(
                      onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                            builder: (context) => TagihanDibayarPage(userId: _currentUserId ?? 1), // ✅ Use session user ID
                            ),
                          );
                      },
                      child: Text(
                        'Lihat selengkapnya',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.9),
                          fontSize: 13,
                          decoration: TextDecoration.underline,
                          decorationColor: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // Judul Chart
            Row(
              children: [
                const Text(
                  'Rekapitulasi Tagihan iuran',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontFamily: 'InriaSerif',
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.info_outline,
                  size: 16,
                  color: Colors.grey[600],
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Menunggu konfirmasi dihitung sebagai belum bayar',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
                fontFamily: 'InriaSerif',
              ),
            ),
            const SizedBox(height: 12),
            // Horizontal Bar Chart
            Container(
              height: 200,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.1),
                    spreadRadius: 1,
                    blurRadius: 3,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: _isLoading
                  ? const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 8),
                          Text(
                            'Memuat rekapitulasi...',
                            style: TextStyle(
                              fontFamily: 'InriaSerif',
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    )
                  : _rekapitulasiData.isEmpty
                      ? const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.assessment_outlined,
                                size: 48,
                                color: Colors.grey,
                              ),
                              SizedBox(height: 8),
                              Text(
                                'Tidak ada data rekapitulasi',
                                style: TextStyle(
                                  fontFamily: 'InriaSerif',
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        )
                      : Column(
                          children: [
                            // Data rekapitulasi
                            ..._rekapitulasiData.asMap().entries.map((entry) {
                              final index = entry.key;
                              final data = entry.value;
                              return Column(
                                children: [
                                  if (index > 0) const SizedBox(height: 20),
                                  _buildHorizontalBar(
                                    data['jenis_iuran']?.toString() ?? 'Unknown',
                                    data['sudah_bayar'] ?? 0,
                                    data['belum_bayar'] ?? 0,
                                  ),
                                ],
                              );
                            }).toList(),
                            // Legenda
                            const SizedBox(height: 20),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 16,
                                  height: 16,
                                  decoration: BoxDecoration(
                                    color: Colors.blue.shade400,
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Text(
                                  'Sudah Bayar',
                                  style: TextStyle(
                                    fontFamily: 'InriaSerif',
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(width: 24),
                                Container(
                                  width: 16,
                                  height: 16,
                                  decoration: BoxDecoration(
                                    color: Colors.red.shade400,
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Text(
                                  'Belum Bayar*',
                                  style: TextStyle(
                                    fontFamily: 'InriaSerif',
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '*Termasuk yang menunggu konfirmasi',
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.grey[500],
                                fontFamily: 'InriaSerif',
                              ),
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

  Widget _buildHorizontalBar(String label, int sudahBayar, int belumBayar) {
    const double maxWidth = 200.0;
    
    // Hitung maxValue berdasarkan data rekapitulasi yang ada
    int maxValue = 20; // Default minimum
    if (_rekapitulasiData.isNotEmpty) {
      final maxTotal = _rekapitulasiData
          .map((e) => (e['sudah_bayar'] ?? 0) + (e['belum_bayar'] ?? 0))
          .reduce((a, b) => a > b ? a : b);
      maxValue = maxTotal > 20 ? maxTotal : 20;
    }
    return Row(
      children: [
        SizedBox(
          width: 80,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontFamily: 'InriaSerif',
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Stack(
            children: [
              Container(
                height: 24,
                width: maxWidth,
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              if (sudahBayar > 0)
                Container(
                  height: 24,
                  width: (sudahBayar / maxValue) * maxWidth,
                  decoration: BoxDecoration(
                    color: Colors.blue.shade400,
                    borderRadius: belumBayar == 0
                        ? BorderRadius.circular(4)
                        : const BorderRadius.only(
                            topLeft: Radius.circular(4),
                            bottomLeft: Radius.circular(4),
                          ),
                  ),
                  child: Center(
                    child: Text(
                      sudahBayar.toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              if (belumBayar > 0)
                Positioned(
                  left: (sudahBayar / maxValue) * maxWidth,
                  child: Container(
                    height: 24,
                    width: (belumBayar / maxValue) * maxWidth,
                    decoration: BoxDecoration(
                      color: Colors.red.shade400,
                      borderRadius: sudahBayar == 0
                          ? BorderRadius.circular(4)
                          : const BorderRadius.only(
                              topRight: Radius.circular(4),
                              bottomRight: Radius.circular(4),
                            ),
                    ),
                    child: Center(
                      child: Text(
                        belumBayar.toString(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Drawer _buildDrawer(BuildContext context) {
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
                    Image.asset(
                      'assets/images/logo.png',
                      height: 100,
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    _buildMenuItem(context,
                      icon: Icons.dashboard_outlined,
                      text: 'Dashboard',
                      selected: true,
                      onTap: () {
                        Navigator.pop(context);
                      },
                    ),
                    _buildMenuItem(context,
                      icon: Icons.payment,
                      text: 'Pembayaran',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => PembayaranIuranPage(),
                          ),
                        );
                      },
                    ),
                    _buildMenuItem(context,
                      icon: Icons.receipt_long_outlined,
                      text: 'Laporan Keuangan',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const PelaporanKeuanganScreen(),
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

  Widget _buildMenuItem(BuildContext context,
      {required IconData icon,
      required String text,
      bool selected = false,
      VoidCallback? onTap}) {
    return Container(
      color: selected ? Colors.blue.shade100 : Colors.white,
      child: ListTile(
        leading: Icon(
          icon,
          color: Colors.black87,
        ),
        title: Text(
          text,
          style: const TextStyle(
            fontSize: 14,
            fontFamily: 'InriaSerif',
          ),
        ),
        onTap: onTap,
      ),
    );
  }
}

// ✨ Widget untuk notification badge dengan desain yang menarik dan animasi
class NotificationBadge extends StatefulWidget {
  final int count;
  final Widget child;
  
  const NotificationBadge({
    Key? key,
    required this.count,
    required this.child,
  }) : super(key: key);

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
    
    // Pulse animation untuk efek berkedip
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _pulseAnimation = Tween<double>(
      begin: 0.3,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));
    
    // Scale animation untuk efek muncul
    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _scaleController,
      curve: Curves.elasticOut,
    ));
    
    if (widget.count > 0) {
      _scaleController.forward();
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(NotificationBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    
    if (widget.count > 0 && oldWidget.count == 0) {
      // Badge muncul
      _scaleController.forward();
      _pulseController.repeat(reverse: true);
    } else if (widget.count == 0 && oldWidget.count > 0) {
      // Badge hilang
      _scaleController.reverse();
      _pulseController.stop();
    } else if (widget.count != oldWidget.count && widget.count > 0) {
      // Badge berubah angka - bounce effect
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
                          color: Colors.red.withOpacity(0.4 * _pulseAnimation.value),
                          blurRadius: 8 * _pulseAnimation.value,
                          offset: const Offset(0, 2),
                          spreadRadius: 1 * _pulseAnimation.value,
                        ),
                      ],
                      border: Border.all(
                        color: Colors.white,
                        width: 1.5,
                      ),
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