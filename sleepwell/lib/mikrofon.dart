import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import 'tema.dart';

/// mikrofon.dart (materi bagian 5): memakai package record dan path_provider.
/// Alur: hasPermission -> getApplicationDocumentsDirectory -> start -> stop -> dispose.
/// Sesuai catatan materi: ada indikator merekam dan tombol hapus rekaman.
/// Contoh pemakaian di SleepWell: merekam suara saat tidur (misalnya dengkuran).
class HalamanMikrofon extends StatefulWidget {
  const HalamanMikrofon({super.key});

  @override
  State<HalamanMikrofon> createState() => _HalamanMikrofonState();
}

class _HalamanMikrofonState extends State<HalamanMikrofon> {
  final AudioRecorder recorder = AudioRecorder();
  bool sedangMerekam = false;
  String status = 'Belum merekam';
  String? jalurRekaman;
  Duration durasi = Duration.zero;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    recorder.dispose();
    super.dispose();
  }

  Future<void> mulaiRekam() async {
    final izin = await recorder.hasPermission();
    if (!izin) {
      setState(() => status = 'Izin mikrofon tidak diberikan');
      return;
    }
    final folder = await getApplicationDocumentsDirectory();
    final path = '${folder.path}/rekaman.m4a';
    await recorder.start(const RecordConfig(), path: path);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => durasi += const Duration(seconds: 1));
    });
    if (!mounted) return;
    setState(() {
      sedangMerekam = true;
      durasi = Duration.zero;
      jalurRekaman = null;
      status = 'Sedang merekam suara';
    });
  }

  Future<void> berhentiRekam() async {
    _timer?.cancel();
    final path = await recorder.stop();
    if (!mounted) return;
    setState(() {
      sedangMerekam = false;
      jalurRekaman = path;
      status = path == null ? 'Rekaman tidak tersedia' : 'Rekaman tersimpan';
    });
  }

  Future<void> hapusRekaman() async {
    final path = jalurRekaman;
    if (path == null) return;
    final berkas = File(path);
    if (await berkas.exists()) await berkas.delete();
    if (!mounted) return;
    setState(() {
      jalurRekaman = null;
      durasi = Duration.zero;
      status = 'Rekaman dihapus';
    });
  }

  String _format(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton.filled(
            tooltip: sedangMerekam ? 'Berhenti merekam' : 'Mulai merekam',
            onPressed: sedangMerekam ? berhentiRekam : mulaiRekam,
            iconSize: 48,
            icon: Icon(sedangMerekam ? Icons.stop : Icons.mic),
            style: IconButton.styleFrom(
              backgroundColor: sedangMerekam ? Warna.merah : Warna.ungu,
              foregroundColor: Colors.white,
              minimumSize: const Size(104, 104),
            ),
          ),
          const SizedBox(height: 16),
          Text('Suara', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          // Indikator perekaman (materi: tampilkan indikator saat merekam).
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (sedangMerekam) ...[
                const Icon(Icons.fiber_manual_record, size: 12, color: Warna.merah),
                const SizedBox(width: 6),
              ],
              Text(
                sedangMerekam ? '$status  ${_format(durasi)}' : status,
                style: TextStyle(color: sedangMerekam ? Warna.merah : Warna.abu, fontSize: 12),
              ),
            ],
          ),
          if (jalurRekaman != null) ...[
            const SizedBox(height: 24),
            KartuSleepWell(
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(color: Warna.lilac, borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.graphic_eq, color: Warna.ungu),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('rekaman.m4a', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                        Text('Durasi ${_format(durasi)}', style: const TextStyle(color: Warna.abu, fontSize: 11)),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Hapus rekaman',
                    onPressed: hapusRekaman,
                    icon: const Icon(Icons.delete_outline, color: Warna.merah),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text('Lokasi file: $jalurRekaman',
                textAlign: TextAlign.center, style: const TextStyle(color: Warna.abu, fontSize: 10)),
          ],
        ],
      ),
    );
  }
}
