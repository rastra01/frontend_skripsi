import 'package:citrapay/page/atur_pengumuman.dart';
import 'package:citrapay/page/manajemen_rumah_page.dart';
import 'package:flutter/material.dart';
import 'package:citrapay/services/pemantauan_service.dart';
import 'dashboard_pengurus.dart';
import 'cek_bayar.dart';
import 'atur_iuran.dart';
import 'laporan_pengurus.dart';

class PemantauanIuran extends StatefulWidget {
  const PemantauanIuran({Key? key}) : super(key: key);

  @override
  State<PemantauanIuran> createState() => _PemantauanIuranState();
}

class _PemantauanIuranState extends State<PemantauanIuran> {
  // ✅ Variabel sesuai desain asli
  int? _pilihanIuran; // 0: Sudah Bayar, 1: Belum Bayar  
  String? selectedMonth;
  String? selectedYear;
  String selectedStatus = '';
  bool isMonthYearSelected = false;

  // ✅ Variabel untuk data dari database
  List<Map<String, dynamic>> _dataFromDatabase = [];
  bool _isLoading = false;
  String _errorMessage = '';
  
  // ✅ Gunakan PemantauanService
  final PemantauanService _pemantauanService = PemantauanService();

  // ✅ Method untuk fetch data dari database sesuai desain asli
  Future<void> _fetchDataFromDatabase() async {
    if (selectedMonth == null || selectedYear == null || _pilihanIuran == null) {
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final monthNumber = months.indexOf(selectedMonth!) + 1;
      final status = _pilihanIuran == 0 ? 'lunas' : 'belum_bayar'; // ✅ Fix: lowercase
      
      // ✅ Gunakan PemantauanService
      final response = await _pemantauanService.getPemantauanIuran(
        bulan: monthNumber,
        tahun: int.parse(selectedYear!),
        status: status,
      );

      setState(() {
        // ✅ Transform data database ke format desain asli
        _dataFromDatabase = (response['data'] as List).map((item) {
          return {
            'namaWarga': item['nama_warga'] ?? '',
            'namaTagihan': item['nama_tagihan'] ?? '', // ✅ Fix: gunakan nama_tagihan
            'jenisIuran': item['jenis_iuran'] ?? '',
            'totalTagihan': item['total_tagihan'] ?? 'Rp. 0', // ✅ Fix: sudah formatted dari backend
            'waktuPembayaran': item['waktu_pembayaran'] ?? '-', // ✅ Fix: gunakan waktu_pembayaran dari backend
            'statusPembayaran': item['status_pembayaran'] ?? '', // ✅ Fix: gunakan status_pembayaran dari backend
          };
        }).toList();
        _isLoading = false;
      });
      
    } catch (e) {
      setState(() {
        _errorMessage = 'Error: $e';
        _isLoading = false;
      });
    }
  }

  final List<String> months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember'
  ];

  List<String> get years {
    final currentYear = DateTime.now().year;
    return List.generate(5, (index) => (currentYear + index).toString());
  }

  void _checkMonthYearSelection() {
    if (selectedMonth != null && selectedYear != null) {
      setState(() {
        isMonthYearSelected = true;
        selectedStatus = '';
      });
    }
  }

  Widget _buildIuranCard(Map<String, dynamic> data, int no) {
    String statusPembayaran = data['statusPembayaran'] ?? '';
    if (_pilihanIuran == 0) {
      statusPembayaran = 'Sudah Lunas';
    } else if (_pilihanIuran == 1) {
      statusPembayaran = 'Belum Lunas';
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.12),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('No', style: TextStyle(fontFamily: 'InriaSerif', fontWeight: FontWeight.bold)),
              const SizedBox(width: 8),
              Text(no.toString(), style: const TextStyle(fontFamily: 'InriaSerif')),
            ],
          ),
          const SizedBox(height: 4),
          _buildRow('Nama Warga', data['namaWarga'] ?? ''),
          _buildRow('Nama Tagihan', data['namaTagihan'] ?? ''),
          _buildRow('Jenis Iuran', data['jenisIuran'] ?? ''),
          _buildRow('Total Tagihan', data['totalTagihan'] ?? ''),
          _buildRow('Waktu Pembayaran', data['waktuPembayaran'] ?? ''),
          _buildRow('Status Pembayaran', statusPembayaran),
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
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined, color: Colors.white),
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.person_outline, color: Colors.white),
            onPressed: () {},
          ),
        ],
      ),

      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pemantauan Iuran',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w500,
                  color: Colors.black87,
                  fontFamily: 'InriaSerif',
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Silakan pilih bulan dan tahun terlebih dahulu untuk memantau data iuran',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.black54,
                  height: 1.4,
                  fontFamily: 'InriaSerif',
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: selectedMonth,
                          hint: const Text('Bulan',
                              style: TextStyle(fontFamily: 'InriaSerif')),
                          isExpanded: true,
                          icon: const Icon(Icons.keyboard_arrow_down,
                              color: Colors.black54),
                          items: months.map((String month) {
                            return DropdownMenuItem<String>(
                              value: month,
                              child: Text(month,
                                  style: const TextStyle(
                                      fontFamily: 'InriaSerif')),
                            );
                          }).toList(),
                          onChanged: (String? newValue) {
                            setState(() => selectedMonth = newValue);
                            _checkMonthYearSelection();
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: selectedYear,
                          hint: const Text('Tahun',
                              style: TextStyle(fontFamily: 'InriaSerif')),
                          isExpanded: true,
                          icon: const Icon(Icons.keyboard_arrow_down,
                              color: Colors.black54),
                          items: years.map((String year) {
                            return DropdownMenuItem<String>(
                              value: year,
                              child: Text(year,
                                  style: const TextStyle(
                                      fontFamily: 'InriaSerif')),
                            );
                          }).toList(),
                          onChanged: (String? newValue) {
                            setState(() => selectedYear = newValue);
                            _checkMonthYearSelection();
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),

              if (!isMonthYearSelected)
                Center(
                  child: Column(
                    children: [
                      Image.asset(
                        'assets/images/gambar_laporan.png',
                        width: 300,
                        height: 300,
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                )
              else ...[
                const SizedBox(height: 16),
                const Center(
                  child: Text(
                    'Pilih data iuran',
                    style: TextStyle(
                      fontFamily: 'InriaSerif',
                      fontSize: 16,
                      color: Colors.black87,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _pilihanIuran = 0;
                        });
                        // ✅ Fetch data dari database saat pilih "Sudah Bayar"
                        _fetchDataFromDatabase();
                      },
                      child: Text(
                        'Sudah Bayar',
                        style: TextStyle(
                          fontFamily: 'InriaSerif',
                          fontSize: 15,
                          color: _pilihanIuran == 0 ? Color(0xFF1976D2) : Colors.black87,
                          decoration: TextDecoration.underline,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(width: 32),
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _pilihanIuran = 1;
                        });
                        // ✅ Fetch data dari database saat pilih "Belum Bayar"
                        _fetchDataFromDatabase();
                      },
                      child: Text(
                        'Belum Bayar',
                        style: TextStyle(
                          fontFamily: 'InriaSerif',
                          fontSize: 15,
                          color: _pilihanIuran == 1 ? Color(0xFF1976D2) : Colors.black87,
                          decoration: TextDecoration.underline,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // ✅ Loading state
                if (_isLoading) ...[
                  const Center(
                    child: Column(
                      children: [
                        CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF1976D2)),
                        ),
                        SizedBox(height: 16),
                        Text(
                          'Memuat data iuran...',
                          style: TextStyle(
                            fontFamily: 'InriaSerif',
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                ] 
                // ✅ Error state
                else if (_errorMessage.isNotEmpty) ...[
                  Center(
                    child: Column(
                      children: [
                        const Icon(Icons.error_outline, size: 64, color: Colors.red),
                        const SizedBox(height: 16),
                        Text(
                          _errorMessage,
                          style: const TextStyle(
                            fontFamily: 'InriaSerif',
                            color: Colors.red,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _fetchDataFromDatabase,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1976D2),
                          ),
                          child: const Text(
                            'Coba Lagi',
                            style: TextStyle(
                              fontFamily: 'InriaSerif',
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ]
                // ✅ Data dari database dengan desain asli
                else if (_pilihanIuran == 0) ...[
                  Row(
                    children: [
                      Container(width: 16, height: 16, color: const Color(0xFF1976D2)),
                      const SizedBox(width: 8),
                      Text(
                        'Total tagihan sudah bayar: ${_dataFromDatabase.length} tagihan',
                        style: const TextStyle(fontFamily: 'InriaSerif'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (_dataFromDatabase.isEmpty)
                    const Center(
                      child: Column(
                        children: [
                          Icon(Icons.inbox_outlined, size: 64, color: Colors.grey),
                          SizedBox(height: 16),
                          Text(
                            'Tidak ada data pembayaran lunas',
                            style: TextStyle(
                              fontFamily: 'InriaSerif',
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    for (int i = 0; i < _dataFromDatabase.length; i++)
                      _buildIuranCard(_dataFromDatabase[i], i + 1),
                ] else if (_pilihanIuran == 1) ...[
                  Row(
                    children: [
                      Container(width: 16, height: 16, color: const Color(0xFFE53935)),
                      const SizedBox(width: 8),
                      Text(
                        'Total tagihan belum bayar: ${_dataFromDatabase.length} tagihan',
                        style: const TextStyle(fontFamily: 'InriaSerif'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (_dataFromDatabase.isEmpty)
                    const Center(
                      child: Column(
                        children: [
                          Icon(Icons.inbox_outlined, size: 64, color: Colors.grey),
                          SizedBox(height: 16),
                          Text(
                            'Tidak ada data pembayaran belum lunas',
                            style: TextStyle(
                              fontFamily: 'InriaSerif',
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    for (int i = 0; i < _dataFromDatabase.length; i++)
                      _buildIuranCard(_dataFromDatabase[i], i + 1),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDrawer(BuildContext context) {
    return Drawer(
      backgroundColor: Colors.white,
      child: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.only(top: 40, bottom: 20),
              color: Colors.white,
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
                        MaterialPageRoute(builder: (context) => const AdminDashboard()),
                      );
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
                        MaterialPageRoute(builder: (context) => const CekPembayaranWarga()),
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
                        MaterialPageRoute(builder: (context) =>  ManajemenIuranPage()),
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
                        MaterialPageRoute(builder: (context) => const KeuanganPengurusScreen()),
                      );
                    },
                  ),
                  _buildMenuItem(
                    context,
                    icon: Icons.visibility_outlined,
                    text: 'Pantau Iuran',
                    selected: true, // halaman aktif
                    onTap: () => Navigator.pop(context),
                  ),
                  _buildMenuItem(
                    context,
                    icon: Icons.campaign_outlined,
                    text: 'Atur Pengumuman',
                    selected: false,
                    onTap: ()  {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (context) => const KelolaPengumumanPage()),
                      );
                    },
                  ),
                  _buildMenuItem(
                    context,
                    icon: Icons.apartment,
                    text: 'Manajemen Warga',
                    selected: false,
                    onTap: ()  {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (context) => const ManajemenRumahPage()),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem(
    BuildContext context, {
    required IconData icon,
    required String text,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Container(
      color: selected ? const Color(0xFFD2E7FF) : Colors.white,
      child: ListTile(
        leading: Icon(icon, color: Colors.black87),
        title: Text(
          text,
          style: const TextStyle(
            color: Colors.black87,
            fontFamily: 'InriaSerif',
            fontWeight: FontWeight.w400,
          ),
        ),
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20.0),
      ),
    );
  }
}