import 'package:flutter/material.dart';
import 'package:citrapay/services/iuran_api_service.dart';

class EditIuranPage extends StatefulWidget {
  final Map<String, dynamic> iuranData;
  
  const EditIuranPage({Key? key, required this.iuranData}) : super(key: key);

  @override
  State<EditIuranPage> createState() => _EditIuranPageState();
}

class _EditIuranPageState extends State<EditIuranPage> {
  final IuranApiService _apiService = IuranApiService();
  final _formKey = GlobalKey<FormState>();
  final _namaIuranController = TextEditingController();
  String? _selectedJenisIuran;
  final _nominalTagihanController = TextEditingController();
  final _tanggalBerlakuController = TextEditingController();
  final _keteranganController = TextEditingController();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadExistingData();
  }

  void _loadExistingData() {
    print('🔍 Loading existing data: ${widget.iuranData}');
    
    // Isi form dengan data yang akan diedit
    _namaIuranController.text = widget.iuranData["nama_iuran"] ?? widget.iuranData["nama"] ?? "";
    
    // Validasi jenis iuran agar sesuai dengan dropdown items
    final jenisFromData = widget.iuranData["jenis_iuran"] ?? widget.iuranData["jenis"];
    final validJenisOptions = ['Iuran Tetap', 'Iuran Variabel'];
    
    print('🔍 Jenis from data: $jenisFromData');
    
    if (jenisFromData != null && validJenisOptions.contains(jenisFromData)) {
      _selectedJenisIuran = jenisFromData;
    } else {
      // Default ke 'Iuran Tetap' jika data tidak valid
      _selectedJenisIuran = 'Iuran Tetap';
      print('⚠️ Jenis tidak valid, menggunakan default: Iuran Tetap');
    }
    
    print('✅ Selected jenis: $_selectedJenisIuran');
    
    _nominalTagihanController.text = widget.iuranData["nominal"]?.toString() ?? "";
    _tanggalBerlakuController.text = widget.iuranData["periode"] ?? widget.iuranData["tanggal_berlaku"] ?? "";
    _keteranganController.text = widget.iuranData["keterangan"] ?? "";
  }

  @override
  void dispose() {
    _namaIuranController.dispose();
    _nominalTagihanController.dispose();
    _tanggalBerlakuController.dispose();
    _keteranganController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _tanggalBerlakuController.text =
            "${picked.day}/${picked.month}/${picked.year}";
      });
    }
  }

  Future<void> _handleUpdate() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      
      final iuranData = {
        "nama_iuran": _namaIuranController.text,
        "jenis_iuran": _selectedJenisIuran,
        "nominal": _nominalTagihanController.text,
        "periode": _tanggalBerlakuController.text,
        "keterangan": _keteranganController.text,
      };
      
      try {
        final id = widget.iuranData["id"] ?? widget.iuranData["iuran_id"];
        await _apiService.updateIuran(id, iuranData);
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✅ Data iuran berhasil diperbarui'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context, true); // Return true to indicate success
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('❌ Gagal memperbarui data: ${e.toString()}'),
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
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color(0xFF1976D2),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Edit Iuran',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Center(
                      child: Text(
                        'Form Edit Iuran',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w400,
                          color: Colors.black87,
                          fontFamily: 'InriaSerif',
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),
                    
                    // Nama Iuran Field
                    const Text(
                      'Nama Iuran',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.black87,
                        fontFamily: 'InriaSerif',
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _namaIuranController,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFFF5F5F5),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(6),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Nama iuran tidak boleh kosong';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),

                    // Jenis Iuran Dropdown
                    const Text(
                      'Jenis Iuran',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.black87,
                        fontFamily: 'InriaSerif',
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: _selectedJenisIuran,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFFF5F5F5),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(6),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'Iuran Tetap', child: Text('Iuran Tetap')),
                        DropdownMenuItem(value: 'Iuran Variabel', child: Text('Iuran Variabel')),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _selectedJenisIuran = value;
                        });
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Jenis iuran harus dipilih';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),

                    // Nominal Tagihan Field
                    const Text(
                      'Nominal Tagihan',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.black87,
                        fontFamily: 'InriaSerif',
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _nominalTagihanController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFFF5F5F5),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(6),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        prefixText: 'Rp ',
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Nominal tagihan tidak boleh kosong';
                        }
                        if (double.tryParse(value) == null) {
                          return 'Nominal harus berupa angka';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),

                    // Tanggal Berlaku Field
                    const Text(
                      'Periode Berlaku',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.black87,
                        fontFamily: 'InriaSerif',
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _tanggalBerlakuController,
                      readOnly: true,
                      onTap: () => _selectDate(context),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFFF5F5F5),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(6),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        suffixIcon: const Icon(Icons.calendar_today, color: Color(0xFF1976D2)),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Periode berlaku harus dipilih';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),

                    // Keterangan Field
                    const Text(
                      'Keterangan',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.black87,
                        fontFamily: 'InriaSerif',
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _keteranganController,
                      maxLines: 4,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFFF5F5F5),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(6),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        hintText: 'Masukkan keterangan tambahan (opsional)',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            // Button Section
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    offset: const Offset(0, -2),
                    blurRadius: 10,
                    color: Colors.black.withOpacity(0.1),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isLoading ? null : () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        side: const BorderSide(color: Color(0xFF1976D2)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        'Batal',
                        style: TextStyle(
                          color: Color(0xFF1976D2),
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _handleUpdate,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1976D2),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text(
                              'Perbarui',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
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
    );
  }
}