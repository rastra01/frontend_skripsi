import 'package:flutter/material.dart';
import 'package:citrapay/page/tampilan_warga.dart';
import 'package:citrapay/page/laporan_keuangan.dart';
import 'package:image_picker/image_picker.dart';
import 'package:citrapay/services/pembayaran_api_service.dart';
import 'package:citrapay/services/user_session.dart';
import 'package:citrapay/services/admin_notification_service.dart'; // ✨ Import notification service
import 'dart:io';

class PembayaranIuranPage extends StatefulWidget {
  @override
  _PembayaranIuranPageState createState() => _PembayaranIuranPageState();
}

class _PembayaranIuranPageState extends State<PembayaranIuranPage> {
  String selectedJenisIuran = 'Iuran tetap';
  String? selectedTagihanId;
  TextEditingController namaIuranController = TextEditingController();
  TextEditingController bulanController = TextEditingController();
  TextEditingController totalTagihanController = TextEditingController();
  XFile? buktiImage;
  final ImagePicker _picker = ImagePicker();
  final UserSession _userSession = UserSession();
  final AdminNotificationService _adminNotificationService = AdminNotificationService(); // ✨ Add notification service
  bool _isUploading = false;
  List<Map<String, dynamic>> _tagihanList = [];
  bool _isLoadingTagihan = false;
  String? _currentUserId;
  Set<String> _processedTagihanIds = {}; // Track paid tagihan to prevent re-showing

  @override
  void initState() {
    super.initState();
    _loadTagihanBelumBayar();
  }

  // ✅ FIXED METHOD: Load tagihan yang belum dibayar (HANYA status "Belum Bayar")
  Future<void> _loadTagihanBelumBayar() async {
    setState(() {
      _isLoadingTagihan = true;
    });

    try {
      // ✅ Get user ID from session instead of hardcode
      _currentUserId = await _userSession.getUserId();
      
      if (_currentUserId == null) {
        // If no user session, redirect to login
        Navigator.pushReplacementNamed(context, '/');
        return;
      }
      
      print('🔍 Loading tagihan for user ID: $_currentUserId');
      final rawTagihan = await PembayaranApiService.getTagihanPending(userId: _currentUserId!);
      
      // ✅ CRITICAL FIX: Filter out tagihan with status "Menunggu Konfirmasi" or "Lunas"
      // Only show cards for tagihan with status "Belum Bayar"
      final visibleTagihan = rawTagihan.where((item) {
        final status = (item['status'] ?? '').toString().toLowerCase().trim();
        print('🔍 Checking tagihan ${item['tagihan_id'] ?? item['id']}: status = "$status"');
        
        // ✅ Keep only items that are clearly 'belum bayar'
        final isVisible = status == 'belum bayar' || status == 'belum_bayar' || status == 'belum_lunas' || 
                         (status.isEmpty && (item['status'] == null || item['status'].toString().isEmpty));
        
        if (!isVisible) {
          print('   ❌ Hiding tagihan (status: $status)');
        } else {
          print('   ✅ Showing tagihan (status: $status)');
        }
        
        return isVisible;
      }).toList();
      
      // ✅ Debug: Show what server returned vs what we'll display
      print('📡 Server returned ${rawTagihan.length} tagihan, showing ${visibleTagihan.length} after status filtering');
      
      // ✅ Apply processed tagihan filter (prevent re-showing paid items in same session)
      final filteredTagihan = _filterProcessedTagihan(visibleTagihan);
      
      // ✅ Debug: Show processed tagihan IDs
      print('🚫 Currently processed tagihan IDs: $_processedTagihanIds');
      
      setState(() {
        _tagihanList = filteredTagihan;
      });
      
      print('📋 Final result: displaying ${filteredTagihan.length} tagihan cards');
      
    } catch (e) {
      print('Error loading tagihan: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memuat tagihan: ${PembayaranApiService.getErrorMessage(e)}'),
          backgroundColor: Colors.orange,
        ),
      );
    } finally {
      setState(() {
        _isLoadingTagihan = false;
      });
    }
  }

  // Method untuk mengirim data pembayaran (Firebase atau Laravel Storage)
  Future<void> _submitPayment() async {
    // Validasi input
    if (namaIuranController.text.isEmpty ||
        bulanController.text.isEmpty ||
        totalTagihanController.text.isEmpty ||
        buktiImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Semua field harus diisi dan bukti transfer harus diupload'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    try {
      setState(() {
        _isUploading = true;
      });

      // Konversi file gambar
      final imageFile = File(buktiImage!.path);
      
      // ✅ Get current user ID from session
      if (_currentUserId == null) {
        _currentUserId = await _userSession.getUserId();
      }
      
      if (_currentUserId == null) {
        throw Exception('User tidak login. Silakan login ulang.');
      }

      // Submit pembayaran ke Laravel Backend (MySQL + File Storage)
      print('📤 Menggunakan Unified PembayaranApiService...');
      final result = await PembayaranApiService.submitPembayaranWithFile(
        buktiImage: imageFile,
        userId: _currentUserId!, // ✅ Use session user ID
        namaIuran: namaIuranController.text.trim(),
        jenisIuran: selectedJenisIuran,
        bulan: bulanController.text.trim(),
        totalTagihan: double.tryParse(totalTagihanController.text.trim()) ?? 0,
      );

      if (result['success'] == true) {
        // ✨ Send notification about pending payment (non-blocking)
        if (result['pembayaran_id'] != null) {
          _adminNotificationService.sendPaymentPendingNotification(
            userId: int.tryParse(_currentUserId!) ?? 0,
            pembayaranId: int.tryParse(result['pembayaran_id'].toString()) ?? 0,
            namaIuran: namaIuranController.text.trim(),
          ).then((success) {
            if (success) {
              print('✅ Pending notification sent successfully');
            } else {
              print('⚠️ Pending notification failed, but payment submission succeeded');
            }
          });
        }

        // Success
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? 'Pembayaran berhasil dikirim!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 3),
          ),
        );

        // Show success info
        print('✅ Pembayaran berhasil disubmit');
        if (result['file_url'] != null) {
          print('🔗 Bukti URL: ${result['file_url']}');
        }

        // ✅ QUADRUPLE ACTION: Complete payment process with database update
        final removedTagihanId = selectedTagihanId; // Save before reset
        
        print('🗑️ Step 1: Immediately removing tagihan card with ID: $removedTagihanId');
        print('📋 Before removal: ${_tagihanList.length} items in list');
        _removeTagihanFromList(removedTagihanId);
        print('📋 After removal: ${_tagihanList.length} items in list');
        
        print('🚫 Step 2: Marking tagihan as processed to prevent re-appearance');
        _markTagihanAsProcessed(removedTagihanId);
        
        // ✅ Step 3: Update tagihan status in database (handle multiple IDs)
        if (removedTagihanId != null) {
          print('🔄 Step 3: Updating tagihan status in database...');
          
          // Handle comma-separated IDs for grouped tagihan
          final tagihanIds = removedTagihanId.split(',').map((id) => id.trim()).where((id) => id.isNotEmpty).toList();
          
          for (String tagihanId in tagihanIds) {
            try {
              final updateResult = await PembayaranApiService.updateTagihanStatus(
                tagihanId: tagihanId,
                status: 'menunggu_konfirmasi',
              );
              
              if (updateResult['success'] == true) {
                print('✅ Tagihan $tagihanId status successfully updated to "menunggu_konfirmasi"');
              } else {
                print('⚠️ Failed to update tagihan $tagihanId status: ${updateResult['message']}');
              }
            } catch (e) {
              print('❌ Error updating tagihan $tagihanId status: $e');
            }
          }
        }
        
        print('🔄 Step 4: Resetting form');
        _resetForm();
        
        // ✅ SUCCESS FEEDBACK: Show additional success info
        if (_tagihanList.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('🎉 Semua tagihan sudah dibayar!'),
              backgroundColor: Colors.blue,
              duration: Duration(seconds: 2),
            ),
          );
        } else {
          print('📋 Remaining tagihan: ${_tagihanList.length} items');
        }
      } else {
        // Error
        throw Exception(result['message'] ?? 'Gagal mengirim pembayaran');
      }
    } catch (e) {
      print('❌ Payment error: $e');
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Terjadi kesalahan: ${e.toString()}'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 5),
        ),
      );
    } finally {
      setState(() {
        _isUploading = false;
      });
    }
  }

  // Helper method untuk konversi angka bulan ke nama bulan
  String _getMonthName(dynamic month) {
    const monthNames = {
      1: 'Januari',
      2: 'Februari', 
      3: 'Maret',
      4: 'April',
      5: 'Mei',
      6: 'Juni',
      7: 'Juli',
      8: 'Agustus',
      9: 'September',
      10: 'Oktober',
      11: 'November',
      12: 'Desember',
    };

    // Jika input adalah string angka, convert ke int
    if (month is String) {
      final monthNumber = int.tryParse(month);
      if (monthNumber != null) {
        return monthNames[monthNumber] ?? month;
      }
      
      // Jika sudah nama bulan, kembalikan apa adanya
      return month;
    }
    
    // Jika input adalah int
    if (month is int) {
      return monthNames[month] ?? month.toString();
    }
    
    return month?.toString() ?? '';
  }

  // Method untuk build field bulan dengan auto-conversion
  Widget _buildBulanField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Bulan',
          style: TextStyle(
            fontFamily: 'InriaSerif',
            fontSize: 16,
          ),
        ),
        SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey),
            color: Colors.white,
          ),
          child: TextField(
            controller: bulanController,
            style: TextStyle(
              fontFamily: 'InriaSerif',
              fontSize: 14,
            ),
            onChanged: (value) {
              // Auto-convert jika user input angka 1-12
              final cleanValue = value.trim();
              final monthNumber = int.tryParse(cleanValue);
              
              if (monthNumber != null && monthNumber >= 1 && monthNumber <= 12) {
                // Delay untuk menghindari konflik dengan setText
                Future.delayed(Duration(milliseconds: 100), () {
                  final monthName = _getMonthName(monthNumber);
                  if (bulanController.text != monthName) {
                    bulanController.text = monthName;
                    bulanController.selection = TextSelection.fromPosition(
                      TextPosition(offset: monthName.length),
                    );
                  }
                });
              }
            },
            decoration: InputDecoration(
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              hintText: 'Ketik angka (1-12) atau nama bulan',
              hintStyle: TextStyle(
                fontFamily: 'InriaSerif',
                color: Colors.grey[400],
                fontSize: 12,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // Method untuk memilih tagihan dan auto-fill form
  void _selectTagihan(Map<String, dynamic> tagihan) {
    setState(() {
      // Simpan ID tagihan yang dipilih - try both fields
      final tagihanId = tagihan['tagihan_id']?.toString() ?? tagihan['id']?.toString();
      selectedTagihanId = tagihanId;
      
      print('📌 Selected tagihan ID: $selectedTagihanId');
      print('📊 Tagihan data: ${tagihan.keys.toList()}'); // Show available fields
      
      namaIuranController.text = tagihan['nama_iuran'] ?? '';
      
      // Format bulan dari angka ke nama bulan
      final bulan = tagihan['bulan']?.toString() ?? '';
      final tahun = tagihan['tahun']?.toString() ?? '';
      final monthName = _getMonthName(bulan);
      
      bulanController.text = '$monthName $tahun';
      totalTagihanController.text = tagihan['jumlah']?.toString() ?? '';
      selectedJenisIuran = tagihan['jenis_iuran'] ?? 'Iuran tetap';
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Tagihan "${tagihan['nama_iuran']}" dipilih (ID: $selectedTagihanId)'),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 2),
      ),
    );
  }

  // Method untuk reset form
  void _resetForm() {
    setState(() {
      selectedTagihanId = null;
      namaIuranController.clear();
      bulanController.clear();
      totalTagihanController.clear();
      buktiImage = null;
      selectedJenisIuran = 'Iuran tetap';
    });
  }

  // ✅ Method untuk menghilangkan tagihan yang sudah dibayar dari daftar (support comma-separated IDs)
  void _removeTagihanFromList(String? tagihanId) {
    if (tagihanId == null) {
      print('❌ Cannot remove tagihan: tagihanId is null');
      return;
    }
    
    print('🔍 Looking for tagihan to remove with ID: $tagihanId');
    print('📋 Current list has ${_tagihanList.length} items');
    
    // Handle comma-separated IDs for grouped tagihan
    final idsToRemove = tagihanId.split(',').map((id) => id.trim()).where((id) => id.isNotEmpty).toList();
    print('🎯 IDs to remove: $idsToRemove');
    
    // Debug: Print all tagihan IDs
    for (int i = 0; i < _tagihanList.length; i++) {
      final item = _tagihanList[i];
      print('   [$i] tagihan_id: ${item['tagihan_id']}, id: ${item['id']}');
    }
    
    final originalLength = _tagihanList.length;
    
    setState(() {
      _tagihanList.removeWhere((tagihan) {
        final currentId1 = tagihan['tagihan_id']?.toString() ?? '';
        final currentId2 = tagihan['id']?.toString() ?? '';
        
        // Check if current tagihan ID matches any of the IDs to remove
        final shouldRemove = idsToRemove.contains(currentId1) || idsToRemove.contains(currentId2);
        
        if (shouldRemove) {
          print('✅ Found match: tagihan_id=${tagihan['tagihan_id']}, id=${tagihan['id']}');
        }
        
        return shouldRemove;
      });
    });
    
    final newLength = _tagihanList.length;
    final removed = originalLength - newLength;
    
    print('🗑️ Removed $removed item(s). Remaining: $newLength items');
  }

  // ✅ Method untuk menandai tagihan sebagai sudah diproses (prevent re-showing)
  void _markTagihanAsProcessed(String? tagihanId) {
    if (tagihanId != null) {
      _processedTagihanIds.add(tagihanId);
      print('✅ Marked tagihan $tagihanId as processed');
    }
  }

  // ✅ Method untuk filter tagihan yang sudah diproses
  List<Map<String, dynamic>> _filterProcessedTagihan(List<Map<String, dynamic>> tagihan) {
    return tagihan.where((item) {
      final itemId = item['tagihan_id']?.toString() ?? item['id']?.toString();
      return itemId == null || !_processedTagihanIds.contains(itemId);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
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
                              builder: (context) => PelaporanKeuanganScreen(),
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
      ),
      appBar: AppBar(
        backgroundColor: Color(0xFF4A8AE8),
        elevation: 0,
        leading: Builder(
          builder: (context) => IconButton(
            icon: Icon(Icons.menu, color: Colors.white, size: 24),
            onPressed: () {
              Scaffold.of(context).openDrawer();
            },
          ),
        ),
        actions: [
          Icon(
            Icons.notifications_outlined,
            color: Colors.white,
            size: 24,
          ),
          SizedBox(width: 16),
          Icon(
            Icons.person_outline,
            color: Colors.white,
            size: 24,
          ),
          SizedBox(width: 16),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Title
              Text(
                'Pembayaran iuran',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: Colors.black,
                  fontFamily: 'InriaSerif',
                ),
              ),
              SizedBox(height: 20),

              // Info Card
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Color(0xFF7BB3F0),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tata cara pembayaran',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                        fontFamily: 'InriaSerif',
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      '1. Pilih tagihan yang ingin dibayar (hanya yang belum bayar)\n2. Nama iuran otomatis terisi\n3. Nama bulan otomatis terisi\n4. Total tagihan otomatis terisi \n5. Kirim bukti transfer\n\n⚠️ Tagihan yang sudah menunggu konfirmasi tidak akan muncul lagi',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white,
                        height: 1.5,
                        fontFamily: 'InriaSerif',
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 32),

              // ✅ IMPROVED: Tagihan yang Tersedia (hanya status "Belum Bayar")
              if (_tagihanList.isNotEmpty) ...[
                Text(
                  'Pilih Tagihan yang Ingin Dibayar (Status: Belum Bayar)',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: Colors.black,
                    fontFamily: 'InriaSerif',
                  ),
                ),
                SizedBox(height: 12),
                Container(
                  height: 120,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _tagihanList.length,
                    itemBuilder: (context, index) {
                      final tagihan = _tagihanList[index];
                      final isSelected = selectedTagihanId != null && 
                        (tagihan['tagihan_id']?.toString() == selectedTagihanId ||
                         tagihan['id']?.toString() == selectedTagihanId);
                      
                      return Container(
                        width: 200,
                        height: 155, // 🔧 FIX: Reduce height dari 160 ke 155 untuk prevent 2px overflow
                        margin: EdgeInsets.only(right: 12),
                        padding: EdgeInsets.all(8), // 🔧 FIX: Reduce padding dari 10 ke 8
                        decoration: BoxDecoration(
                          color: isSelected ? Colors.green.shade50 : Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isSelected ? Colors.green.shade300 : Colors.blue.shade200,
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min, // 🔧 FIX: Use minimum space
                          children: [
                            Text(
                              tagihan['nama_iuran'] ?? 'N/A',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                fontFamily: 'InriaSerif',
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            SizedBox(height: 2), // 🔧 FIX: Reduce spacing dari 3 ke 2
                            Text(
                               'Tagihan: ${_getMonthName(tagihan['bulan'])} ${tagihan['tahun']}',// 🔧 FIX: Use periode if available
                              style: TextStyle(
                                fontSize: 10, // 🔧 FIX: Reduce font size dari 11 ke 10
                                color: Colors.grey[600],
                                fontFamily: 'InriaSerif',
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            SizedBox(height: 2), // 🔧 FIX: Reduce spacing dari 3 ke 2
                            Text(
                              'Rp ${tagihan['jumlah']}',
                              style: TextStyle(
                                fontSize: 12, // 🔧 FIX: Reduce font size dari 13 ke 12
                                fontWeight: FontWeight.w600,
                                color: Colors.blue[700],
                                fontFamily: 'InriaSerif',
                              ),
                            ),
                            SizedBox(height: 1),
                            // ✅ Show status for debugging
                            Text(
                              'Status: ${tagihan['status'] ?? 'N/A'}',
                              style: TextStyle(
                                fontSize: 8, // 🔧 FIX: Reduce font size dari 9 ke 8
                                color: Colors.grey[500],
                                fontFamily: 'InriaSerif',
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Expanded( // 🔧 FIX: Use Expanded instead of Spacer untuk better control
                              child: SizedBox(height: 4), // 🔧 FIX: Reduce spacing dari 8 ke 4
                            ),
                            // 🔧 FIX: Ultra compact button design untuk prevent overflow
                            Container(
                              width: double.infinity,
                              height: 24, // 🔧 FIX: Reduce height dari 26 ke 24
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: isSelected ? Colors.green.shade600 : Color(0xFF4A8AE8),
                                  padding: EdgeInsets.symmetric(horizontal: 2, vertical: 1), // 🔧 FIX: Ultra minimal padding
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(3), // 🔧 FIX: Smaller radius
                                  ),
                                  minimumSize: Size.zero, // 🔧 FIX: Remove default minimumSize
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap, // 🔧 FIX: Shrink tap target
                                ),
                                onPressed: isSelected ? null : () => _selectTagihan(tagihan),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.min, // 🔧 FIX: Use minimum size
                                  children: [
                                    if (isSelected) ...[
                                      Icon(Icons.check, size: 8, color: Colors.white), // 🔧 FIX: Smaller icon dari 10 ke 8
                                      SizedBox(width: 2), // 🔧 FIX: Reduce spacing dari 3 ke 2
                                    ],
                                    Flexible( // 🔧 FIX: Wrap text in Flexible
                                      child: Text(
                                        isSelected ? 'Dipilih' : 'Pilih',
                                        style: TextStyle(
                                          fontSize: 10, // 🔧 FIX: Reduce font size dari 11 ke 10
                                          color: Colors.white,
                                          fontFamily: 'InriaSerif',
                                          height: 1.0, // 🔧 FIX: Reduce line height
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                SizedBox(height: 24),
              ] else if (_isLoadingTagihan) ...[
                Center(
                  child: Column(
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 8),
                      Text(
                        'Memuat tagihan...',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                          fontFamily: 'InriaSerif',
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 24),
              ] else ...[
                // ✅ NO TAGIHAN AVAILABLE: Show empty state
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.green.shade200),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.check_circle_outline,
                        size: 48,
                        color: Colors.green.shade600,
                      ),
                      SizedBox(height: 8),
                      Text(
                        '🎉 Selamat!',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.green.shade700,
                          fontFamily: 'InriaSerif',
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Semua tagihan Anda sudah dibayar atau sedang menunggu konfirmasi.\n\nTagihan yang sudah di-submit tidak akan muncul di sini.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.green.shade600,
                          fontFamily: 'InriaSerif',
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 24),
              ],

              // Form Fields
              buildTextField('Nama Iuran', namaIuranController),
              SizedBox(height: 16),
              _buildBulanField(),
              SizedBox(height: 16),
              buildTextField('Total Tagihan', totalTagihanController),
              SizedBox(height: 16),

              // Upload Bukti Transfer
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Upload Bukti Transfer',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.black,
                      fontFamily: 'InriaSerif',
                    ),
                  ),
                  SizedBox(height: 8),
                  GestureDetector(
                    onTap: () async {
                      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
                      if (image != null) {
                        setState(() {
                          buktiImage = image;
                        });
                      }
                    },
                    child: Container(
                      width: double.infinity,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Color(0xFFE8E8E8),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Row(
                        children: [
                          Container(
                            height: 40,
                            padding: EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: Color(0xFFD0D0D0),
                              borderRadius: BorderRadius.only(
                                topLeft: Radius.circular(4),
                                bottomLeft: Radius.circular(4),
                              ),
                            ),
                            child: Center(
                              child: Text(
                                'Pilih gambar',
                                style: TextStyle(
                                  color: Colors.black54,
                                  fontSize: 12,
                                  fontFamily: 'InriaSerif',
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Container(
                              padding: EdgeInsets.symmetric(horizontal: 8),
                              child: Text(
                                buktiImage?.name ?? '',
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 12,
                                  fontFamily: 'InriaSerif',
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 40),

              // Kirim Button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _isUploading ? null : _submitPayment,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color(0xFF4A8AE8),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  child: _isUploading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Text(
                          'Kirim',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            fontFamily: 'InriaSerif',
                          ),
                        ),
                ),
              ),
              SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildTextField(String label, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.black,
            fontFamily: 'InriaSerif',
          ),
        ),
        SizedBox(height: 6),
        Container(
          height: 40,
          child: TextField(
            controller: controller,
            decoration: InputDecoration(
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(4),
                borderSide: BorderSide(color: Color(0xFFE0E0E0), width: 1),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(4),
                borderSide: BorderSide(color: Color(0xFFE0E0E0), width: 1),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(4),
                borderSide: BorderSide(color: Color(0xFF4A8AE8), width: 1),
              ),
              filled: true,
              fillColor: Colors.white,
              isDense: true,
            ),
            style: TextStyle(
              fontSize: 13,
              color: Colors.black,
              fontFamily: 'InriaSerif',
            ),
          ),
        ),
      ],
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

  @override
  void dispose() {
    namaIuranController.dispose();
    bulanController.dispose();
    totalTagihanController.dispose();
    super.dispose();
  }
}