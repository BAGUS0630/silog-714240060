import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:sembast/sembast_memory.dart';
import 'package:silog_app/data/layanan_lokasi.dart';
import 'package:silog_app/data/stok_repository.dart';
import 'package:silog_app/model/barang.dart';
import 'package:silog_app/model/gudang.dart';
import 'package:silog_app/model/pelanggan.dart';
import 'package:silog_app/model/pengiriman.dart';
import 'package:silog_app/tampilan/daftar_pengiriman_page.dart';
import 'package:silog_app/tampilan/detail_pengiriman_page.dart';

class _FakeLayananLokasiSukses extends LayananLokasi {
  @override
  Future<Position> posisiSekarang() async => Position(
    longitude: 107.619123,
    latitude: -6.917464,
    timestamp: DateTime(2026, 12, 2),
    accuracy: 12.0,
    altitude: 0.0,
    altitudeAccuracy: 0.0,
    heading: 0.0,
    headingAccuracy: 0.0,
    speed: 0.0,
    speedAccuracy: 0.0,
  );
}

class _FakeLayananLokasiDitolak extends LayananLokasi {
  @override
  Future<Position> posisiSekarang() async {
    throw LokasiDitolak(
      'Izin lokasi ditolak. Fitur pelacakan tidak dapat digunakan.',
    );
  }
}

Pengiriman _buatPengirimanUji({String status = 'Dalam Perjalanan'}) {
  return Pengiriman(
    resi: 'SLG-2026-9999',
    asal: Gudang(kode: 'GD-BDG', nama: 'Gudang Bandung', kota: 'Bandung'),
    kotaTujuan: 'Surabaya',
    barang: Barang(
      kode: 'B-1024',
      nama: 'Sepatu Lari Pria',
      hargaSatuan: 450000,
      beratKg: 2.5,
    ),
    jumlah: 2,
    tanggalKirim: DateTime(2026, 12, 2),
    pelanggan: Pelanggan(
      kode: 'PLG-001',
      nama: 'Andi Wijaya',
      telepon: '081234567890',
      alamat: 'Jl. Merdeka No. 10',
    ),
    status: status,
  );
}

void main() {
  test('tambahDariPindai menambah 1 unit stok pada gudang aktif', () async {
    final db = await databaseFactoryMemory.openDatabase(
      'test_pindai_${DateTime.now().microsecondsSinceEpoch}.db',
    );
    addTearDown(() => db.close());
    final repo = StokRepository.denganDatabase(db);

    final pertama = await repo.tambahDariPindai(
      'B-1024;Sepatu Lari Pria',
      kodeGudang: 'GD-BDG',
    );
    expect(pertama.kodeBarang, 'B-1024');
    expect(pertama.namaBarang, 'Sepatu Lari Pria');
    expect(pertama.jumlah, 1);

    final kedua = await repo.tambahDariPindai(
      'B-1024;Sepatu Lari Pria',
      kodeGudang: 'GD-BDG',
    );
    expect(kedua.jumlah, 2);

    final semua = await repo.ambilSemua(kodeGudang: 'GD-BDG');
    expect(semua.length, 1);
    expect(semua.single.jumlah, 2);
  });

  testWidgets('DetailPengirimanPage mencatat koordinat saat status menjadi Diterima', (
    tester,
  ) async {
    final pengiriman = _buatPengirimanUji();

    await tester.pumpWidget(
      MaterialApp(
        home: DetailPengirimanPage(
          pengiriman: pengiriman,
          layananLokasi: _FakeLayananLokasiSukses(),
        ),
      ),
    );

    final tombolTerima = find.text('Tandai Diterima & Catat Lokasi');
    await tester.ensureVisible(tombolTerima);
    await tester.tap(tombolTerima);
    await tester.pumpAndSettle();

    expect(pengiriman.status, 'Diterima');
    expect(pengiriman.latitudeDiterima, closeTo(-6.917464, 0.00001));
    expect(pengiriman.longitudeDiterima, closeTo(107.619123, 0.00001));
    expect(find.text('-6.917464, 107.619123'), findsOneWidget);
  });

  testWidgets('DetailPengirimanPage menangani penolakan izin lokasi tanpa crash', (
    tester,
  ) async {
    final pengiriman = _buatPengirimanUji();

    await tester.pumpWidget(
      MaterialApp(
        home: DetailPengirimanPage(
          pengiriman: pengiriman,
          layananLokasi: _FakeLayananLokasiDitolak(),
        ),
      ),
    );

    final tombolTerima = find.text('Tandai Diterima & Catat Lokasi');
    await tester.ensureVisible(tombolTerima);
    await tester.tap(tombolTerima);
    await tester.pumpAndSettle();

    expect(pengiriman.status, 'Dalam Perjalanan');
    expect(
      find.text('Izin lokasi ditolak. Fitur pelacakan tidak dapat digunakan.'),
      findsOneWidget,
    );
  });

  testWidgets('DetailPengirimanPage menampilkan preview foto bukti serah terima', (
    tester,
  ) async {
    // 1x1 transparent PNG bytes
    final pngBytes = Uint8List.fromList([
      0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
      0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
      0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
      0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
      0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
      0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
      0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
      0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
      0x42, 0x60, 0x82,
    ]);
    final pengiriman = _buatPengirimanUji()..fotoBuktiBytes = pngBytes;

    await tester.pumpWidget(
      MaterialApp(home: DetailPengirimanPage(pengiriman: pengiriman)),
    );

    expect(find.text('Bukti Serah Terima'), findsOneWidget);
    expect(find.text('Ambil Foto'), findsOneWidget);
    expect(find.text('Dari Galeri'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('DaftarPengirimanPage memiliki tombol pindai dan peta armada', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: DaftarPengirimanPage()));

    expect(find.byTooltip('Pindai Kode Barang'), findsOneWidget);
    expect(find.byTooltip('Peta Armada'), findsOneWidget);
  });
}
