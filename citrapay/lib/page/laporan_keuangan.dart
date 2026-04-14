import 'package:citrapay/page/PembayaranWarga.dart';
import 'package:citrapay/page/tampilan_warga.dart';
import 'package:citrapay/services/laporan_api_service.dart';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

class PelaporanKeuanganScreen extends StatefulWidget {
  const PelaporanKeuanganScreen({Key? key}) : super(key: key);

  @override
  State<PelaporanKeuanganScreen> createState() => _PelaporanKeuanganScreenState();
}

class _PelaporanKeuanganScreenState extends State<PelaporanKeuanganScreen> {
  final LaporanApiService _apiService = LaporanApiService();
  
  String selectedBulan = 'Bulan';
  String selectedTahun = 'Tahun';
  bool showReport = false;
  bool isLoading = false;

  // Data dari API
  double totalPemasukan = 0;
  double totalPengeluaran = 0;
  double saldoAkhir = 0;
  List<Map<String, dynamic>> rincianPemasukan = [];
  List<Map<String, dynamic>> rincianPengeluaran = [];

  // Fungsi untuk format Rupiah
  String _formatRupiah(double amount) {
    String stringValue = amount.toInt().toString();
    String result = '';
    int count = 0;

    for (int i = stringValue.length - 1; i >= 0; i--) {
      result = stringValue[i] + result;
      count++;
      if (count == 3 && i != 0) {
        result = '.$result';
        count = 0;
      }
    }
    return 'Rp $result';
  }

  // Method untuk load data dari API
  Future<void> _loadLaporanKeuangan() async {
    if (selectedBulan == 'Bulan' || selectedTahun == 'Tahun') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan pilih bulan dan tahun terlebih dahulu'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      // Konversi bulan string ke angka
      final bulanMap = {
        'Januari': 1, 'Februari': 2, 'Maret': 3, 'April': 4,
        'Mei': 5, 'Juni': 6, 'Juli': 7, 'Agustus': 8,
        'September': 9, 'Oktober': 10, 'November': 11, 'Desember': 12,
      };
      
      final bulan = bulanMap[selectedBulan] ?? 1;
      final tahun = int.parse(selectedTahun);

      // Load data dari API
      final laporan = await _apiService.ambilLaporanKeuangan(
        bulan: bulan,
        tahun: tahun,
      );

      final pemasukan = await _apiService.ambilPemasukan(
        bulan: bulan,
        tahun: tahun,
      );

      final pengeluaran = await _apiService.ambilPengeluaran(
        bulan: bulan,
        tahun: tahun,
      );

      if (mounted) {
        setState(() {
          totalPemasukan = (laporan['totalPemasukan'] ?? 0).toDouble();
          totalPengeluaran = (laporan['totalPengeluaran'] ?? 0).toDouble();
          saldoAkhir = (laporan['saldoAkhir'] ?? 0).toDouble();
          rincianPemasukan = pemasukan;
          rincianPengeluaran = pengeluaran;
          showReport = true;
          isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal memuat laporan: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _tampilkanLaporan() {
    _loadLaporanKeuangan();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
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
      drawer: Drawer(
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
                        selected: false,
                        onTap: () {
                          Navigator.pushReplacement(
                            context, 
                            MaterialPageRoute(
                              builder: (context) => DashboardPage(),
                            ),
                          );
                        },
                      ),
                      _buildMenuItem(context,
                        icon: Icons.payment,
                        text: 'Pembayaran',
                        selected: false,
                        onTap: () {
                          Navigator.pushReplacement(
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
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Section
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            color: Colors.white,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pelaporan Keuangan',
                  style: TextStyle(
                    color: Colors.black87,
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                    fontFamily: 'InriaSerif',
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Silahkan pilih bulan dan tahun terlebih dahulu untuk melihat laporan keuangan',
                  style: TextStyle(
                    color: Colors.black54,
                    fontSize: 13,
                    height: 1.4,
                    fontFamily: 'InriaSerif',
                  ),
                ),
                const SizedBox(height: 18),
                // Dropdowns Row
                Row(
                  children: [
                    // Dropdown Bulan
                    Expanded(
                      child: Container(
                        height: 42,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: selectedBulan,
                            isExpanded: true,
                            style: const TextStyle(
                              color: Colors.black87,
                              fontSize: 14,
                              fontFamily: 'InriaSerif',
                            ),
                            icon: const Icon(Icons.arrow_drop_down, color: Colors.grey),
                            items: ['Bulan', 'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember']
                                .map((String value) {
                              return DropdownMenuItem<String>(
                                value: value,
                                child: Text(value),
                              );
                            }).toList(),
                            onChanged: (String? newValue) {
                              setState(() {
                                selectedBulan = newValue!;
                                _tampilkanLaporan();
                              });
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Dropdown Tahun
                    Expanded(
                      child: Container(
                        height: 42,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: selectedTahun,
                            isExpanded: true,
                            style: const TextStyle(
                              color: Colors.black87,
                              fontSize: 14,
                              fontFamily: 'InriaSerif',
                            ),
                            icon: const Icon(Icons.arrow_drop_down, color: Colors.grey),
                            items: ['Tahun', '2021', '2022', '2023', '2024', '2025']
                                .map((String value) {
                              return DropdownMenuItem<String>(
                                value: value,
                                child: Text(value),
                              );
                            }).toList(),
                            onChanged: (String? newValue) {
                              setState(() {
                                selectedTahun = newValue!;
                                _tampilkanLaporan();
                              });
                            },
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          // Body dengan Chart dan Tabel atau Ilustrasi
          Expanded(
            child: Container(
              color: Colors.white,
              child: isLoading
                  ? const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 16),
                          Text(
                            'Memuat laporan keuangan...',
                            style: TextStyle(
                              fontFamily: 'InriaSerif',
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    )
                  : showReport
                      ? _buildReportContent()
                      : _buildEmptyState(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset(
            'assets/images/gambar_laporan.png',
            width: 400,
            height: 400,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                width: 400,
                height: 400,
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.image_outlined,
                      size: 80,
                      color: Colors.grey.shade400,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Tambahkan gambar ilustrasi di:\nassets/images/gambar_laporan.png',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                        fontFamily: 'InriaSerif',
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildReportContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Summary Cards
          Row(
            children: [
              Expanded(
                child: _buildSummaryCard(
                  'Total Pemasukan',
                  _formatRupiah(totalPemasukan),
                  Colors.blue.shade100,
                  Colors.blue.shade700,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildSummaryCard(
                  'Total Pengeluaran',
                  _formatRupiah(totalPengeluaran),
                  Colors.red.shade100,
                  Colors.red.shade700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildSummaryCard(
            'Saldo Akhir',
            _formatRupiah(saldoAkhir),
            Colors.green.shade100,
            Colors.green.shade700,
          ),
          
          const SizedBox(height: 24),
          
          // Pie Chart
          const Text(
            'Distribusi Dana Desa',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              fontFamily: 'InriaSerif',
            ),
          ),
          const SizedBox(height: 16),
          Container(
            height: 250,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey.shade300, width: 1),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  SizedBox(
                    width: 250,
                    child: PieChart(
                      PieChartData(
                        sectionsSpace: 2,
                        centerSpaceRadius: 0,
                        sections: [
                          PieChartSectionData(
                            color: Colors.blue.shade400,
                            value: totalPemasukan,
                            title: _formatRupiah(totalPemasukan),
                            radius: 110,
                            titleStyle: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              fontFamily: 'InriaSerif',
                            ),
                          ),
                          PieChartSectionData(
                            color: Colors.red.shade400,
                            value: totalPengeluaran,
                            title: _formatRupiah(totalPengeluaran),
                            radius: 110,
                            titleStyle: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              fontFamily: 'InriaSerif',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 30),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(width: 16, height: 16, color: Colors.blue.shade400),
                          const SizedBox(width: 8),
                          const Text('Pemasukan', style: TextStyle(fontFamily: 'InriaSerif', fontSize: 12)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Container(width: 16, height: 16, color: Colors.red.shade400),
                          const SizedBox(width: 8),
                          const Text('Pengeluaran', style: TextStyle(fontFamily: 'InriaSerif', fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          // Tabel Rincian Pemasukan
          const Text(
            'Rincian Pemasukan',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              fontFamily: 'InriaSerif',
            ),
          ),
          const SizedBox(height: 12),
          _buildTablePemasukan(
            rincianPemasukan,
            Colors.blue.shade700,
          ),
          
          const SizedBox(height: 24),
          
          // Tabel Rincian Pengeluaran
          const Text(
            'Rincian Pengeluaran',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              fontFamily: 'InriaSerif',
            ),
          ),
          const SizedBox(height: 12),
          _buildTablePengeluaran(
            rincianPengeluaran,
            Colors.red.shade700,
          ),
          
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(String title, String value, Color bgColor, Color textColor) {
  // ...existing code...
  return Container();
  }

  // Table untuk Pemasukan (dari pembayaran terverifikasi)
  Widget _buildTablePemasukan(List<Map<String, dynamic>> data, Color headerColor) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: headerColor,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(8),
                topRight: Radius.circular(8),
              ),
            ),
            child: const Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text(
                    'Nama Warga',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      fontFamily: 'InriaSerif',
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'Jenis Iuran',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      fontFamily: 'InriaSerif',
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'Nominal',
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      fontFamily: 'InriaSerif',
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Data Rows
          if (data.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              child: const Text(
                'Tidak ada data pemasukan',
                style: TextStyle(
                  color: Colors.grey,
                  fontFamily: 'InriaSerif',
                ),
              ),
            )
          else
            ...data.map((item) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: Colors.grey.shade200),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Text(
                        item['nama_warga'] ?? '-',
                        style: const TextStyle(
                          fontSize: 13,
                          fontFamily: 'InriaSerif',
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        item['jenis_iuran'] ?? '-',
                        style: const TextStyle(
                          fontSize: 13,
                          fontFamily: 'InriaSerif',
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        _formatRupiah((item['jumlah'] ?? 0).toDouble()),
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          fontFamily: 'InriaSerif',
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
        ],
      ),
    );
  }

  // Table untuk Pengeluaran
  Widget _buildTablePengeluaran(List<Map<String, dynamic>> data, Color headerColor) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: headerColor,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(8),
                topRight: Radius.circular(8),
              ),
            ),
            child: const Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Text(
                    'Kategori',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      fontFamily: 'InriaSerif',
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    'Keterangan',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      fontFamily: 'InriaSerif',
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'Jumlah',
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      fontFamily: 'InriaSerif',
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Data Rows
          if (data.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              child: const Text(
                'Tidak ada data pengeluaran',
                style: TextStyle(
                  color: Colors.grey,
                  fontFamily: 'InriaSerif',
                ),
              ),
            )
          else
            ...data.map((item) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: Colors.grey.shade200),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: Text(
                        item['kategori'] ?? '-',
                        style: const TextStyle(
                          fontSize: 13,
                          fontFamily: 'InriaSerif',
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: Text(
                        item['keterangan'] ?? '-',
                        style: const TextStyle(
                          fontSize: 13,
                          fontFamily: 'InriaSerif',
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        _formatRupiah((item['jumlah'] ?? 0).toDouble()),
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          fontFamily: 'InriaSerif',
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
        ],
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