import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import 'tema.dart';

/// lokasi.dart: lokasi ditemukan otomatis saat tab Lokasi dibuka (package geolocator).
/// Alur: isLocationServiceEnabled -> checkPermission -> requestPermission ->
/// getCurrentPosition (posisi awal) -> getPositionStream (mengikuti perpindahan).
/// Alamat dicari dengan geocoding, posisi ditampilkan di peta OpenStreetMap (flutter_map).
/// Pelacakan hanya berjalan saat tab Lokasi dibuka ([aktif] = true).
class HalamanLokasi extends StatefulWidget {
  const HalamanLokasi({super.key, required this.aktif});

  final bool aktif;

  @override
  State<HalamanLokasi> createState() => _HalamanLokasiState();
}

class _HalamanLokasiState extends State<HalamanLokasi> {
  final MapController _peta = MapController();
  StreamSubscription<Position>? _langganan;

  Position? posisi;
  String? alamat;
  String? pesan;
  bool memuat = false;
  bool _perluAktifkanLayanan = false;
  bool _perluBukaPengaturan = false;

  Position? _posisiAlamat;
  bool _sedangCariAlamat = false;
  int _sesi = 0;

  @override
  void initState() {
    super.initState();
    if (widget.aktif) _mulai();
  }

  @override
  void didUpdateWidget(covariant HalamanLokasi lama) {
    super.didUpdateWidget(lama);
    if (widget.aktif && !lama.aktif) {
      _mulai();
    } else if (!widget.aktif && lama.aktif) {
      _berhenti();
    }
  }

  @override
  void dispose() {
    _sesi++;
    _langganan?.cancel();
    _peta.dispose();
    super.dispose();
  }

  void _berhenti() {
    _sesi++;
    _langganan?.cancel();
    _langganan = null;
    memuat = false;
  }

  Future<void> _mulai() async {
    final sesi = ++_sesi;
    await _langganan?.cancel();
    _langganan = null;
    if (!mounted) return;
    setState(() {
      memuat = true;
      pesan = null;
      _perluAktifkanLayanan = false;
      _perluBukaPengaturan = false;
    });

    final aktif = await Geolocator.isLocationServiceEnabled();
    if (sesi != _sesi || !mounted) return;
    if (!aktif) {
      _gagal('Layanan lokasi (GPS) belum aktif.', layanan: true);
      return;
    }

    LocationPermission izin = await Geolocator.checkPermission();
    if (izin == LocationPermission.denied) {
      izin = await Geolocator.requestPermission();
    }
    if (sesi != _sesi || !mounted) return;
    if (izin == LocationPermission.denied) {
      _gagal('Izin lokasi tidak diberikan.');
      return;
    }
    if (izin == LocationPermission.deniedForever) {
      _gagal('Izin lokasi ditolak permanen. Aktifkan lewat pengaturan aplikasi.', pengaturan: true);
      return;
    }

    // Di web (laptop tanpa GPS) akurasi tinggi sering tidak tersedia, jadi pakai akurasi sedang.
    final akurasi = kIsWeb ? LocationAccuracy.medium : LocationAccuracy.high;

    // Posisi awal secepatnya.
    try {
      final awal = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: akurasi,
          timeLimit: const Duration(seconds: 30),
        ),
      );
      if (sesi != _sesi || !mounted) return;
      _terima(awal);
    } catch (_) {
      if (sesi != _sesi || !mounted) return;
      // Berhenti memutar loading supaya pesan dan tombol "Cari ulang" terlihat.
      setState(() {
        memuat = false;
        pesan = kIsWeb
            ? 'Lokasi belum ditemukan. Pastikan izin lokasi di browser diizinkan dan '
                'Layanan Lokasi Windows aktif. Laptop tanpa GPS bisa lambat atau gagal.'
            : 'Belum mendapat sinyal GPS. Coba keluar ruangan atau tekan "Cari ulang".';
      });
    }

    // Lalu ikuti perpindahan secara langsung.
    _langganan = Geolocator.getPositionStream(
      locationSettings: LocationSettings(
        accuracy: akurasi,
        distanceFilter: 5,
      ),
    ).listen(
      _terima,
      onError: (_) {
        if (mounted && posisi == null) _gagal('Gagal mengambil lokasi. Coba lagi.');
      },
    );
  }

  void _gagal(String teks, {bool layanan = false, bool pengaturan = false}) {
    if (!mounted) return;
    setState(() {
      memuat = false;
      pesan = teks;
      _perluAktifkanLayanan = layanan;
      _perluBukaPengaturan = pengaturan;
    });
  }

  void _terima(Position p) {
    if (!mounted) return;
    final pertama = posisi == null;
    setState(() {
      posisi = p;
      memuat = false;
      pesan = null;
      _perluAktifkanLayanan = false;
      _perluBukaPengaturan = false;
    });
    if (!pertama) {
      try {
        _peta.move(LatLng(p.latitude, p.longitude), _peta.camera.zoom);
      } catch (_) {/* peta belum siap */}
    }
    _cariAlamat(p);
  }

  Future<void> _cariAlamat(Position p) async {
    if (_sedangCariAlamat) return;
    final lama = _posisiAlamat;
    if (lama != null &&
        Geolocator.distanceBetween(lama.latitude, lama.longitude, p.latitude, p.longitude) < 30) {
      return; // belum cukup jauh, tidak perlu cari ulang
    }
    _sedangCariAlamat = true;
    try {
      // geocoding versi 5: dipanggil lewat objek Geocoding (versi lama: fungsi placemarkFromCoordinates).
      final daftar = await Geocoding().placemarkFromCoordinates(p.latitude, p.longitude);
      if (!mounted || daftar.isEmpty) return;
      final m = daftar.first;
      final bagian = <String>{
        for (final e in [m.street, m.subLocality, m.locality, m.subAdministrativeArea, m.administrativeArea, m.country])
          if (e != null && e.trim().isNotEmpty) e.trim(),
      };
      setState(() => alamat = bagian.join(', '));
      _posisiAlamat = p;
    } catch (_) {
      if (mounted && alamat == null) {
        setState(() => alamat = 'Alamat belum tersedia (periksa koneksi internet).');
      }
    } finally {
      _sedangCariAlamat = false;
    }
  }

  Widget _petaAtauStatus() {
    final p = posisi;
    if (p == null) {
      return Container(
        color: Warna.lilac,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (memuat)
              const CircularProgressIndicator()
            else
              const Icon(Icons.location_off_outlined, size: 56, color: Warna.ungu),
            const SizedBox(height: 12),
            Text(memuat ? 'Mencari lokasimu...' : 'Lokasi belum ditemukan',
                style: const TextStyle(color: Warna.abu)),
          ],
        ),
      );
    }
    final titik = LatLng(p.latitude, p.longitude);
    return FlutterMap(
      mapController: _peta,
      options: MapOptions(initialCenter: titik, initialZoom: 17),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.example.sleepwell',
        ),
        MarkerLayer(
          markers: [
            Marker(
              point: titik,
              width: 48,
              height: 48,
              alignment: Alignment.topCenter,
              child: const Icon(Icons.location_on, size: 44, color: Warna.merah),
            ),
          ],
        ),
        const SimpleAttributionWidget(source: Text('OpenStreetMap contributors')),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Lokasi', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
          const Text('Lokasi tempat kamu tidur.', style: TextStyle(color: Warna.abu, fontSize: 12)),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: SizedBox(height: 260, width: double.infinity, child: _petaAtauStatus()),
          ),
          const SizedBox(height: 12),
          KartuSleepWell(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.place_outlined, color: Warna.ungu),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Alamat', style: TextStyle(color: Warna.abu, fontSize: 11)),
                      const SizedBox(height: 2),
                      Text(alamat ?? '-', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _KartuNilai(label: 'Latitude', nilai: posisi?.latitude.toStringAsFixed(6))),
              const SizedBox(width: 10),
              Expanded(child: _KartuNilai(label: 'Longitude', nilai: posisi?.longitude.toStringAsFixed(6))),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: _KartuNilai(
              label: 'Akurasi',
              nilai: posisi == null ? null : '${posisi!.accuracy.toStringAsFixed(1)} meter',
            ),
          ),
          if (pesan != null) ...[
            const SizedBox(height: 12),
            Text(pesan!, style: const TextStyle(color: Warna.merah, fontSize: 12)),
          ],
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: memuat ? null : _mulai,
                icon: const Icon(Icons.my_location),
                label: const Text('Cari ulang'),
              ),
              if (_perluAktifkanLayanan)
                OutlinedButton.icon(
                  onPressed: Geolocator.openLocationSettings,
                  icon: const Icon(Icons.gps_fixed),
                  label: const Text('Aktifkan GPS'),
                ),
              if (_perluBukaPengaturan)
                OutlinedButton.icon(
                  onPressed: Geolocator.openAppSettings,
                  icon: const Icon(Icons.settings_outlined),
                  label: const Text('Buka pengaturan'),
                ),
            ],
          ),
          const SizedBox(height: 10),
          // Catatan privasi: jelaskan tujuan pengumpulan, batasi pelacakan.
          const Text(
            'Lokasi dicari otomatis saat halaman ini dibuka dan berhenti saat kamu pindah halaman. '
            'Dipakai hanya untuk mencatat tempat tidurmu.',
            style: TextStyle(color: Warna.abu, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _KartuNilai extends StatelessWidget {
  const _KartuNilai({required this.label, required this.nilai});
  final String label;
  final String? nilai;

  @override
  Widget build(BuildContext context) {
    return KartuSleepWell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Warna.abu, fontSize: 11)),
          const SizedBox(height: 2),
          Text(nilai ?? '-', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
        ],
      ),
    );
  }
}