import 'package:citrapay/page/atur_pengumuman.dart';
import 'package:citrapay/page/atur_iuran.dart';
import 'package:citrapay/page/laporan_pengurus.dart';
import 'package:citrapay/page/pantau_iuran.dart';
import 'package:citrapay/page/manajemen_rumah_page.dart';
import 'package:flutter/material.dart';
import 'dashboard_pengurus.dart';
import 'package:citrapay/services/pembayaran_api_service.dart';
import 'package:citrapay/services/admin_notification_service.dart'; // ✨ Import notification service

class CekPembayaranWarga extends StatefulWidget {
  const CekPembayaranWarga({Key? key}) : super(key: key);

  @override
  State<CekPembayaranWarga> createState() => _CekPembayaranWargaState();
}

class _CekPembayaranWargaState extends State<CekPembayaranWarga> {
  final TextEditingController _searchController = TextEditingController();
  final AdminNotificationService _adminNotificationService = AdminNotificationService(); // ✨ Add notification service
  
  // ✅ Database data variables
  List<Map<String, dynamic>> _dataWarga = [];
  List<Map<String, dynamic>> _filteredDataWarga = [];
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadPembayaranData();
    _searchController.addListener(_filterData);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ✅ Load data pembayaran dari database
  Future<void> _loadPembayaranData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      print('🔥 CekPembayaranWarga - Loading pembayaran data...');
      
      // Get all pembayaran dengan status "Menunggu Konfirmasi" untuk validasi pengurus
      final pembayaranData = await PembayaranApiService.getAllPembayaranMenungguValidasi();
      
      print('✅ CekPembayaranWarga - Received ${pembayaranData.length} items');
      
      // Transform data untuk UI
      final transformedData = <Map<String, dynamic>>[];
      for (var i = 0; i < pembayaranData.length; i++) {
        final item = pembayaranData[i];
        transformedData.add({
          'no': '${i + 1}',
          'namaWarga': item['nama_warga'] ?? item['user_name'] ?? 'N/A',
          'namaTagihan': item['nama_iuran'] ?? 'N/A',
          'jenisIuran': item['jenis_iuran'] ?? 'N/A',
          'totalTagihan': 'Rp ${item['total_tagihan'] ?? item['jumlah'] ?? '0'}',
          'waktuPembayaran': item['created_at'] ?? item['tanggal_pembayaran'] ?? 'N/A',
          'statusPembayaran': item['status'] ?? 'Menunggu Konfirmasi',
          'lihatBukti': true,
          'bukti_path': item['bukti_transfer'] ?? item['bukti_pembayaran'] ?? '',
          'pembayaran_id': item['id'], // tagihan_id dari backend
          'user_id': item['user_id'],
        });
      }

      setState(() {
        _dataWarga = transformedData;
        _filteredDataWarga = List.from(transformedData);
        _isLoading = false;
      });

      print('🎯 CekPembayaranWarga - Data loaded successfully: ${_dataWarga.length} items');
      
    } catch (e) {
      print('❌ Error loading pembayaran data: $e');
      setState(() {
        _errorMessage = 'Gagal memuat data pembayaran: $e';
        _isLoading = false;
      });
    }
  }

  // ✅ NEW: Method untuk validasi pembayaran
  Future<void> _validasiPembayaran(Map<String, dynamic> data) async {
    try {
      // ✨ Show beautiful loading dialog untuk validasi
      _showBeautifulLoadingDialog(
        title: 'Memvalidasi Pembayaran',
        message: 'Sedang memproses validasi pembayaran...\nMohon tunggu sebentar',
        primaryColor: Color(0xFF42A5F5),
        icon: Icons.check_circle_outline,
      );

      final result = await PembayaranApiService.validasiPembayaran(
        pembayaranId: data['pembayaran_id'].toString(),
      );

      Navigator.of(context).pop(); // Close loading dialog

      if (result['success'] == true) {
        // ✨ Send notification to user about payment approval (non-blocking)
        _adminNotificationService.sendPaymentApprovalNotification(
          userId: int.tryParse(data['user_id']?.toString() ?? '0') ?? 0,
          pembayaranId: int.tryParse(data['pembayaran_id']?.toString() ?? '0') ?? 0,
          namaIuran: data['namaTagihan']?.toString() ?? 'Iuran',
        ).then((success) {
          if (success) {
            print('✅ Approval notification sent successfully');
          } else {
            print('⚠️ Approval notification failed, but validation succeeded');
          }
        });

        // Show success dialog
        await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Berhasil', style: TextStyle(fontFamily: 'InriaSerif')),
            content: Text(
              result['message'] ?? 'Pembayaran berhasil divalidasi',
              style: const TextStyle(fontFamily: 'InriaSerif'),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK', style: TextStyle(fontFamily: 'InriaSerif')),
              ),
            ],
          ),
        );
        
        // Refresh data setelah validasi
        _loadPembayaranData();
      } else {
        // Show error dialog
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Error', style: TextStyle(fontFamily: 'InriaSerif')),
            content: Text(
              result['message'] ?? 'Gagal memvalidasi pembayaran',
              style: const TextStyle(fontFamily: 'InriaSerif'),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK', style: TextStyle(fontFamily: 'InriaSerif')),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      Navigator.of(context).pop(); // Close loading dialog if still open
      
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Error', style: TextStyle(fontFamily: 'InriaSerif')),
          content: Text(
            'Terjadi kesalahan: $e',
            style: const TextStyle(fontFamily: 'InriaSerif'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK', style: TextStyle(fontFamily: 'InriaSerif')),
            ),
          ],
        ),
      );
    }
  }

  // ✅ NEW: Method untuk tolak pembayaran  
  Future<void> _tolakPembayaran(Map<String, dynamic> data) async {
    // Show confirmation dialog first
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Konfirmasi', style: TextStyle(fontFamily: 'InriaSerif')),
        content: Text(
          'Apakah Anda yakin ingin menolak pembayaran ini?\n\nNama: ${data['namaWarga']}\nTagihan: ${data['namaTagihan']}',
          style: const TextStyle(fontFamily: 'InriaSerif'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal', style: TextStyle(fontFamily: 'InriaSerif')),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(
              'Tolak', 
              style: TextStyle(color: Colors.red, fontFamily: 'InriaSerif')
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      // ✨ Show beautiful loading dialog untuk tolak
      _showBeautifulLoadingDialog(
        title: 'Menolak Pembayaran',
        message: 'Sedang memproses penolakan...\nMohon tunggu sebentar',
        primaryColor: Colors.red.shade400,
        icon: Icons.cancel_outlined,
      );

      final result = await PembayaranApiService.tolakPembayaran(
        pembayaranId: data['pembayaran_id'].toString(),
      );

      Navigator.of(context).pop(); // Close loading dialog

      if (result['success'] == true) {
        // ✨ Send notification to user about payment rejection (non-blocking)
        _adminNotificationService.sendPaymentRejectionNotification(
          userId: int.tryParse(data['user_id']?.toString() ?? '0') ?? 0,
          pembayaranId: int.tryParse(data['pembayaran_id']?.toString() ?? '0') ?? 0,
          namaIuran: data['namaTagihan']?.toString() ?? 'Iuran',
          reason: 'Bukti pembayaran tidak valid atau tidak sesuai',
        ).then((success) {
          if (success) {
            print('✅ Rejection notification sent successfully');
          } else {
            print('⚠️ Rejection notification failed, but rejection succeeded');
          }
        });

        // Show success dialog
        await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Berhasil', style: TextStyle(fontFamily: 'InriaSerif')),
            content: Text(
              result['message'] ?? 'Pembayaran berhasil ditolak',
              style: const TextStyle(fontFamily: 'InriaSerif'),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK', style: TextStyle(fontFamily: 'InriaSerif')),
              ),
            ],
          ),
        );
        
        // Refresh data setelah tolak
        _loadPembayaranData();
      } else {
        // Show error dialog
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Error', style: TextStyle(fontFamily: 'InriaSerif')),
            content: Text(
              result['message'] ?? 'Gagal menolak pembayaran',
              style: const TextStyle(fontFamily: 'InriaSerif'),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK', style: TextStyle(fontFamily: 'InriaSerif')),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      Navigator.of(context).pop(); // Close loading dialog if still open
      
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Error', style: TextStyle(fontFamily: 'InriaSerif')),
          content: Text(
            'Terjadi kesalahan: $e',
            style: const TextStyle(fontFamily: 'InriaSerif'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK', style: TextStyle(fontFamily: 'InriaSerif')),
            ),
          ],
        ),
      );
    }
  }

  // ✅ Filter data berdasarkan search
  void _filterData() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredDataWarga = List.from(_dataWarga);
      } else {
        _filteredDataWarga = _dataWarga.where((item) {
          final namaWarga = (item['namaWarga'] ?? '').toString().toLowerCase();
          final namaTagihan = (item['namaTagihan'] ?? '').toString().toLowerCase();
          return namaWarga.contains(query) || namaTagihan.contains(query);
        }).toList();
      }
    });
  }

  // ✅ NEW: Method untuk menampilkan bukti pembayaran dengan gambar
  void _showBuktiPembayaran(Map<String, dynamic> data) {
    final String? buktiPath = data['bukti_path'];
    final String namaWarga = data['namaWarga'] ?? 'N/A';
    final String namaTagihan = data['namaTagihan'] ?? 'N/A';
    
    // ✅ DEBUG: Print URL yang akan digunakan
    final imageUrl = 'https://unperversive-deonna-illustratively.ngrok-free.dev/storage/$buktiPath';
    print('🖼️ DEBUG: Image URL = $imageUrl');
    print('🖼️ DEBUG: bukti_path = $buktiPath');
    
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: Color(0xFF1976D2),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(12),
                    topRight: Radius.circular(12),
                  ),
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Bukti Pembayaran',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'InriaSerif',
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: const Icon(
                        Icons.close,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                  ],
                ),
              ),
              
              // Content
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Info pembayaran
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Nama Warga: $namaWarga',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'InriaSerif',
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Tagihan: $namaTagihan',
                            style: const TextStyle(
                              fontSize: 14,
                              fontFamily: 'InriaSerif',
                            ),
                          ),
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // Bukti transfer image
                    if (buktiPath != null && buktiPath.isNotEmpty)
                      Container(
                        width: double.infinity,
                        constraints: const BoxConstraints(
                          maxHeight: 400,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey[300]!),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            'https://unperversive-deonna-illustratively.ngrok-free.dev/storage/$buktiPath',
                            fit: BoxFit.contain,
                            headers: {
                              'ngrok-skip-browser-warning': 'true',
                              'User-Agent': 'Flutter-App',
                            },
                            loadingBuilder: (context, child, loadingProgress) {
                              if (loadingProgress == null) return child;
                              return Container(
                                height: 200,
                                child: Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const CircularProgressIndicator(
                                        valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF1976D2)),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'Memuat gambar...',
                                        style: TextStyle(
                                          color: Colors.grey[600],
                                          fontFamily: 'InriaSerif',
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                height: 200,
                                child: Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.broken_image_outlined,
                                        size: 48,
                                        color: Colors.grey[400],
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'Gagal memuat gambar',
                                        style: TextStyle(
                                          color: Colors.grey[600],
                                          fontFamily: 'InriaSerif',
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'File: $buktiPath',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey[500],
                                          fontFamily: 'InriaSerif',
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      )
                    else
                      Container(
                        height: 200,
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey[300]!),
                        ),
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.image_not_supported_outlined,
                                size: 48,
                                color: Colors.grey[400],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Bukti pembayaran\nbelum tersedia',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontFamily: 'InriaSerif',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              
              // Footer
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.grey[600],
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        child: const Text(
                          'Tutup',
                          style: TextStyle(
                            fontSize: 14,
                            fontFamily: 'InriaSerif',
                          ),
                        ),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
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
      drawer: _buildDrawer(context),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            color: Colors.white,
            child: const Text(
              'Cek Pembayaran Warga',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                fontFamily: 'InriaSerif',
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Search Box
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.1),
                    spreadRadius: 1,
                    blurRadius: 3,
                  ),
                ],
              ),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Cari Nama Warga',
                  hintStyle: TextStyle(
                    color: Colors.grey[400],
                    fontFamily: 'InriaSerif',
                  ),
                  prefixIcon: const Icon(Icons.search, color: Colors.grey),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          // List Data dengan Loading/Error States
          Expanded(
            child: _buildDataContent(),
          ),
        ],
      ),
    );
  }

  // ✅ Build content dengan loading/error handling
  Widget _buildDataContent() {
    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF1976D2)),
            ),
            const SizedBox(height: 16),
            Text(
              'Memuat data pembayaran...',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
                fontFamily: 'InriaSerif',
              ),
            ),
          ],
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Colors.red[400],
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.red[600],
                  fontFamily: 'InriaSerif',
                ),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadPembayaranData,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1976D2),
                foregroundColor: Colors.white,
              ),
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      );
    }

    if (_filteredDataWarga.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.inbox_outlined,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              _searchController.text.isEmpty 
                  ? 'Tidak ada pembayaran menunggu validasi'
                  : 'Tidak ada hasil pencarian',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
                fontFamily: 'InriaSerif',
              ),
            ),
            if (_searchController.text.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Pencarian: "${_searchController.text}"',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[500],
                    fontFamily: 'InriaSerif',
                  ),
                ),
              ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadPembayaranData,
      color: const Color(0xFF1976D2),
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _filteredDataWarga.length,
        itemBuilder: (context, index) {
          return _buildCardWarga(_filteredDataWarga[index]);
        },
      ),
    );
  }

  Widget _buildCardWarga(Map<String, dynamic> data) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 5,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildRow('No', data['no']),
          const SizedBox(height: 8),
          _buildRow('Nama Warga', data['namaWarga']),
          const SizedBox(height: 8),
          _buildRow('Nama Tagihan', data['namaTagihan']),
          const SizedBox(height: 8),
          _buildRow('Jenis Iuran', data['jenisIuran']),
          const SizedBox(height: 8),
          _buildRow('Total Tagihan', data['totalTagihan']),
          const SizedBox(height: 8),
          _buildRow('Waktu Pembayaran', data['waktuPembayaran']),
          const SizedBox(height: 8),
          _buildRow('Status Pembayaran', data['statusPembayaran']),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Lihat Bukti',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[700],
                    fontFamily: 'InriaSerif',
                  ),
                ),
              ),
              GestureDetector(
                onTap: () => _showBuktiPembayaran(data),
                child: Icon(
                  Icons.remove_red_eye_outlined,
                  size: 20,
                  color: Colors.grey[700],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // ✅ TOMBOL DENGAN FUNGSI YANG BEKERJA
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () => _tolakPembayaran(data), // ✅ FUNCTION CALL
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  child: const Text(
                    'Tolak',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'InriaSerif',
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => _validasiPembayaran(data), // ✅ FUNCTION CALL
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF42A5F5),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  child: const Text(
                    'Validasi',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'InriaSerif',
                    ),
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
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 5,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontFamily: 'InriaSerif',
              color: Colors.black,
            ),
          ),
        ),
        Expanded(
          flex: 7,
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontFamily: 'InriaSerif',
              color: Colors.black,
            ),
          ),
        ),
      ],
    );
  }

  /// 🔹 MENU DIBUAT PERSIS SEPERTI `AdminDashboard`
  Widget _buildMenuItem(BuildContext context,
      {required IconData icon,
      required String text,
      bool selected = false,
      VoidCallback? onTap}) {
    return Container(
      color: selected ? Colors.blue.shade100 : Colors.white,
      child: ListTile(
        leading: Icon(icon, color: Colors.black87),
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
                    Image.asset('assets/images/logo.png', height: 100),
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
                                builder: (context) => const AdminDashboard()),
                          );
                        }),
                    _buildMenuItem(context,
                        icon: Icons.check_circle_outline,
                        text: 'Cek Bayar',
                        selected: true,
                        onTap: () {
                          Navigator.pop(context);
                        }),
                    _buildMenuItem(context,
                        icon: Icons.edit,
                        text: 'Atur Iuran',
                        selected: false,
                        onTap: () {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                                builder: (context) =>
                                     ManajemenIuranPage()),
                          );
                        }),
                    _buildMenuItem(context,
                        icon: Icons.receipt_long_outlined,
                        text: 'Laporan Keuangan',
                        selected: false,
                        onTap: () {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                                builder: (context) =>
                                    const KeuanganPengurusScreen()),
                          );
                        }),
                    _buildMenuItem(context,
                        icon: Icons.visibility_outlined,
                        text: 'Pantau Iuran',
                        selected: false,
                        onTap: () {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                                builder: (context) =>
                                    const PemantauanIuran()),
                          );
                        }),
                    _buildMenuItem(context,
                        icon: Icons.campaign_outlined,
                        text: 'Atur Pengumuman',
                        selected: false,
                        onTap: () {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                                builder: (context) =>
                                    const KelolaPengumumanPage()),
                          );
                        }),
                    _buildMenuItem(context,
                        icon: Icons.apartment,
                        text: 'Manajemen Warga',
                        selected: false,
                        onTap: () {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                                builder: (context) =>
                                    const ManajemenRumahPage()),
                          );
                        }),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ✅ Beautiful loading dialog untuk validasi/tolak
  void _showBeautifulLoadingDialog({
    required String title,
    required String message,
    required Color primaryColor,
    required IconData icon,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        elevation: 16,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                primaryColor.withOpacity(0.05),
                Colors.white,
                primaryColor.withOpacity(0.05),
              ],
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ✨ Animated icon with pulse effect
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: primaryColor.withOpacity(0.1),
                  border: Border.all(color: primaryColor.withOpacity(0.3), width: 2),
                ),
                child: Icon(
                  icon,
                  size: 40,
                  color: primaryColor,
                ),
              ),
              const SizedBox(height: 24),
              
              // ✨ Custom loading animation
              Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 50,
                    height: 50,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
                    ),
                  ),
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: primaryColor.withOpacity(0.1),
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 24),
              
              // ✨ Title dengan style yang indah
              Text(
                title,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                  fontFamily: 'InriaSerif',
                ),
                textAlign: TextAlign.center,
              ),
              
              const SizedBox(height: 8),
              
              // ✨ Message dengan style yang soft
              Text(
                message,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                  fontFamily: 'InriaSerif',
                ),
                textAlign: TextAlign.center,
              ),
              
              const SizedBox(height: 16),
              
              // ✨ Animated progress dots
              _AnimatedProgressDots(color: primaryColor),
            ],
          ),
        ),
      ),
    );
  }
}

// ✨ Widget untuk animated progress dots
class _AnimatedProgressDots extends StatefulWidget {
  final Color color;
  
  const _AnimatedProgressDots({Key? key, required this.color}) : super(key: key);

  @override
  _AnimatedProgressDotsState createState() => _AnimatedProgressDotsState();
}

class _AnimatedProgressDotsState extends State<_AnimatedProgressDots>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  
  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _animationController.repeat();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(3, (index) {
            double animationValue = (_animationController.value - (index * 0.2)).clamp(0.0, 1.0);
            double scale = (1.0 + (animationValue * 0.5)).clamp(0.5, 1.5);
            double opacity = (1.0 - animationValue * 0.5).clamp(0.3, 1.0);
            
            return Transform.scale(
              scale: scale,
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.color.withOpacity(opacity),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}