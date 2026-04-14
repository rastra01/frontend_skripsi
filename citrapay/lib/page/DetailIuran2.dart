import 'package:flutter/material.dart';
import 'package:citrapay/services/tagihan_api_service.dart';

class TagihanDibayarPage extends StatefulWidget {
  final int userId; // ID user yang login
  const TagihanDibayarPage({super.key, required this.userId});

  @override
  State<TagihanDibayarPage> createState() => _TagihanDibayarPageState();
}

class _TagihanDibayarPageState extends State<TagihanDibayarPage> {
  final TagihanApiService _apiService = TagihanApiService();

  @override
  Widget build(BuildContext context) {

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
              'Tagihan Sudah Dibayar',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                fontFamily: 'InriaSerif',
                color: Color.fromARGB(255, 0, 0, 0),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: _apiService.fetchTagihanSudahBayar(widget.userId),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  } else if (snapshot.hasError) {
                    return Center(
                      child: Text('Error: ${snapshot.error}'),
                    );
                  } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return const Center(
                      child: Text('Tidak ada tagihan yang sudah dibayar'),
                    );
                  }

                  final tagihanList = snapshot.data!;
                  
                  // 🐛 DEBUG: Log data structure untuk troubleshooting
                  print('🔍 DetailIuran2 - Total tagihan diterima: ${tagihanList.length}');
                  for (var i = 0; i < tagihanList.length && i < 3; i++) { // Log max 3 items
                    final item = tagihanList[i];
                    print('   📋 Item $i keys: ${item.keys.toList()}');
                    print('   💰 Available amount fields: total="${item['total']}", jumlah="${item['jumlah']}", nominal="${item['nominal']}"');
                  }
                  
                  return ListView.builder(
                    itemCount: tagihanList.length,
                    itemBuilder: (context, index) {
                      final item = tagihanList[index];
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
                        _buildRow("Nama Tagihan", item['nama_iuran']?.toString() ?? item['nama']?.toString() ?? 'N/A'),
                        _buildRow("Jenis Iuran", item['jenis_iuran']?.toString() ?? item['jenis']?.toString() ?? 'N/A'),
                        // 🔧 FIX: Try multiple field names for total amount
                        _buildRow("Total Tagihan", _getAmountValue(item)),
                        _buildRow("Waktu Pembayaran", item['tanggal_lunas']?.toString() ?? item['waktu']?.toString() ?? item['created_at']?.toString() ?? 'N/A'),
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
                                color: _getStatusColor(item['status']?.toString() ?? ''),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                item['status']?.toString() ?? 'N/A',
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
              );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 🔧 Helper method untuk mendapatkan nilai amount dengan fallback
  String _getAmountValue(Map<String, dynamic> item) {
    // Try multiple field names that might contain the amount (jumlah is primary from backend)
    final possibleFields = ['jumlah', 'nominal', 'total', 'amount', 'total_tagihan'];
    
    for (String field in possibleFields) {
      final value = item[field];
      if (value != null && value.toString().isNotEmpty && value.toString() != 'null') {
        // Format as currency if it's a number
        final amount = value.toString();
        if (amount.contains('Rp')) {
          return amount; // Already formatted
        } else {
          return 'Rp ${amount}'; // Add Rp prefix
        }
      }
    }
    
    // If no amount found, show "Tidak tersedia"
    print('⚠️ No amount found for item: ${item.keys.toList()}');
    return 'Tidak tersedia';
  }

  // Method untuk mendapatkan warna berdasarkan status
  Color _getStatusColor(String status) {
    print("Status received in _getStatusColor: '$status'"); // Debug print
    String normalizedStatus = status.toLowerCase().trim();
    
    if (normalizedStatus.contains('sudah') && normalizedStatus.contains('bayar')) {
      return const Color(0xFF64B5F6); // Biru untuk sudah bayar
    } else if (normalizedStatus.contains('lunas')) {
      return const Color(0xFF64B5F6); // Biru untuk lunas
    } else if (normalizedStatus.contains('menunggu')) {
      return Colors.orange;
    } else if (normalizedStatus.contains('belum')) {
      return Colors.red;
    } else {
      print("Status tidak dikenali: '$status'"); // Debug print
      return Colors.grey;
    }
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
