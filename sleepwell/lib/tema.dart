import 'package:flutter/material.dart';

/// Warna SleepWell (sama dengan mockup pada Bab 3.3).
class Warna {
  static const ungu = Color(0xFF5B4BD6); // warna utama: tombol, menu aktif
  static const navy = Color(0xFF1E2250); // teks & AppBar
  static const navyLogo = Color(0xFF1E2A5E); // kotak logo
  static const kuning = Color(0xFFF6C453); // aksen logo & indikator tab
  static const lilac = Color(0xFFECE9FF); // latar ikon, chip, kartu
  static const latar = Color(0xFFFAFAFE); // latar layar
  static const abu = Color(0xFF5E6290); // teks sekunder
  static const garis = Color(0xFFE3E1F5); // garis kartu
  static const merah = Color(0xFFB3261E); // status merekam / error
}

/// Tema aplikasi: font Poppins (dari assets/fonts, tanpa package tambahan) + palet SleepWell.
ThemeData buatTema() {
  final dasar = ThemeData(
    useMaterial3: true,
    fontFamily: 'Poppins',
    colorScheme: ColorScheme.fromSeed(seedColor: Warna.ungu).copyWith(
      primary: Warna.ungu,
      onPrimary: Colors.white,
      surface: Warna.latar,
      onSurface: Warna.navy,
    ),
    scaffoldBackgroundColor: Warna.latar,
  );
  return dasar.copyWith(
    textTheme: dasar.textTheme.apply(bodyColor: Warna.navy, displayColor: Warna.navy),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: Warna.lilac,
    ),
  );
}

/// Logo SleepWell: ikon bulan kuning di kotak navy bersudut membulat.
/// (Opsional: ganti isinya dengan Image.asset('assets/Logo_SleepWell.png').)
class LogoSleepWell extends StatelessWidget {
  const LogoSleepWell({super.key, this.ukuran = 28});
  final double ukuran;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: ukuran,
      height: ukuran,
      decoration: BoxDecoration(
        color: Warna.navyLogo,
        borderRadius: BorderRadius.circular(ukuran * 0.28),
      ),
      child: Icon(Icons.nightlight_round, color: Warna.kuning, size: ukuran * 0.6),
    );
  }
}

/// Kartu putih bergaris tipis, dipakai berulang di tiap halaman.
class KartuSleepWell extends StatelessWidget {
  const KartuSleepWell({super.key, required this.child, this.padding = const EdgeInsets.all(14)});
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Warna.garis),
      ),
      child: child,
    );
  }
}
