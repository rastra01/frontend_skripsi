import 'package:flutter/material.dart';
import 'package:citrapay/services/pengumuman_api_service.dart';
import 'edit_pengumuman.dart';
import 'tambah_pengumuman.dart';
import 'dashboard_pengurus.dart';
import 'atur_iuran.dart';
import 'cek_bayar.dart';
import 'laporan_pengurus.dart';
import 'pantau_iuran.dart';
import 'manajemen_rumah_page.dart';


class KelolaPengumumanPage extends StatefulWidget {
  const KelolaPengumumanPage({super.key});

  @override
  State<KelolaPengumumanPage> createState() => _KelolaPengumumanPageState();
}

class _KelolaPengumumanPageState extends State<KelolaPengumumanPage> {
  final PengumumanApiService _pengumumanApiService = PengumumanApiService();
  List<Map<String, dynamic>> pengumumanList = [];
  bool _isLoading = true;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _loadPengumuman();
  }

  // Memuat daftar pengumuman dari database
  Future<void> _loadPengumuman() async {
    try {
      setState(() {
        _isLoading = true;
        _errorMessage = '';
      });

      final pengumumanData = await _pengumumanApiService.ambilSemuaPengumuman();
      
      setState(() {
        pengumumanList = pengumumanData.map((item) {
          return {
            'id': item['id'] ?? item['pengumuman_id'],
            'judul': item['judul'] ?? item['title'],
            'tanggal': item['tanggal'] ?? item['created_at'] ?? '',
            'status': item['status'] == 1 || item['status'] == true,
            'isi': item['isi'] ?? item['content'] ?? '',
          };
        }).toList();
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading pengumuman: $e');
      setState(() {
        _errorMessage = 'Gagal memuat data pengumuman: $e';
        _isLoading = false;
        // Fallback ke data dummy jika API gagal
        pengumumanList = _getDummyPengumuman();
      });
    }
  }

  // Fallback dummy data
  List<Map<String, dynamic>> _getDummyPengumuman() {
    return [
      {
        'id': 1,
        'judul': 'Iuran Bulan Oktober',
        'tanggal': '14 Okt 2025',
        'status': true,
        'isi': 'Mohon untuk melakukan pembayaran iuran bulan Oktober.',
      },
      {
        'id': 2,
        'judul': 'Pemutakhiran Tarif Iuran',
        'tanggal': '01 Okt 2025',
        'status': false,
        'isi': 'Tarif iuran akan diperbarui mulai bulan depan.',
      },
    ];
  }

  Future<void> _ubahStatus(int id, bool newStatus) async {
    try {
      // Update status di database
      await _pengumumanApiService.ubahStatusPengumuman(id, newStatus ? 'aktif' : 'nonaktif');
      
      // Update UI
      setState(() {
        final index = pengumumanList.indexWhere((p) => p['id'] == id);
        if (index != -1) pengumumanList[index]['status'] = newStatus;
      });

      // Show success message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Status pengumuman ${newStatus ? "diaktifkan" : "dinonaktifkan"}'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      print('Error updating pengumuman status: $e');
      
      // Show error message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengubah status: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _editPengumuman(Map<String, dynamic> data) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditPengumumanPage(pengumuman: data),
      ),
    );
    
    // Refresh data jika ada perubahan
    if (result == true) {
      _loadPengumuman();
    }
  }

  void _tambahPengumuman() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const TambahPengumumanPage(),
      ),
    );
    
    // Refresh data jika ada pengumuman baru
    if (result == true) {
      _loadPengumuman();
    }
  }

  // Delete pengumuman
  Future<void> _deletePengumuman(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Konfirmasi'),
        content: const Text('Apakah Anda yakin ingin menghapus pengumuman ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _pengumumanApiService.hapusPengumuman(id);
        _loadPengumuman(); // Refresh data
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Pengumuman berhasil dihapus'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Gagal menghapus pengumuman: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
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
      backgroundColor: Colors.white, // ✅ seluruh background putih
      child: SafeArea(
        child: Column(
          children: [
            Container(
              color: Colors.white, // ✅ header putih juga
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
              child: Container(
                color: Colors.white, // ✅ area isi drawer putih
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
                            builder: (context) => const AdminDashboard(),
                          ),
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
                            builder: (context) =>  ManajemenIuranPage(),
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
                            builder: (context) => const KeuanganPengurusScreen(),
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
                      selected: true,
                      onTap: () {
                        Navigator.pop(context);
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
            ),
          ],
        ),
      ),
    );
  }

  // 🧩 Tampilan utama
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
      floatingActionButton: FloatingActionButton(
        onPressed: _tambahPengumuman,
        backgroundColor: Colors.blueAccent,
        child: const Icon(Icons.add),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Kelola Pengumuman Iuran',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                fontFamily: 'InriaSerif',
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _buildContent(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Memuat data pengumuman...'),
          ],
        ),
      );
    }

    if (_errorMessage.isNotEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error, size: 48, color: Colors.red),
            const SizedBox(height: 16),
            Text(_errorMessage, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadPengumuman,
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      );
    }

    if (pengumumanList.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.announcement, size: 48, color: Colors.grey),
            SizedBox(height: 16),
            Text('Belum ada pengumuman'),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadPengumuman,
      child: ListView.builder(
        itemCount: pengumumanList.length,
        itemBuilder: (context, index) {
          final pengumuman = pengumumanList[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    elevation: 2,
                    color: Colors.grey[200],
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListTile(
                      title: Text(
                        pengumuman['judul'],
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontFamily: 'InriaSerif',
                        ),
                      ),
                      subtitle: Text(
                        'Tanggal: ${pengumuman['tanggal']}',
                        style: const TextStyle(fontFamily: 'InriaSerif'),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Switch(
                            value: pengumuman['status'],
                            onChanged: (val) =>
                                _ubahStatus(pengumuman['id'], val),
                          ),
                          IconButton(
                            icon: const Icon(Icons.edit, color: Colors.blueAccent),
                            onPressed: () => _editPengumuman(pengumuman),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => _deletePengumuman(pengumuman['id']),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            );
  }
}
