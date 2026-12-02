import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../data/data_contoh.dart';
import '../data/layanan_lokasi.dart';
import '../model/pengiriman.dart';

class DetailPengirimanPage extends StatefulWidget {
  final Pengiriman pengiriman;
  final LayananLokasi? layananLokasi;

  const DetailPengirimanPage({
    super.key,
    required this.pengiriman,
    this.layananLokasi,
  });

  @override
  State<DetailPengirimanPage> createState() => _DetailPengirimanPageState();
}

class _DetailPengirimanPageState extends State<DetailPengirimanPage> {
  final ImagePicker _picker = ImagePicker();
  bool _sedangMemuatLokasi = false;
  String? _pesanLokasiError;

  LayananLokasi get _lokasi => widget.layananLokasi ?? LayananLokasi();

  Widget _baris(String label, String nilai) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(label, style: const TextStyle(color: Colors.grey)),
          ),
          const Text(': '),
          Expanded(child: Text(nilai)),
        ],
      ),
    );
  }

  Future<void> _tandaiDiterimaDenganLokasi() async {
    setState(() {
      _sedangMemuatLokasi = true;
      _pesanLokasiError = null;
    });
    try {
      final pos = await _lokasi.posisiSekarang();
      if (!mounted) return;
      setState(() {
        widget.pengiriman.catatPenerimaan(
          latitude: pos.latitude,
          longitude: pos.longitude,
        );
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Status Diterima dicatat pada koordinat '
            '${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)}',
          ),
        ),
      );
    } on LokasiDitolak catch (e) {
      if (!mounted) return;
      setState(() => _pesanLokasiError = e.pesan);
    } catch (e) {
      if (!mounted) return;
      setState(() => _pesanLokasiError = 'Gagal membaca lokasi: $e');
    } finally {
      if (mounted) setState(() => _sedangMemuatLokasi = false);
    }
  }

  Future<void> _ambilFotoBukti(ImageSource sumber) async {
    try {
      final foto = await _picker.pickImage(
        source: sumber,
        imageQuality: 80,
      );
      if (foto == null) return;
      final bytes = await foto.readAsBytes();
      if (!mounted) return;
      setState(() {
        widget.pengiriman.fotoBuktiBytes = bytes;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto bukti serah terima berhasil disimpan')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Tidak dapat mengakses kamera/galeri: $e')),
      );
    }
  }

  Future<void> _konfirmasiHapus(BuildContext context) async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Pengiriman'),
          content: const Text(
            'Apakah Anda yakin ingin menghapus data pengiriman ini?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );
    if (konfirmasi != true || !context.mounted) return;
    dataPengiriman.remove(widget.pengiriman);
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.pengiriman;
    final tgl = p.tanggalKirim;
    final punyaKoordinat =
        p.latitudeDiterima != null && p.longitudeDiterima != null;

    return Scaffold(
      appBar: AppBar(title: Text(p.resi)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Informasi Pengiriman',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const Divider(height: 24),
            _baris('Nomor Resi', p.resi),
            _baris('Status', p.status),
            _baris('Gudang Asal', p.asal.nama),
            _baris('Kota Tujuan', p.kotaTujuan),
            _baris('Tanggal Kirim', '${tgl.day}/${tgl.month}/${tgl.year}'),
            if (punyaKoordinat)
              _baris(
                'Koordinat Terima',
                '${p.latitudeDiterima!.toStringAsFixed(6)}, '
                '${p.longitudeDiterima!.toStringAsFixed(6)}',
              ),
            const SizedBox(height: 16),
            Text(
              'Rincian Barang',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const Divider(height: 24),
            _baris('Kode Barang', p.barang.kode),
            _baris('Nama Barang', p.barang.nama),
            _baris('Jumlah', '${p.jumlah} ${p.barang.satuan}'),
            _baris('Berat', '${p.barang.beratKg} kg'),
            _baris(
              'Nilai Barang',
              'Rp${p.nilaiBarang.toStringAsFixed(0)}',
            ),
            const SizedBox(height: 16),
            Text(
              'Bukti Serah Terima',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const Divider(height: 24),
            if (_pesanLokasiError != null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _pesanLokasiError!,
                  style: TextStyle(color: Colors.red.shade900),
                ),
              ),
            if (p.fotoBuktiBytes != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  p.fotoBuktiBytes!,
                  height: 220,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 12),
            ] else
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text(
                  'Belum ada foto bukti serah terima.',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _ambilFotoBukti(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: const Text('Ambil Foto'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _ambilFotoBukti(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('Dari Galeri'),
                  ),
                ),
              ],
            ),
            if (p.status != 'Diterima') ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed:
                      _sedangMemuatLokasi ? null : _tandaiDiterimaDenganLokasi,
                  icon: _sedangMemuatLokasi
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_circle_outline),
                  label: Text(
                    _sedangMemuatLokasi
                        ? 'Membaca Koordinat...'
                        : 'Tandai Diterima & Catat Lokasi',
                  ),
                ),
              ),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: Colors.red),
                onPressed: () => _konfirmasiHapus(context),
                icon: const Icon(Icons.delete),
                label: const Text('Hapus Pengiriman'),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back),
                label: const Text('Kembali ke Daftar'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
