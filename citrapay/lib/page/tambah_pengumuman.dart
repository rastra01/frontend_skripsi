import 'package:flutter/material.dart';
import 'package:citrapay/services/pengumuman_api_service.dart';

class TambahPengumumanPage extends StatefulWidget {
  const TambahPengumumanPage({super.key});

  @override
  State<TambahPengumumanPage> createState() => _TambahPengumumanPageState();
}

class _TambahPengumumanPageState extends State<TambahPengumumanPage> {
  final PengumumanApiService _pengumumanApiService = PengumumanApiService();
  final TextEditingController _judulController = TextEditingController();
  final TextEditingController _isiController = TextEditingController();
  bool _isActive = true;
  bool _isLoading = false;

  Future<void> _simpan() async {
    // Validasi input
    if (_judulController.text.isEmpty || _isiController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Judul dan isi pengumuman wajib diisi'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Kirim data ke database melalui API
      await _pengumumanApiService.tambahPengumuman(
        judul: _judulController.text.trim(),
        isi: _isiController.text.trim(),
        tanggal: DateTime.now().toString().split(' ')[0], // Format: YYYY-MM-DD
        status: _isActive ? 'aktif' : 'nonaktif', // ✅ Kirim status sesuai toggle
      );

      if (mounted) {
        // Tampilkan pesan sukses
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Pengumuman berhasil ditambahkan'),
            backgroundColor: Colors.green,
          ),
        );

        // Kembali ke halaman sebelumnya dengan result true untuk refresh
        Navigator.pop(context, true);
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });

      if (mounted) {
        // Tampilkan pesan error
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Gagal menambahkan pengumuman: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.blueAccent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            const Text(
              'Tambah Pengumuman Iuran',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                fontFamily: 'InriaSerif',
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Judul Pengumuman',
              style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'InriaSerif'),
            ),
            TextField(
              controller: _judulController,
              decoration: const InputDecoration(
                hintText: 'Contoh: Iuran Bulan Oktober',
                hintStyle: TextStyle(fontFamily: 'InriaSerif'),
              ),
              style: const TextStyle(fontFamily: 'InriaSerif'),
            ),
            const SizedBox(height: 16),
            const Text(
              'Isi Pengumuman',
              style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'InriaSerif'),
            ),
            TextField(
              controller: _isiController,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'Masukkan isi pengumuman...',
                hintStyle: TextStyle(fontFamily: 'InriaSerif'),
              ),
              style: const TextStyle(fontFamily: 'InriaSerif'),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Text('Nonaktif', style: TextStyle(fontFamily: 'InriaSerif')),
                Switch(
                  value: _isActive,
                  onChanged: (val) => setState(() => _isActive = val),
                ),
                const Text('Aktif', style: TextStyle(fontFamily: 'InriaSerif')),
              ],
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _isLoading ? null : _simpan,
              icon: _isLoading 
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.save, color: Colors.white),
              label: Text(
                _isLoading ? 'Menyimpan...' : 'Simpan Pengumuman',
                style: const TextStyle(color: Colors.white, fontFamily: 'InriaSerif'),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blueAccent,
                minimumSize: const Size(double.infinity, 50),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
