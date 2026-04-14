import 'dart:io';
import 'dart:async';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:citrapay/services/satpam_api_service.dart';
import 'package:citrapay/services/notification_service.dart';
import 'package:citrapay/services/user_session.dart';
import 'notification_page.dart';
import 'riwayat_satpam.dart';
import 'login_page.dart';
import 'profile_page.dart';

class InputPembayaranWargaPage extends StatefulWidget {
  const InputPembayaranWargaPage({super.key});

  @override
  State<InputPembayaranWargaPage> createState() =>
      _InputPembayaranWargaPageState();
}

class _InputPembayaranWargaPageState extends State<InputPembayaranWargaPage>
    with WidgetsBindingObserver {
  final SatpamApiService _apiService = SatpamApiService();
  final NotificationService _notificationService = NotificationService();
  final UserSession _userSession = UserSession();
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _namaIuranController = TextEditingController();
  final TextEditingController _bulanController = TextEditingController();
  final TextEditingController _totalTagihanController = TextEditingController();

  File? _buktiTransfer;
  final ImagePicker _picker = ImagePicker();

  List<Map<String, dynamic>> wargaList = [];
  List<Map<String, dynamic>> tagihanList = [];
  Map<String, dynamic>? selectedWarga;
  Map<String, dynamic>? selectedTagihan;
  bool isLoadingWarga = false;
  bool isLoadingTagihan = false;
  bool isSending = false;
  int _unreadNotificationCount = 0;
  int? _currentUserId;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeSession();
    _startAutoRefresh();
  }

  Future<void> _initializeSession() async {
    _currentUserId = await _userSession.getUserIdInt();
    print('🔐 [SATPAM SESSION] User ID: $_currentUserId');
    _loadNotificationCount();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _refreshTimer?.cancel();
    _searchController.dispose();
    _namaIuranController.dispose();
    _bulanController.dispose();
    _totalTagihanController.dispose();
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
      print('⚠️ [SATPAM] Cannot load notifications: User ID not available yet');
      return;
    }

    try {
      print('🔄 [SATPAM] Loading notifications for user $_currentUserId...');
      final unreadCount = await _notificationService.getUnreadCount(_currentUserId!);
      if (mounted) {
        setState(() {
          _unreadNotificationCount = unreadCount;
        });
        print('✅ [SATPAM] Badge updated: $unreadCount unread');
      }
    } catch (e) {
      print('❌ [SATPAM] Error loading notification count: $e');
      if (mounted) {
        setState(() {
          _unreadNotificationCount = 0;
        });
      }
    }
  }

  // Method untuk cari warga
  Future<void> _cariWarga(String keyword) async {
    if (keyword.isEmpty) {
      setState(() {
        wargaList = [];
        selectedWarga = null;
        tagihanList = [];
        selectedTagihan = null;
      });
      return;
    }

    setState(() {
      isLoadingWarga = true;
      selectedWarga = null; // Reset selected warga on new search
      tagihanList = [];
      selectedTagihan = null;
    });

    try {
      final hasil = await _apiService.cariWarga(keyword);

      // Remove duplicates based on user ID
      final Map<int, Map<String, dynamic>> uniqueWarga = {};
      for (var warga in hasil) {
        final id = warga['id'] as int;
        if (!uniqueWarga.containsKey(id)) {
          uniqueWarga[id] = warga;
        }
      }
      final uniqueList = uniqueWarga.values.toList();

      setState(() {
        wargaList = uniqueList;
        isLoadingWarga = false;

        // Auto-select jika hanya 1 hasil
        if (uniqueList.length == 1) {
          selectedWarga = uniqueList[0];
          _loadTagihanWarga(uniqueList[0]['id']);
        }
      });
    } catch (e) {
      setState(() {
        isLoadingWarga = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  // Method untuk load tagihan warga
  Future<void> _loadTagihanWarga(int idWarga) async {
    setState(() {
      isLoadingTagihan = true;
    });

    try {
      final tagihan = await _apiService.ambilTagihanWarga(idWarga);
      setState(() {
        tagihanList = tagihan;
        isLoadingTagihan = false;
      });
    } catch (e) {
      setState(() {
        isLoadingTagihan = false;
      });
    }
  }

  // Method untuk kirim pembayaran
  Future<void> _kirimPembayaran() async {
    // Validasi
    if (selectedWarga == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih warga terlebih dahulu'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (selectedTagihan == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih tagihan terlebih dahulu'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (_buktiTransfer == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Upload bukti transfer terlebih dahulu'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() {
      isSending = true;
    });

    try {
      final jumlahBayar =
          double.tryParse(_totalTagihanController.text) ??
          (selectedTagihan!['total_tagihan'] ?? 0).toDouble();

      await _apiService.kirimPembayaran(
        idWarga: selectedWarga!['id'],
        idTagihan: selectedTagihan!['id'],
        metodePembayaran: 'Transfer',
        jumlahBayar: jumlahBayar,
        buktiTransfer: _buktiTransfer,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              '✅ Pembayaran berhasil dikirim, menunggu verifikasi admin',
            ),
            backgroundColor: Colors.green,
          ),
        );

        // Reset form
        setState(() {
          _searchController.clear();
          _namaIuranController.clear();
          _bulanController.clear();
          _totalTagihanController.clear();
          selectedWarga = null;
          selectedTagihan = null;
          _buktiTransfer = null;
          wargaList = [];
          tagihanList = [];
          isSending = false;
        });
      }
    } catch (e) {
      setState(() {
        isSending = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Gagal mengirim pembayaran: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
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
                      icon: Icons.history,
                      text: 'Riwayat Pembayaran',
                      selected: false,
                      onTap: () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (context) => RiwayatPembayaranSatpamPage(),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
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
              icon: const Icon(Icons.notifications_none, color: Colors.white),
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
          const SizedBox(width: 12),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Input Pembayaran Warga',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                fontFamily: 'InriaSerif',
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 18,
                    color: Colors.blue.shade700,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Khusus untuk warga yang tidak memiliki aplikasi',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.blue.shade900,
                        fontFamily: 'InriaSerif',
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            // Kolom pencarian
            TextField(
              controller: _searchController,
              style: const TextStyle(fontFamily: 'InriaSerif'),
              decoration: InputDecoration(
                prefixIcon: isLoadingWarga
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : const Icon(Icons.search),
                hintText: "Cari kode rumah (contoh: A01)",
                hintStyle: const TextStyle(fontFamily: 'InriaSerif'),
                filled: true,
                fillColor: Colors.grey[100],
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (value) {
                _cariWarga(value);
              },
            ),
            const SizedBox(height: 16),

            // Info hasil pencarian
            if (wargaList.isNotEmpty && selectedWarga == null) ...[
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange[200]!),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: Colors.orange[700],
                      size: 20,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Ditemukan ${wargaList.length} warga. Ketik nama lebih spesifik.',
                        style: TextStyle(
                          fontFamily: 'InriaSerif',
                          fontSize: 13,
                          color: Colors.orange[900],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // === Jika belum ada warga yang dipilih ===
            if (selectedWarga == null) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF90CAF9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Tata cara pembayaran",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        fontSize: 16,
                        fontFamily: 'InriaSerif',
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      "1. Masukan kode rumah (contoh: A01, B05)\n"
                      "2. Pilih iuran yang ingin dibayar\n"
                      "3. Kirim bukti pembayaran",
                      style: TextStyle(
                        color: Colors.white,
                        height: 1.5,
                        fontSize: 14,
                        fontFamily: 'InriaSerif',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),

              // === Gambar No Data ===
              Center(
                child: Column(
                  children: [
                    Image.asset(
                      'assets/images/gambar_laporan.png',
                      height: 400,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ] else ...[
              // === Jika warga ditemukan ===
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFE3F2FD),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.person_outline, color: Colors.black54),
                        const SizedBox(width: 8),
                        Text(
                          "Nama  : ${selectedWarga!['nama']}",
                          style: const TextStyle(
                            color: Colors.black87,
                            fontSize: 14.5,
                            fontFamily: 'InriaSerif',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.home_outlined, color: Colors.black54),
                        const SizedBox(width: 8),
                        Text(
                          "Rumah : ${selectedWarga!['alamat']}",
                          style: const TextStyle(
                            color: Colors.black87,
                            fontSize: 14.5,
                            fontFamily: 'InriaSerif',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // === Form pembayaran ===
              buildFormPembayaran(),
            ],
          ],
        ),
      ),
    );
  }

  Widget buildFormPembayaran() {
    const textStyle = TextStyle(
      fontSize: 14,
      color: Colors.black87,
      fontFamily: 'InriaSerif',
    );

    InputDecoration inputStyle(String label, {bool enabled = true}) {
      return InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(
          color: Colors.black54,
          fontSize: 14,
          fontFamily: 'InriaSerif',
        ),
        filled: true,
        fillColor: enabled ? Colors.grey[100] : Colors.grey[200],
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Dropdown pilih tagihan
        if (isLoadingTagihan)
          const Center(child: CircularProgressIndicator())
        else if (tagihanList.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.orange.shade50,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              'Tidak ada tagihan untuk warga ini',
              style: TextStyle(fontFamily: 'InriaSerif', color: Colors.orange),
            ),
          )
        else
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pilih Tagihan:',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'InriaSerif',
                ),
              ),
              SizedBox(height: 8),
              Container(
                height: 130,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: tagihanList.length,
                  itemBuilder: (context, index) {
                    final tagihan = tagihanList[index];
                    final isSelected =
                        selectedTagihan != null &&
                        tagihan['id'] == selectedTagihan!['id'];

                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          selectedTagihan = tagihan;
                          _namaIuranController.text =
                              tagihan['jenis_iuran']?.toString() ?? '';
                          _bulanController.text =
                              tagihan['bulan']?.toString() ?? '';
                          _totalTagihanController.text =
                              tagihan['total_tagihan']?.toString() ?? '0';
                        });
                      },
                      child: Container(
                        width: 220,
                        margin: EdgeInsets.only(right: 12),
                        padding: EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Colors.green.shade50
                              : Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isSelected
                                ? Colors.green.shade300
                                : Colors.blue.shade200,
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  isSelected
                                      ? Icons.check_circle
                                      : Icons.circle_outlined,
                                  size: 16,
                                  color: isSelected
                                      ? Colors.green
                                      : Colors.blue,
                                ),
                                SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    tagihan['jenis_iuran'] ?? 'N/A',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      fontFamily: 'InriaSerif',
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Bulan: ${tagihan['bulan'] ?? 'N/A'}',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey[600],
                                fontFamily: 'InriaSerif',
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Rp ${tagihan['total_tagihan'] ?? '0'}',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Colors.blue[700],
                                fontFamily: 'InriaSerif',
                              ),
                            ),
                            Spacer(),
                            Container(
                              width: double.infinity,
                              height: 28,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: isSelected
                                      ? Colors.green.shade600
                                      : Color(0xFF4A8AE8),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 2,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                                onPressed: isSelected
                                    ? null
                                    : () {
                                        setState(() {
                                          selectedTagihan = tagihan;
                                          _namaIuranController.text =
                                              tagihan['jenis_iuran']
                                                  ?.toString() ??
                                              '';
                                          _bulanController.text =
                                              tagihan['bulan']?.toString() ??
                                              '';
                                          _totalTagihanController.text =
                                              tagihan['total_tagihan']
                                                  ?.toString() ??
                                              '0';
                                        });
                                      },
                                child: Text(
                                  isSelected ? 'Dipilih' : 'Pilih',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontFamily: 'InriaSerif',
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        const SizedBox(height: 12),

        // Nama Iuran (auto-fill dari tagihan)
        TextField(
          controller: _namaIuranController,
          decoration: inputStyle('Nama Iuran', enabled: false),
          style: textStyle,
          enabled: false,
        ),
        const SizedBox(height: 12),

        // Bulan (auto-fill dari tagihan)
        TextField(
          controller: _bulanController,
          decoration: inputStyle('Bulan', enabled: false),
          style: textStyle,
          enabled: false,
        ),
        const SizedBox(height: 12),

        // Total Tagihan (auto-fill dari tagihan)
        TextField(
          controller: _totalTagihanController,
          decoration: inputStyle('Total Tagihan', enabled: false),
          style: textStyle,
          enabled: false,
        ),
        const SizedBox(height: 12),

        // Upload Bukti Transfer
        // Preview gambar jika sudah upload
        if (_buktiTransfer != null) ...[
          Center(
            child: Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.file(
                    _buktiTransfer!,
                    height: 150,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.check_circle,
                      color: Colors.green,
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'Bukti transfer terupload',
                      style: TextStyle(
                        fontFamily: 'InriaSerif',
                        color: Colors.green,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        ElevatedButton.icon(
          onPressed: () async {
            final picked = await _picker.pickImage(source: ImageSource.gallery);
            if (picked != null) {
              setState(() {
                _buktiTransfer = File(picked.path);
              });
            }
          },
          icon: Icon(
            _buktiTransfer == null ? Icons.upload : Icons.edit,
            color: Colors.black54,
            size: 18,
          ),
          label: Text(
            _buktiTransfer == null
                ? 'Upload Bukti Transfer'
                : 'Ganti Bukti Transfer',
            style: const TextStyle(
              color: Colors.black87,
              fontSize: 14,
              fontFamily: 'InriaSerif',
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.grey[200],
            elevation: 0,
            minimumSize: const Size(double.infinity, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
        const SizedBox(height: 24),

        // Tombol Kirim
        Center(
          child: ElevatedButton(
            onPressed: isSending ? null : _kirimPembayaran,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1976D2),
              minimumSize: const Size(double.infinity, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: isSending
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Text(
                    'Kirim Pembayaran',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'InriaSerif',
                    ),
                  ),
          ),
        ),
      ],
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
