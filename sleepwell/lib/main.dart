import 'package:flutter/material.dart';

import 'kamera.dart';
import 'lokasi.dart';
import 'mikrofon.dart';
import 'tema.dart';

/// Nama aplikasi (muncul di judul AppBar).
const String namaAplikasi = 'SleepWell';

void main() => runApp(const SleepWellApp());

class SleepWellApp extends StatelessWidget {
  const SleepWellApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: namaAplikasi,
      debugShowCheckedModeBanner: false,
      theme: buatTema(),
      home: const HalamanUtama(),
    );
  }
}

/// main.dart: AppBar + TabBar (atas), isi halaman (tengah), NavigationBar (bawah).
/// TabBar dan NavigationBar dihubungkan ke satu TabController agar selalu sinkron.
class HalamanUtama extends StatefulWidget {
  const HalamanUtama({super.key});

  @override
  State<HalamanUtama> createState() => _HalamanUtamaState();
}

class _HalamanUtamaState extends State<HalamanUtama> with SingleTickerProviderStateMixin {
  late final TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this)..addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Warna.navy,
        foregroundColor: Colors.white,
        centerTitle: true,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const LogoSleepWell(ukuran: 26),
            const SizedBox(width: 10),
            Text(namaAplikasi,
                style: const TextStyle(fontFamily: 'Poppins', fontSize: 18, fontWeight: FontWeight.w600, color: Colors.white)),
          ],
        ),
        bottom: TabBar(
          controller: _tab,
          indicatorColor: Warna.kuning,
          labelColor: Colors.white,
          unselectedLabelColor: const Color(0xFFCFC9F5),
          dividerColor: Colors.transparent,
          tabs: const [
            Tab(text: 'Kamera'),
            Tab(text: 'Lokasi'),
            Tab(text: 'Mikrofon'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tab,
        // Kamera dan lokasi hanya menyala saat tab-nya sedang dibuka.
        children: [
          HalamanKamera(aktif: _tab.index == 0),
          HalamanLokasi(aktif: _tab.index == 1),
          const HalamanMikrofon(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab.index,
        onDestinationSelected: (i) => _tab.animateTo(i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.photo_camera_outlined), selectedIcon: Icon(Icons.photo_camera), label: 'Kamera'),
          NavigationDestination(
              icon: Icon(Icons.location_on_outlined), selectedIcon: Icon(Icons.location_on), label: 'Lokasi'),
          NavigationDestination(icon: Icon(Icons.mic_none), selectedIcon: Icon(Icons.mic), label: 'Mic'),
        ],
      ),
    );
  }
}
