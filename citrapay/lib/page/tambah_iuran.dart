import 'package:flutter/material.dart';
import 'package:citrapay/services/iuran_api_service.dart';

class FormTambahIuran extends StatefulWidget {
  final Map<String, dynamic>? existingData;
  const FormTambahIuran({Key? key, this.existingData}) : super(key: key);

  @override
  State<FormTambahIuran> createState() => _FormTambahIuranState();
}

class _FormTambahIuranState extends State<FormTambahIuran> {
  final IuranApiService _apiService = IuranApiService();
  final _formKey = GlobalKey<FormState>();
  final _namaIuranController = TextEditingController();
  String? _selectedJenisIuran;
  final _nominalTagihanController = TextEditingController();
  final _tanggalBerlakuController = TextEditingController();
  final _keteranganController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.existingData != null) {
      _namaIuranController.text = widget.existingData!["nama_iuran"] ?? widget.existingData!["nama"] ?? "";
      _selectedJenisIuran = widget.existingData!["jenis_iuran"] ?? widget.existingData!["jenis"];
      _nominalTagihanController.text = widget.existingData!["nominal"]?.toString() ?? "";
      _tanggalBerlakuController.text = widget.existingData!["periode"] ?? widget.existingData!["tanggal_berlaku"] ?? "";
      _keteranganController.text = widget.existingData!["keterangan"] ?? "";
    }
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

  Future<void> _handleSimpan() async {
    if (_formKey.currentState!.validate()) {
      final iuranData = {
        "nama_iuran": _namaIuranController.text,
        "jenis_iuran": _selectedJenisIuran,
        "nominal": _nominalTagihanController.text,
        "periode": _tanggalBerlakuController.text,
        "keterangan": _keteranganController.text,
      };
      try {
        if (widget.existingData != null && (widget.existingData!["id"] != null || widget.existingData!["iuran_id"] != null)) {
          // Update
          final id = widget.existingData!["id"] ?? widget.existingData!["iuran_id"];
          await _apiService.updateIuran(id, iuranData);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Data berhasil diupdate')),
          );
        } else {
          // Create
          await _apiService.createIuran(iuranData);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Data berhasil disimpan ke database')),
          );
        }
  Navigator.pop(context, true);
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal simpan: ${e.toString()}')),
        );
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
                        'Form Tambah Iuran',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w400,
                          color: Colors.black87,
                          fontFamily: 'InriaSerif',
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),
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
                    const SizedBox(height: 18),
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
                        DropdownMenuItem(
                          value: 'Iuran Tetap',
                          child: Text('Iuran Tetap', style: TextStyle(fontFamily: 'InriaSerif')),
                        ),
                        DropdownMenuItem(
                          value: 'Iuran Variabel',
                          child: Text('Iuran Variabel', style: TextStyle(fontFamily: 'InriaSerif')),
                        ),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _selectedJenisIuran = value;
                        });
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Jenis iuran tidak boleh kosong';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 18),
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
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Nominal tagihan tidak boleh kosong';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Tanggal Berlaku',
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
                        suffixIcon: const Icon(
                          Icons.calendar_today,
                          size: 18,
                          color: Colors.grey,
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Tanggal berlaku tidak boleh kosong';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 18),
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
                      maxLines: 5,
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
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _handleSimpan,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E88E5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Simpan',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                      fontFamily: 'InriaSerif',
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}