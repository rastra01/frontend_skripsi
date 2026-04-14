import 'package:flutter/material.dart';
import 'package:citrapay/services/pengumuman_api_service.dart';

class EditPengumumanPage extends StatefulWidget {
  final Map<String, dynamic> pengumuman;
  const EditPengumumanPage({super.key, required this.pengumuman});

  @override
  State<EditPengumumanPage> createState() => _EditPengumumanPageState();
}

class _EditPengumumanPageState extends State<EditPengumumanPage> {
  final PengumumanApiService _pengumumanApiService = PengumumanApiService();
  late TextEditingController _judulController;
  late TextEditingController _isiController;
  late bool _isActive;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _judulController = TextEditingController(text: widget.pengumuman['judul']);
    _isiController = TextEditingController(text: widget.pengumuman['isi'] ?? '');
    _isActive = widget.pengumuman['status'];
  }

  @override
  void dispose() {
    _judulController.dispose();
    _isiController.dispose();
    super.dispose();
  }

  Future<void> _updateStatus(bool newStatus) async {
    setState(() => _isLoading = true);
    
    try {
      await _pengumumanApiService.ubahStatusPengumuman(
        widget.pengumuman['id'], 
        newStatus ? 'aktif' : 'nonaktif'
      );
      
      setState(() => _isActive = newStatus);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Status diubah menjadi ${newStatus ? "Aktif" : "Nonaktif"}'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengubah status: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _update() async {
    if (_judulController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Judul wajib diisi'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_isiController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Isi pengumuman wajib diisi'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Panggil API untuk update pengumuman
      await _pengumumanApiService.updatePengumuman(
        id: widget.pengumuman['id'],
        judul: _judulController.text,
        isi: _isiController.text,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Pengumuman berhasil diperbarui'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true); // Return true untuk trigger refresh
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Gagal memperbarui pengumuman: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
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
              'Edit Pengumuman Iuran',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                fontFamily: 'InriaSerif',
              ),
            ),
            const SizedBox(height: 20),
            const Text('Judul Pengumuman', style: TextStyle(fontWeight: FontWeight.bold)),
            TextField(controller: _judulController),
            const SizedBox(height: 16),
            const Text('Isi Pengumuman', style: TextStyle(fontWeight: FontWeight.bold)),
            TextField(controller: _isiController, maxLines: 4),
            const SizedBox(height: 16),
            Row(
              children: [
                const Text('Nonaktif'),
                Switch(
                  value: _isActive,
                  onChanged: _isLoading ? null : (val) => _updateStatus(val),
                ),
                const Text('Aktif'),
              ],
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _isLoading ? null : _update,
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
                _isLoading ? 'Memperbarui...' : 'Perbarui Pengumuman',
                style: const TextStyle(color: Colors.white, fontFamily: 'InriaSerif'),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blueAccent,
                minimumSize: const Size(double.infinity, 50),
                disabledBackgroundColor: Colors.blueAccent.withOpacity(0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
