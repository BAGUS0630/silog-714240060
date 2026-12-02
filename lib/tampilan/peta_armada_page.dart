import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../data/data_contoh.dart';
import '../data/layanan_lokasi.dart';

class PetaArmadaPage extends StatefulWidget {
  const PetaArmadaPage({super.key});

  @override
  State<PetaArmadaPage> createState() => _PetaArmadaPageState();
}

class _PetaArmadaPageState extends State<PetaArmadaPage> {
  final LayananLokasi _layanan = LayananLokasi();
  final MapController _peta = MapController();

  static const _gudang = LatLng(-6.8842, 107.5731);
  LatLng? _posisiSaya;
  String? _pesanError;
  double? _ketelitian;

  Future<void> _bacaPosisi() async {
    setState(() => _pesanError = null);
    try {
      final Position p = await _layanan.posisiSekarang();
      final titik = LatLng(p.latitude, p.longitude);
      setState(() {
        _posisiSaya = titik;
        _ketelitian = p.accuracy;
      });
      _peta.move(titik, 14);
    } on LokasiDitolak catch (e) {
      setState(() => _pesanError = e.pesan);
    } catch (e) {
      setState(() => _pesanError = 'Gagal membaca lokasi: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final jarak = _posisiSaya == null
        ? null
        : _layanan.jarakMeter(
            _gudang.latitude,
            _gudang.longitude,
            _posisiSaya!.latitude,
            _posisiSaya!.longitude,
          );
    final titikDiterima = dataPengiriman
        .where(
          (p) =>
              p.status == 'Diterima' &&
              p.latitudeDiterima != null &&
              p.longitudeDiterima != null,
        )
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Posisi Armada')),
      body: Column(
        children: [
          if (_pesanError != null)
            Container(
              width: double.infinity,
              color: Colors.red.shade50,
              padding: const EdgeInsets.all(12),
              child: Text(
                _pesanError!,
                style: TextStyle(color: Colors.red.shade900),
              ),
            ),
          Expanded(
            child: FlutterMap(
              mapController: _peta,
              options: const MapOptions(
                initialCenter: _gudang,
                initialZoom: 12,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'id.ac.ulbi.silog',
                ),
                MarkerLayer(
                  markers: [
                    const Marker(
                      point: _gudang,
                      width: 44,
                      height: 44,
                      child: Icon(
                        Icons.warehouse,
                        size: 36,
                        color: Colors.brown,
                      ),
                    ),
                    if (_posisiSaya != null)
                      Marker(
                        point: _posisiSaya!,
                        width: 44,
                        height: 44,
                        child: const Icon(
                          Icons.local_shipping,
                          size: 36,
                          color: Colors.indigo,
                        ),
                      ),
                    ...titikDiterima.map(
                      (p) => Marker(
                        point: LatLng(p.latitudeDiterima!, p.longitudeDiterima!),
                        width: 44,
                        height: 44,
                        child: Tooltip(
                          message:
                              '${p.resi} (${p.kotaTujuan})\n'
                              '${p.latitudeDiterima!.toStringAsFixed(5)}, '
                              '${p.longitudeDiterima!.toStringAsFixed(5)}',
                          child: GestureDetector(
                            onTap: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Diterima: ${p.resi} (${p.kotaTujuan}) di '
                                    '${p.latitudeDiterima!.toStringAsFixed(5)}, '
                                    '${p.longitudeDiterima!.toStringAsFixed(5)}',
                                  ),
                                ),
                              );
                            },
                            child: const Icon(
                              Icons.location_on,
                              size: 36,
                              color: Colors.green,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (_posisiSaya != null)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: [_gudang, _posisiSaya!],
                        strokeWidth: 3,
                        color: Colors.indigo,
                      ),
                    ],
                  ),
                ExpandableAttributionLayer(
                  expandedBuilder: (_) =>
                      const Text('OpenStreetMap contributors'),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                if (_posisiSaya != null) ...[
                  Text(
                    'Koordinat: ${_posisiSaya!.latitude.toStringAsFixed(6)}, ${_posisiSaya!.longitude.toStringAsFixed(6)}',
                  ),
                  Text('Ketelitian: ${_ketelitian?.toStringAsFixed(0)} meter'),
                  Text(
                    'Jarak dari gudang: ${(jarak! / 1000).toStringAsFixed(2)} km',
                  ),
                  const SizedBox(height: 8),
                ],
                if (titikDiterima.isNotEmpty) ...[
                  Text(
                    'Titik pengiriman diterima: ${titikDiterima.length} lokasi',
                  ),
                  const SizedBox(height: 8),
                ],
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _bacaPosisi,
                    icon: const Icon(Icons.my_location),
                    label: const Text('Baca Posisi Saya'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
