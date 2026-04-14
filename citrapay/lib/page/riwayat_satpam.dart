import 'package:flutter/material.dart';
import 'dashboard_satpam.dart';
import '../services/satpam_api_service.dart';
import 'package:intl/intl.dart';

class RiwayatPembayaranSatpamPage extends StatefulWidget {
  const RiwayatPembayaranSatpamPage({super.key});

  @override
  State<RiwayatPembayaranSatpamPage> createState() =>
      _RiwayatPembayaranSatpamPageState();
}

class _RiwayatPembayaranSatpamPageState
    extends State<RiwayatPembayaranSatpamPage> {
  final TextEditingController _searchController = TextEditingController();
  final SatpamApiService _apiService = SatpamApiService();

  List<Map<String, dynamic>> riwayatList = [];
  bool isLoading = false;
  String _searchText = "";
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    _loadRiwayat();
  }

  Future<void> _loadRiwayat() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final data = await _apiService.ambilRiwayatPembayaran();
      print('📊 [RIWAYAT SATPAM] Total data diterima: ${data.length}');
      if (data.isNotEmpty) {
        print('📋 [RIWAYAT SATPAM] Contoh data pertama:');
        print('   - Nama: ${data[0]['nama_warga']}');
        print('   - Status: ${data[0]['status_pembayaran']}');
        print('   - Kode Rumah: ${data[0]['kode_rumah']}');
      }
      setState(() {
        riwayatList = data;
        isLoading = false;
      });
    } catch (e) {
      print('❌ [RIWAYAT SATPAM] Error: $e');
      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  String _formatCurrency(dynamic value) {
    if (value == null) return 'Rp 0';
    final formatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    return formatter.format(
      value is String ? double.tryParse(value) ?? 0 : value,
    );
  }

  String _formatDateTime(String? dateTime) {
    if (dateTime == null) return '-';
    try {
      final dt = DateTime.parse(dateTime);
      return DateFormat('dd MMMM yyyy HH:mm', 'id_ID').format(dt);
    } catch (e) {
      return dateTime;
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
                      selected: false,
                      onTap: () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (context) => InputPembayaranWargaPage(),
                          ),
                        );
                      },
                    ),
                    _buildMenuItem(
                      context,
                      icon: Icons.history,
                      text: 'Riwayat Pembayaran',
                      selected: true,
                      onTap: () {
                        Navigator.pop(context);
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
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        actions: const [
          Icon(Icons.notifications_none, color: Colors.white),
          SizedBox(width: 12),
          Icon(Icons.person_outline, color: Colors.white),
          SizedBox(width: 12),
        ],
        centerTitle: true,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage != null
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.red),
                  const SizedBox(height: 16),
                  Text(
                    'Error: $errorMessage',
                    style: const TextStyle(fontFamily: 'InriaSerif'),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _loadRiwayat,
                    child: const Text(
                      'Coba Lagi',
                      style: TextStyle(fontFamily: 'InriaSerif'),
                    ),
                  ),
                ],
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Riwayat Pembayaran',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'InriaSerif',
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _searchController,
                    style: const TextStyle(fontFamily: 'InriaSerif'),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search),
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
                      setState(() {
                        _searchText = value;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  ..._buildRiwayatList(),
                ],
              ),
            ),
    );
  }

  List<Widget> _buildRiwayatList() {
    if (_searchText.isEmpty) {
      return [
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
                "Tata cara melihat riwayat",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  fontSize: 16,
                  fontFamily: 'InriaSerif',
                ),
              ),
              SizedBox(height: 8),
              Text(
                "1. Masukan kode rumah (contoh: A01, B05, dll)\n2. Semua data pembayaran dari rumah tersebut akan muncul",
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
        Center(
          child: Image(
            image: AssetImage('assets/images/gambar_laporan.png'),
            height: 400,
            fit: BoxFit.contain,
          ),
        ),
      ];
    }

    final filtered = riwayatList.where((item) {
      final kodeRumah = (item['kode_rumah'] ?? '').toString().toLowerCase();
      final search = _searchText.toLowerCase();
      return kodeRumah.contains(search);
    }).toList();

    if (filtered.isEmpty) {
      return [
        const Center(
          child: Padding(
            padding: EdgeInsets.all(32.0),
            child: Text(
              'Tidak ada data ditemukan.',
              style: TextStyle(fontFamily: 'InriaSerif', fontSize: 16),
            ),
          ),
        ),
      ];
    }

    return filtered.asMap().entries.map((entry) {
      final index = entry.key + 1;
      final item = entry.value;
      return _buildRiwayatCard(index, item);
    }).toList();
  }

  Widget _buildRiwayatCard(int index, Map<String, dynamic> item) {
    final statusFromDB = item['status_pembayaran'];
    final status = (statusFromDB == null || statusFromDB.toString() == 'null') 
        ? '' 
        : statusFromDB.toString().toLowerCase().trim();
    
    print('🔍 [STATUS CHECK] Item #$index:');
    print('   - status_pembayaran: "$statusFromDB"');
    print('   - Full item: $item');
    
    // Tentukan warna dan teks status berdasarkan kondisi pembayaran
    Color statusColor;
    String statusText;
    
    // Logika status:
    // 1. Jika status = 'lunas' atau 'approved' -> Lunas (Biru)
    if (status == 'lunas' || status == 'approved' || status == 'verified' || status == 'disetujui') {
      statusColor = const Color(0xFF90CAF9); // Biru
      statusText = 'Lunas';
    } 
    // 2. Jika status = 'pending' atau 'menunggu' -> Menunggu Konfirmasi (Orange)
    else if (status == 'menunggu konfirmasi' || status == 'pending' || status == 'menunggu' || status == 'waiting') {
      statusColor = const Color(0xFFFF9800); // Orange
      statusText = 'Menunggu Konfirmasi';
    }
    // 3. Jika status = 'ditolak' atau 'rejected' -> Ditolak (Merah)
    else if (status == 'ditolak' || status == 'rejected' || status == 'tolak') {
      statusColor = const Color(0xFFE53935); // Merah
      statusText = 'Ditolak';
    }
    // 4. Jika status null/kosong -> Default ke Menunggu Konfirmasi (Orange)
    //    Karena data ini ada di riwayat berarti sudah dibayar oleh satpam
    else {
      statusColor = const Color(0xFFFF9800); // Orange
      statusText = 'Menunggu Konfirmasi';
    }
    
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.15),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildRow('No', index.toString()),
          _buildRow('Kode Rumah', item['kode_rumah']?.toString() ?? '-'),
          _buildRow('NIK', item['nik']?.toString() ?? '-'),
          _buildRow('Nama Warga', item['nama_warga']?.toString() ?? '-'),
          _buildRow('Nama Iuran', item['nama_iuran']?.toString() ?? '-'),
          _buildRow('Jenis Iuran', item['jenis_iuran']?.toString() ?? '-'),
          _buildRow('Bulan', item['bulan']?.toString() ?? '-'),
          _buildRow('Jumlah', _formatCurrency(item['jumlah_bayar'])),
          _buildRow(
            'Metode Pembayaran',
            item['metode_pembayaran']?.toString() ?? '-',
          ),
          _buildRow(
            'Waktu Pembayaran',
            _formatDateTime(item['waktu_pembayaran']?.toString()),
          ),
          Row(
            children: [
              const Text(
                'Status Pembayaran',
                style: TextStyle(
                  fontFamily: 'InriaSerif',
                  fontSize: 14,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusColor,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  statusText,
                  style: const TextStyle(
                    fontFamily: 'InriaSerif',
                    color: Colors.white,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: 'InriaSerif',
                fontSize: 14,
                color: Colors.black87,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontFamily: 'InriaSerif',
                fontSize: 14,
                color: Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
