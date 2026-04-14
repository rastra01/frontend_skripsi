import 'package:flutter/material.dart';
import 'package:citrapay/services/tagihan_api_service.dart';
import 'package:citrapay/services/pembayaran_api_service.dart';

class DetailTagihanBelumLunasPage extends StatefulWidget {
  final int userId; // ID user yang login
  const DetailTagihanBelumLunasPage({super.key, required this.userId});

  @override
  State<DetailTagihanBelumLunasPage> createState() => _DetailTagihanBelumLunasPageState();
}

class _DetailTagihanBelumLunasPageState extends State<DetailTagihanBelumLunasPage> {
  final TagihanApiService _apiService = TagihanApiService();
  
  // ✅ State management untuk data
  List<Map<String, dynamic>> _tagihanList = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  // ✅ Method untuk load data
  Future<void> _loadData() async {
    if (!mounted) return;
    
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      print('🚀 DetailIuran1 - Loading data for user ${widget.userId}');
      
      Set<Map<String, dynamic>> combinedResults = {};
      
      // 1. Get data from TagihanApiService (endpoint /tagihan/pending)
      try {
        final tagihanResult = await _apiService.fetchTagihanBelumLunas(widget.userId);
        print('✅ TagihanApiService returned: ${tagihanResult.length} items');
        for (var item in tagihanResult) {
          print('   📋 TagihanApi: ${item["nama_iuran"]} - Status: "${item["status"]}"');
          combinedResults.add(item);
        }
      } catch (e) {
        print('❌ TagihanApiService failed: $e');
      }
      
      // 2. Get data from PembayaranApiService - "Menunggu Konfirmasi" ONLY 
      try {
        final menungguResult = await PembayaranApiService.getTagihanMenungguKonfirmasi(userId: widget.userId.toString());
        print('🟡 PembayaranApiService (Menunggu Konfirmasi) returned: ${menungguResult.length} items');
        for (var item in menungguResult) {
          print('   📋 MenungguApi: ${item["nama_iuran"]} - Status: "${item["status"]}"');
          combinedResults.add({...item, 'data_source': 'menunggu_konfirmasi'});
        }
      } catch (e) {
        print('❌ PembayaranApiService (Menunggu Konfirmasi) failed: $e');
      }
      
      if (mounted) {
        setState(() {
          _tagihanList = combinedResults.toList();
          _isLoading = false;
        });
        print('🎯 DetailIuran1 - Loaded ${_tagihanList.length} items');
      }
    } catch (e) {
      print('❌ Error loading data: $e');
      if (mounted) {
        setState(() {
          _errorMessage = 'Gagal memuat tagihan: $e';
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    print('🏗️ DetailIuran1.dart - build() called for user ${widget.userId}');

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF1976D2),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _loadData,
            tooltip: 'Refresh data',
          ),
          IconButton(
            icon: const Icon(Icons.notifications_none, color: Colors.white),
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.person_outline, color: Colors.white),
            onPressed: () {},
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Detail Tagihan Belum Lunas',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                fontFamily: 'InriaSerif',
                color: Color.fromARGB(255, 0, 0, 0),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _errorMessage != null
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(_errorMessage!),
                              const SizedBox(height: 16),
                              ElevatedButton(
                                onPressed: _loadData,
                                child: const Text('Coba Lagi'),
                              ),
                            ],
                          ),
                        )
                      : _tagihanList.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: const [
                                  Icon(Icons.check_circle, size: 64, color: Colors.green),
                                  SizedBox(height: 16),
                                  Text(
                                    'Tidak ada tagihan yang belum dibayar',
                                    style: TextStyle(fontFamily: 'InriaSerif'),
                                  ),
                                ],
                              ),
                            )
                          : RefreshIndicator(
                              onRefresh: _loadData,
                              child: ListView.builder(
                                itemCount: _tagihanList.length,
                                itemBuilder: (context, index) {
                                  final item = _tagihanList[index];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildRow("No", "${index + 1}"),
                              _buildRow("Nama Tagihan", item['nama_iuran'] ?? item['nama'] ?? "-"),
                              _buildRow("Jenis Iuran", item['jenis_iuran'] ?? item['jenis'] ?? "-"),
                              // 💰 Backend sends 'jumlah' as primary field
                              _buildRow("Total Tagihan", _getFormattedCurrency(item, ['jumlah', 'nominal', 'total', 'amount'])),
                              // 📅 Backend sends 'tanggal_jatuh_tempo' as primary field
                              _buildRow("Tenggat Pembayaran", _getFieldValue(item, ['tanggal_jatuh_tempo', 'periode', 'waktu', 'created_at'], '-')),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    "Status Pembayaran",
                                    style: TextStyle(fontFamily: 'InriaSerif'),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: _getStatusColor(item['status'] ?? "Belum Lunas"),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      item['status'] ?? "Belum Lunas",
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontFamily: 'InriaSerif',
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
            ),
          ],
        ),
      ),
    );
  }

  // Method untuk menentukan warna status
  Color _getStatusColor(String status) {
    print('Status diterima: "$status"'); // Debug print untuk cek status yang diterima
    final statusLower = status.toLowerCase().trim();
    
    if (statusLower.contains('belum') || statusLower.contains('lunas') || statusLower == 'belum lunas') {
      return Colors.red.shade400;
    } else if (statusLower.contains('menunggu') || statusLower.contains('konfirmasi') || statusLower == 'menunggu konfirmasi') {
      return Colors.orange.shade400;
    } else if (statusLower.contains('sudah') || statusLower.contains('bayar') || statusLower == 'sudah bayar' || statusLower == 'lunas') {
      return Colors.green.shade400;
    } else {
      print('Status tidak dikenali: "$status"'); // Debug untuk status yang tidak dikenali
      return Colors.grey.shade400;
    }
  }

  // Helper method untuk get field value dengan fallback
  String _getFieldValue(Map<String, dynamic> item, List<String> fieldNames, [String defaultValue = '-']) {
    for (String fieldName in fieldNames) {
      final value = item[fieldName];
      if (value != null && value.toString().isNotEmpty && value.toString() != 'null') {
        return value.toString();
      }
    }
    return defaultValue;
  }

  // Helper method khusus untuk format currency dengan Rp
  String _getFormattedCurrency(Map<String, dynamic> item, List<String> fieldNames, [String defaultValue = '-']) {
    for (String fieldName in fieldNames) {
      final value = item[fieldName];
      if (value != null && value.toString().isNotEmpty && value.toString() != 'null') {
        String valueStr = value.toString();
        // Remove existing "Rp" or "Rp." prefix if any
        valueStr = valueStr.replaceAll(RegExp(r'^(Rp\.?\s*)'), '');
        // Remove any non-digit characters except dots and commas
        valueStr = valueStr.replaceAll(RegExp(r'[^\d.,]'), '');
        
        // If it's already formatted with Rp, return as is
        if (value.toString().startsWith('Rp')) {
          return value.toString();
        }
        
        // If it's a number, format it properly
        final number = double.tryParse(valueStr.replaceAll(',', '').replaceAll('.', ''));
        if (number != null) {
          return 'Rp ${_formatNumber(number.toInt())}';
        }
        
        // If not a number but has value, add Rp prefix
        return 'Rp $valueStr';
      }
    }
    return defaultValue;
  }

  // Helper method untuk format number dengan separator
  String _formatNumber(int number) {
    return number.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), 
      (Match m) => '${m[1]}.'
    );
  }

  // Widget untuk menampilkan baris data
  Widget _buildRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontFamily: 'InriaSerif')),
          Text(value, style: const TextStyle(fontFamily: 'InriaSerif')),
        ],
      ),
    );
  }
}
