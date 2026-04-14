import 'package:flutter/material.dart';
import '../services/rumah_api_service.dart';
import 'package:citrapay/page/dashboard_pengurus.dart';
import 'package:citrapay/page/cek_bayar.dart';
import 'package:citrapay/page/atur_iuran.dart';
import 'package:citrapay/page/laporan_pengurus.dart';
import 'package:citrapay/page/pantau_iuran.dart';
import 'package:citrapay/page/atur_pengumuman.dart';
import 'package:citrapay/page/profile_page.dart';

class ManajemenRumahPage extends StatefulWidget {
  const ManajemenRumahPage({Key? key}) : super(key: key);

  @override
  State<ManajemenRumahPage> createState() => _ManajemenRumahPageState();
}

class _ManajemenRumahPageState extends State<ManajemenRumahPage> {
  List<Rumah> _rumahList = [];
  List<WargaTanpaRumah> _wargaTanpaRumah = [];
  RumahSummary? _summary;
  bool _isLoading = true;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _loadDataRumah();
  }

  Future<void> _loadDataRumah() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      print('🔄 Loading data rumah...');
      
      // Load semua rumah
      final rumahResult = await RumahApiService.getAllRumah();
      print('✅ Rumah result: ${rumahResult['success']}');
      print('📊 Rumah list length: ${(rumahResult['rumah_list'] as List?)?.length ?? 0}');
      
      // Load warga tanpa rumah
      final wargaTanpaRumah = await RumahApiService.getWargaTanpaRumah();
      print('✅ Warga tanpa rumah: ${wargaTanpaRumah.length}');

      if (!mounted) return;

      setState(() {
        _rumahList = rumahResult['rumah_list'] as List<Rumah>? ?? [];
        _summary = rumahResult['summary'] as RumahSummary?;
        _wargaTanpaRumah = wargaTanpaRumah;
        _isLoading = false;
        
        if (rumahResult['success'] == false) {
          _errorMessage = rumahResult['message'] ?? 'Gagal memuat data';
        }
      });
      
      print('✅ Data loaded successfully!');
    } catch (e, stackTrace) {
      print('❌ Error loading data: $e');
      print('📍 Stack trace: $stackTrace');
      
      if (!mounted) return;
      
      setState(() {
        _isLoading = false;
        _errorMessage = 'Error: $e\n\nPastikan:\n1. Server Laravel berjalan\n2. BASE_URL sudah benar\n3. Tabel rumah sudah dibuat\n4. API endpoint berfungsi';
      });
    }
  }

  Widget _buildSummaryCard() {
    if (_summary == null) return SizedBox.shrink();

    // Hitung jumlah warga tetap dan kontrak
    final wargaTetap = _rumahList.where((r) => r.isBerpenghuni && r.isTetap).length;
    final wargaKontrak = _rumahList.where((r) => r.isBerpenghuni && r.isKontrak).length;
    final kontrakAkanHabis = _rumahList.where((r) => r.isBerpenghuni && r.kontrakAkanHabis).length;

    return Card(
      margin: EdgeInsets.all(16),
      elevation: 4,
      color: Colors.grey[200],
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ringkasan Perumahan',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.blue[800],
              ),
            ),
            SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildSummaryItem('Total Rumah', '${_summary!.totalRumah}', Colors.blue),
                _buildSummaryItem('Berpenghuni', '${_summary!.berpenghuni}', Colors.green),
                _buildSummaryItem('Kosong', '${_summary!.kosong}', Colors.orange),
              ],
            ),
            SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildSummaryItem('Blok A', '${_summary!.blokA}', Colors.purple),
                _buildSummaryItem('Blok B', '${_summary!.blokB}', Colors.indigo),
                _buildSummaryItem('Blok C', '${_summary!.blokC}', Colors.teal),
              ],
            ),
            Divider(height: 24),
            Text(
              'Status Kepemilikan',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.blue[800],
              ),
            ),
            SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildSummaryItem('Warga Tetap', '$wargaTetap', Colors.teal),
                _buildSummaryItem('Warga Kontrak', '$wargaKontrak', Colors.amber),
                if (kontrakAkanHabis > 0)
                  _buildSummaryItem('Kontrak Akan Habis', '$kontrakAkanHabis', Colors.red),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildRumahGrid() {
    if (_rumahList.isEmpty) {
      return Center(
        child: Text('Tidak ada data rumah'),
      );
    }

    // Organisir rumah per blok
    Map<String, List<Rumah>> rumahPerBlok = {};
    for (var rumah in _rumahList) {
      if (!rumahPerBlok.containsKey(rumah.blok)) {
        rumahPerBlok[rumah.blok] = [];
      }
      rumahPerBlok[rumah.blok]!.add(rumah);
    }

    // Sort blok: A, B, C
    final sortedBloks = rumahPerBlok.keys.toList()..sort();

    return Column(
      children: sortedBloks.map((blok) {
        final rumahBlok = rumahPerBlok[blok]!;
        rumahBlok.sort((a, b) => a.nomor.compareTo(b.nomor));

        return Card(
          margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          color: Colors.grey[200],
          child: ExpansionTile(
            title: Text(
              'Blok $blok (${rumahBlok.length} rumah)',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            subtitle: Text(
              'Berpenghuni: ${rumahBlok.where((r) => r.isBerpenghuni).length} • '
              'Kosong: ${rumahBlok.where((r) => r.isKosong).length}',
            ),
            children: [
              Padding(
                padding: EdgeInsets.all(16),
                child: GridView.builder(
                  shrinkWrap: true,
                  physics: NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 5,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 0.85,
                  ),
                  itemCount: rumahBlok.length,
                  itemBuilder: (context, index) {
                    return _buildRumahCard(rumahBlok[index]);
                  },
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildRumahCard(Rumah rumah) {
    final isKosong = rumah.isKosong;
    Color bgColor;
    Color borderColor;
    Color textColor;
    
    if (isKosong) {
      bgColor = Colors.orange[100]!;
      borderColor = Colors.orange;
      textColor = Colors.orange[800]!;
    } else if (rumah.isKontrak) {
      // Warna berbeda untuk warga kontrak
      if (rumah.kontrakAkanHabis) {
        bgColor = Colors.red[100]!;
        borderColor = Colors.red;
        textColor = Colors.red[800]!;
      } else {
        bgColor = Colors.amber[100]!;
        borderColor = Colors.amber[700]!;
        textColor = Colors.amber[900]!;
      }
    } else {
      // Warga tetap
      bgColor = Colors.green[100]!;
      borderColor = Colors.green;
      textColor = Colors.green[800]!;
    }

    return GestureDetector(
      onTap: () => _showRumahDetail(rumah),
      child: Container(
        decoration: BoxDecoration(
          color: bgColor,
          border: Border.all(color: borderColor, width: 2),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  rumah.statusEmoji,
                  style: TextStyle(fontSize: 18),
                ),
                if (rumah.isKontrak) 
                  Text(
                    rumah.kepemilikanEmoji,
                    style: TextStyle(fontSize: 14),
                  ),
              ],
            ),
            Text(
              rumah.kodeRumah,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
            if (rumah.isBerpenghuni && rumah.namaPemilik != null)
              Text(
                rumah.namaPemilik!.length > 7 
                    ? '${rumah.namaPemilik!.substring(0, 7)}...'
                    : rumah.namaPemilik!,
                style: TextStyle(
                  fontSize: 7,
                  color: textColor,
                ),
                textAlign: TextAlign.center,
              ),
            if (rumah.kontrakAkanHabis)
              Text(
                '⚠️',
                style: TextStyle(fontSize: 10),
              ),
          ],
        ),
      ),
    );
  }

  // Helper method untuk mendapatkan label status kepemilikan
  String _getStatusKepemilikanLabel(int status) {
    switch (status) {
      case 0:
        return 'Kosong';
      case 1:
        return 'Tetap';
      case 2:
        return 'Kontrak';
      default:
        return 'Unknown';
    }
  }

  void _showRumahDetail(Rumah rumah) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Detail ${rumah.namaLengkap}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDetailRow('Status', rumah.statusHunian),
              if (rumah.isBerpenghuni) ...[
                _buildDetailRow('Pemilik', rumah.namaPemilik ?? '-'),
                _buildDetailRow('Telepon', rumah.teleponPemilik ?? '-'),
                Divider(),
                _buildDetailRow('Kepemilikan', _getStatusKepemilikanLabel(rumah.statusKepemilikan)),
                if (rumah.isKontrak) ...[
                  if (rumah.tanggalMulaiKontrak != null)
                    _buildDetailRow('Mulai Kontrak', 
                      '${rumah.tanggalMulaiKontrak!.day}/${rumah.tanggalMulaiKontrak!.month}/${rumah.tanggalMulaiKontrak!.year}'),
                  if (rumah.tanggalSelesaiKontrak != null)
                    _buildDetailRow('Selesai Kontrak', 
                      '${rumah.tanggalSelesaiKontrak!.day}/${rumah.tanggalSelesaiKontrak!.month}/${rumah.tanggalSelesaiKontrak!.year}'),
                  if (rumah.kontrakAkanHabis)
                    Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Container(
                        padding: EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.red[100],
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.warning, color: Colors.red, size: 20),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Kontrak akan habis dalam 30 hari!',
                                style: TextStyle(
                                  color: Colors.red[900],
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (rumah.kontrakHabis)
                    Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Container(
                        padding: EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.red[200],
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.error, color: Colors.red, size: 20),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Kontrak sudah habis!',
                                style: TextStyle(
                                  color: Colors.red[900],
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
                Divider(),
                if (rumah.tanggalHuni != null)
                  _buildDetailRow('Tanggal Huni', 
                    '${rumah.tanggalHuni!.day}/${rumah.tanggalHuni!.month}/${rumah.tanggalHuni!.year}'),
              ],
            ],
          ),
        ),
        actions: [
          if (rumah.isBerpenghuni)
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _showKosongkanDialog(rumah);
              },
              child: Text(
                'Kosongkan',
                style: TextStyle(color: Colors.red),
              ),
            ),
          if (rumah.isKosong)
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _showGantiPemilikDialog(rumah);
              },
              child: Text('Isi Rumah'),
            ),
          if (rumah.isBerpenghuni)
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _showGantiPemilikDialog(rumah);
              },
              child: Text('Ganti Pemilik'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              '$label:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
  }

  void _showGantiPemilikDialog(Rumah rumah) {
    if (_wargaTanpaRumah.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Tidak ada warga yang bisa dipindah ke rumah ini'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(rumah.isKosong ? 'Isi Rumah ${rumah.kodeRumah}' : 'Ganti Pemilik ${rumah.kodeRumah}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (rumah.isBerpenghuni)
              Text(
                'Pemilik saat ini: ${rumah.namaPemilik}\n',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            Text('Pilih warga baru:'),
            SizedBox(height: 16),
            Container(
              height: 200,
              width: double.maxFinite,
              child: ListView.builder(
                itemCount: _wargaTanpaRumah.length,
                itemBuilder: (context, index) {
                  final warga = _wargaTanpaRumah[index];
                  return ListTile(
                    title: Text(warga.nama),
                    subtitle: warga.email != null ? Text('Email: ${warga.email}') : null,
                    onTap: () {
                      Navigator.pop(context);
                      _showStatusKepemilikanDialog(rumah.kodeRumah, warga.userId, warga.nama);
                    },
                  );
                },
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Batal'),
          ),
        ],
      ),
    );
  }

  void _showStatusKepemilikanDialog(String kodeRumah, int userId, String namaWarga) {
    int selectedStatus = 1; // Default: Tetap
    DateTime? tanggalMulai;
    DateTime? tanggalSelesai;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text('Pilih Status Kepemilikan'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Warga: $namaWarga\nRumah: $kodeRumah\n', 
                style: TextStyle(fontWeight: FontWeight.bold)),
              RadioListTile<int>(
                title: Text('Warga Tetap'),
                value: 1,
                groupValue: selectedStatus,
                onChanged: (value) {
                  setState(() {
                    selectedStatus = value!;
                    tanggalMulai = null;
                    tanggalSelesai = null;
                  });
                },
              ),
              RadioListTile<int>(
                title: Text('Warga Kontrak'),
                value: 2,
                groupValue: selectedStatus,
                onChanged: (value) {
                  setState(() {
                    selectedStatus = value!;
                  });
                },
              ),
              if (selectedStatus == 2) ...[
                SizedBox(height: 8),
                Divider(),
                ListTile(
                  title: Text('Tanggal Mulai Kontrak'),
                  subtitle: Text(tanggalMulai != null 
                    ? '${tanggalMulai!.day}/${tanggalMulai!.month}/${tanggalMulai!.year}'
                    : 'Pilih tanggal'),
                  trailing: Icon(Icons.calendar_today),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now(),
                      firstDate: DateTime.now(),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) {
                      setState(() => tanggalMulai = picked);
                    }
                  },
                ),
                ListTile(
                  title: Text('Tanggal Selesai Kontrak'),
                  subtitle: Text(tanggalSelesai != null 
                    ? '${tanggalSelesai!.day}/${tanggalSelesai!.month}/${tanggalSelesai!.year}'
                    : 'Pilih tanggal'),
                  trailing: Icon(Icons.event),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: tanggalMulai?.add(Duration(days: 365)) ?? DateTime.now().add(Duration(days: 365)),
                      firstDate: tanggalMulai ?? DateTime.now(),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) {
                      setState(() => tanggalSelesai = picked);
                    }
                  },
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                // Validasi tanggal kontrak
                if (selectedStatus == 2 && (tanggalMulai == null || tanggalSelesai == null)) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Harap isi tanggal kontrak'), backgroundColor: Colors.orange),
                  );
                  return;
                }
                Navigator.pop(context);
                _gantiPemilik(kodeRumah, userId, namaWarga, selectedStatus, tanggalMulai, tanggalSelesai);
              },
              child: Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  void _showKosongkanDialog(Rumah rumah) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Kosongkan Rumah ${rumah.kodeRumah}'),
        content: Text(
          'Apakah Anda yakin ingin mengosongkan rumah ini?\n\n'
          'Pemilik saat ini: ${rumah.namaPemilik}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Batal'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _kosongkanRumah(rumah.kodeRumah);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text('Ya, Kosongkan'),
          ),
        ],
      ),
    );
  }

  Future<void> _gantiPemilik(
    String kodeRumah, 
    int userIdBaru, 
    String namaWarga,
    int statusKepemilikan,
    DateTime? tanggalMulai,
    DateTime? tanggalSelesai,
  ) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Mengganti pemilik rumah...'),
              ],
            ),
          ),
        ),
      ),
    );

    try {
      print('📤 SENDING TO API:');
      print('   kodeRumah: $kodeRumah');
      print('   userIdBaru: $userIdBaru');
      print('   statusKepemilikan: $statusKepemilikan');
      print('   tanggalMulai: $tanggalMulai');
      print('   tanggalSelesai: $tanggalSelesai');
      
      final result = await RumahApiService.gantiPemilikRumah(
        kodeRumah,
        userIdBaru,
        statusKepemilikan: statusKepemilikan,
        tanggalMulaiKontrak: tanggalMulai,
        tanggalSelesaiKontrak: tanggalSelesai,
      );

      Navigator.pop(context); // Close loading dialog

      if (result['success']) {
        final statusLabel = statusKepemilikan == 1 ? 'Tetap' : 'Kontrak';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ Rumah $kodeRumah berhasil dipindah ke $namaWarga ($statusLabel)'),
            backgroundColor: Colors.green,
          ),
        );
        _loadDataRumah(); // Refresh data
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ ${result['message']}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      Navigator.pop(context); // Close loading dialog
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _kosongkanRumah(String kodeRumah) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Mengosongkan rumah...'),
              ],
            ),
          ),
        ),
      ),
    );

    try {
      final result = await RumahApiService.kosongkanRumah(kodeRumah);

      Navigator.pop(context); // Close loading dialog

      if (result['success']) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ Rumah $kodeRumah berhasil dikosongkan'),
            backgroundColor: Colors.green,
          ),
        );
        _loadDataRumah(); // Refresh data
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ ${result['message']}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      Navigator.pop(context); // Close loading dialog
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildWargaTanpaRumahSection() {
    if (_wargaTanpaRumah.isEmpty) {
      return SizedBox.shrink();
    }

    return Card(
      margin: EdgeInsets.all(16),
      color: Colors.grey[200],
      child: ExpansionTile(
        title: Text(
          'Warga Tanpa Rumah (${_wargaTanpaRumah.length})',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        children: [
          ListView.builder(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            itemCount: _wargaTanpaRumah.length,
            itemBuilder: (context, index) {
              final warga = _wargaTanpaRumah[index];
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.red[100],
                  child: Icon(Icons.person, color: Colors.red),
                ),
                title: Text(warga.nama),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (warga.telepon != null) Text('Telepon: ${warga.telepon}'),
                    if (warga.alamat != null) Text('Alamat: ${warga.alamat}'),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  void _showPilihRumahDialog(WargaTanpaRumah warga) {
    final rumahKosong = _rumahList.where((r) => r.isKosong).toList();
    
    if (rumahKosong.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Tidak ada rumah kosong yang tersedia'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Pilih Rumah untuk ${warga.nama}'),
        content: Container(
          height: 300,
          width: double.maxFinite,
          child: ListView.builder(
            itemCount: rumahKosong.length,
            itemBuilder: (context, index) {
              final rumah = rumahKosong[index];
              return ListTile(
                title: Text(rumah.namaLengkap),
                subtitle: Text('Blok ${rumah.blok} • Status: ${rumah.statusHunian}'),
                onTap: () {
                  Navigator.pop(context);
                  _showStatusKepemilikanDialog(rumah.kodeRumah, warga.userId, warga.nama);
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Batal'),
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
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ProfilePage(),
                ),
              );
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
                    'Manajemen Warga',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'InriaSerif',
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Kelola data perumahan dan penghuni',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey,
                      fontFamily: 'InriaSerif',
                    ),
                  ),
                  if (_isLoading) ...[
                    const SizedBox(height: 12),
                    const Center(child: CircularProgressIndicator()),
                  ]
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Content
            if (_isLoading)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(32.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 16),
                      Text('Memuat data rumah...'),
                    ],
                  ),
                ),
              )
            else if (_errorMessage.isNotEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(32.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, size: 64, color: Colors.red),
                      SizedBox(height: 16),
                      Text(
                        _errorMessage,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.red),
                      ),
                      SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadDataRumah,
                        child: Text('Coba Lagi'),
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              _buildSummaryCard(),
              _buildWargaTanpaRumahSection(),
              _buildRumahGrid(),
              SizedBox(height: 20),
            ]
          ],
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
}
