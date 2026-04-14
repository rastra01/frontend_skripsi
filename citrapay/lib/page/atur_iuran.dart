import 'package:citrapay/page/pantau_iuran.dart';
import 'package:citrapay/services/iuran_api_service.dart';
import 'package:flutter/material.dart';
import 'tambah_iuran.dart';
import 'edit_iuran.dart';
import 'package:citrapay/page/dashboard_pengurus.dart';
import 'package:citrapay/page/cek_bayar.dart';
import 'package:citrapay/page/laporan_pengurus.dart';
import 'package:citrapay/page/atur_pengumuman.dart';
import 'package:citrapay/page/manajemen_rumah_page.dart';

class ManajemenIuranPage extends StatefulWidget {
  const ManajemenIuranPage({Key? key}) : super(key: key);

  @override
  State<ManajemenIuranPage> createState() => _ManajemenIuranPageState();
}

class _ManajemenIuranPageState extends State<ManajemenIuranPage> {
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
                            builder: (context) => const AdminDashboard(),
                          ),
                        );
                      },
                    ),
                    _buildMenuItem(context,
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
                    _buildMenuItem(context,
                      icon: Icons.edit,
                      text: 'Atur Iuran',
                      selected: true,
                      onTap: () {
                        Navigator.pop(context);
                      },
                    ),
                    _buildMenuItem(context,
                      icon: Icons.receipt_long_outlined,
                      text: 'Laporan Keuangan',
                      selected: false,
                      onTap: () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const KeuanganPengurusScreen(),
                          ),
                        );
                      },
                    ),
                    _buildMenuItem(context,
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
                    _buildMenuItem(context,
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
                    _buildMenuItem(context,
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

  final IuranApiService _apiService = IuranApiService();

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
      body: Stack(
        children: [
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _apiService.getAllIuran(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              } else if (snapshot.hasError) {
                return Center(child: Text('Gagal memuat data iuran'));
              } else {
                final iuranList = snapshot.data ?? [];
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Manajemen Iuran Warga",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'InriaSerif',
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        "Data iuran yang ada di tabel adalah data iuran aktif",
                        style: TextStyle(fontSize: 14, fontFamily: 'InriaSerif'),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(8),
                              decoration: const BoxDecoration(
                                color: Color(0xFF1976D2),
                                borderRadius: BorderRadius.only(
                                  topLeft: Radius.circular(8),
                                  topRight: Radius.circular(8),
                                ),
                              ),
                              child: const Text(
                                "Daftar Iuran",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontFamily: 'InriaSerif',
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                            Table(
                              border: TableBorder.symmetric(
                                inside: const BorderSide(color: Colors.grey),
                                outside: const BorderSide(color: Colors.grey),
                              ),
                              columnWidths: const {
                                0: FlexColumnWidth(1.5),
                                1: FlexColumnWidth(1.5),
                                2: FlexColumnWidth(1.5),
                                3: FlexColumnWidth(1.4),
                              },
                              children: [
                                const TableRow(
                                  decoration: BoxDecoration(color: Color(0xFFE3F2FD)),
                                  children: [
                                    Padding(
                                      padding: EdgeInsets.symmetric(vertical: 4.0),
                                      child: Center(child: Text("Nama", style: TextStyle(fontFamily: 'InriaSerif'))),
                                    ),
                                    Padding(
                                      padding: EdgeInsets.symmetric(vertical: 4.0),
                                      child: Center(child: Text("Jenis", style: TextStyle(fontFamily: 'InriaSerif'))),
                                    ),
                                    Padding(
                                      padding: EdgeInsets.symmetric(vertical: 4.0),
                                      child: Center(child: Text("Nominal", style: TextStyle(fontFamily: 'InriaSerif'))),
                                    ),
                                    Padding(
                                      padding: EdgeInsets.symmetric(vertical: 4.0),
                                      child: Center(child: Text("Aksi", style: TextStyle(fontFamily: 'InriaSerif'))),
                                    ),
                                  ],
                                ),
                                ...iuranList.map((iuran) {
                                  return TableRow(
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.symmetric(vertical: 2.0),
                                        child: Center(child: Text(iuran["nama"]?.toString() ?? "", style: TextStyle(fontFamily: 'InriaSerif'))),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(vertical: 2.0),
                                        child: Center(child: Text(iuran["jenis"]?.toString() ?? "", style: TextStyle(fontFamily: 'InriaSerif'))),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(vertical: 2.0),
                                        child: Center(child: Text("Rp ${iuran["nominal"]?.toString() ?? "0"}", style: TextStyle(fontFamily: 'InriaSerif'))),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(vertical: 2.0),
                                        child: Center(
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                IconButton(
                                                  icon: const Icon(Icons.edit, color: Colors.black54, size: 16),
                                                  padding: EdgeInsets.zero,
                                                  constraints: const BoxConstraints(),
                                                   onPressed: () async {
                                                     final result = await Navigator.push(
                                                       context,
                                                       MaterialPageRoute(
                                                         builder: (context) => EditIuranPage(iuranData: iuran),
                                                       ),
                                                     );
                                                     
                                                     // Refresh halaman jika edit berhasil
                                                     if (result == true) {
                                                       setState(() {
                                                         // Rebuild FutureBuilder untuk refresh data
                                                       });
                                                     }
                                                   },
                                                ),
                                                const SizedBox(width: 4),
                                                IconButton(
                                                  icon: const Icon(Icons.delete, color: Colors.redAccent, size: 16),
                                                  padding: EdgeInsets.zero,
                                                  constraints: const BoxConstraints(),
                                                  onPressed: () async {
                                                    final confirm = await showDialog<bool>(
                                                      context: context,
                                                      builder: (context) => AlertDialog(
                                                        title: const Text('Konfirmasi Hapus'),
                                                        content: const Text('Apakah Anda yakin ingin menghapus iuran ini?'),
                                                        actions: [
                                                          TextButton(
                                                            onPressed: () => Navigator.of(context).pop(false),
                                                            child: const Text('Batal'),
                                                          ),
                                                          TextButton(
                                                            onPressed: () => Navigator.of(context).pop(true),
                                                            child: const Text('Hapus', style: TextStyle(color: Colors.red)),
                                                          ),
                                                        ],
                                                      ),
                                                    );
                                                    if (confirm == true) {
                                                      try {
                                                        final iuranId = iuran["iuran_id"] is int 
                                                          ? iuran["iuran_id"] 
                                                          : int.parse(iuran["iuran_id"].toString());
                                                        await _apiService.deleteIuran(iuranId);
                                                        ScaffoldMessenger.of(context).showSnackBar(
                                                          const SnackBar(content: Text('Iuran berhasil dihapus')),
                                                        );
                                                        Navigator.pushReplacement(
                                                          context,
                                                          MaterialPageRoute(
                                                            builder: (context) => ManajemenIuranPage(),
                                                          ),
                                                        );
                                                      } catch (e) {
                                                        ScaffoldMessenger.of(context).showSnackBar(
                                                          SnackBar(content: Text('Gagal menghapus iuran: $e')),
                                                        );
                                                      }
                                                    }
                                                  },
                                                )
                                              ], // end Row children
                                            ), // end Row
                                          ), // end FittedBox
                                        ), // end Center
                                      ), // end Padding
                                    ], // end TableRow children
                                  ); // end TableRow
                                }).toList(),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: 150,
                        child: ElevatedButton(
                          onPressed: () async {
                            final result = await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const FormTambahIuran(),
                              ),
                            );
                            if (result == true) {
                              // refresh data
                              setState(() {});
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1976D2),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          child: const Text(
                            "Tambah Iuran",
                            style: TextStyle(color: Colors.white, fontFamily: 'InriaSerif'),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                     Text(
                        "Total Iuran: ${iuranList.length}\n"
                        "Iuran Tetap: ${iuranList.where((i) => i["jenis"] == "Iuran Tetap").length}\n"
                        "Iuran Variabel: ${iuranList.where((i) => i["jenis"] == "Iuran Variabel").length}",
                        style: const TextStyle(fontSize: 14, fontFamily: 'InriaSerif'),
                      ),
                      const SizedBox(height: 150),
                    ],
                  ),
                );
              }
            },
          ),
          // Gambar di pojok kanan bawah
          Positioned(
            bottom: -24,
            right: 0,
            child: Image.asset(
              'assets/images/iuran.png',
              width: 200,
            ),
          ),
        ],
      ),
    );
  }
}
