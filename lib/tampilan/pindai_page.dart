import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../data/preferensi.dart';
import '../data/stok_repository.dart';

class PindaiPage extends StatefulWidget {
  final StokRepository? stokRepository;
  final Preferensi? preferensi;

  const PindaiPage({super.key, this.stokRepository, this.preferensi});

  @override
  State<PindaiPage> createState() => _PindaiPageState();
}

class _PindaiPageState extends State<PindaiPage> {
  final MobileScannerController _kontrol = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );

  final List<String> _hasilPindai = [];
  final Map<String, String> _infoStok = {};
  DateTime _terakhir = DateTime.fromMillisecondsSinceEpoch(0);

  StokRepository get _repo => widget.stokRepository ?? StokRepository.instance;
  Preferensi get _pref => widget.preferensi ?? Preferensi();

  @override
  void dispose() {
    _kontrol.dispose();
    super.dispose();
  }

  Future<void> _tambahStokDariKode(String nilai) async {
    try {
      final gudang = await _pref.ambilGudangTerakhir();
      final stok = await _repo.tambahDariPindai(nilai, kodeGudang: gudang);
      if (!mounted) return;
      setState(() {
        _infoStok[nilai] =
            'Stok ${stok.namaBarang} di $gudang: ${stok.jumlah} unit (+1)';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Kode terbaca: $nilai | Stok $gudang +1 (total ${stok.jumlah} unit)',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Kode terbaca: $nilai (gagal perbarui stok: $e)')),
      );
    }
  }

  void _onDeteksi(BarcodeCapture capture) {
    final sekarang = DateTime.now();
    if (sekarang.difference(_terakhir) < const Duration(milliseconds: 800)) {
      return; // peredam pengulangan
    }
    _terakhir = sekarang;

    for (final kode in capture.barcodes) {
      final nilai = kode.rawValue;
      if (nilai == null || _hasilPindai.contains(nilai)) continue;
      setState(() => _hasilPindai.insert(0, nilai));
      _tambahStokDariKode(nilai);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pindai Kode Barang'),
        actions: [
          IconButton(
            icon: const Icon(Icons.flash_on),
            onPressed: () => _kontrol.toggleTorch(),
          ),
          IconButton(
            icon: const Icon(Icons.cameraswitch),
            onPressed: () => _kontrol.switchCamera(),
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 280,
            child: MobileScanner(
              controller: _kontrol,
              onDetect: _onDeteksi,
              errorBuilder: (context, error) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Kamera tidak dapat diakses.\n'
                    'Pastikan izin kamera telah diberikan pada browser.\n'
                    '(${error.errorCode})',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text('Barang terpindai: ${_hasilPindai.length}'),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _hasilPindai.length,
              itemBuilder: (context, i) {
                final kode = _hasilPindai[i];
                final info = _infoStok[kode];
                return ListTile(
                  leading: const Icon(Icons.qr_code_2),
                  title: Text(kode),
                  subtitle: Text(
                    info ?? 'Urutan bongkar muat ke-${_hasilPindai.length - i}',
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.pop(context, _hasilPindai),
        icon: const Icon(Icons.check),
        label: const Text('Selesai'),
      ),
    );
  }
}
