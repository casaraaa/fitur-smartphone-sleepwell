import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'tema.dart';

class HalamanKamera extends StatefulWidget {
  const HalamanKamera({super.key, required this.aktif});

  final bool aktif;

  @override
  State<HalamanKamera> createState() => _HalamanKameraState();
}

class _HalamanKameraState extends State<HalamanKamera> with WidgetsBindingObserver {
  CameraController? _kontrol;
  List<CameraDescription> _daftarKamera = [];
  int _indeksKamera = 0;
  XFile? _foto;
  String? _pesan;
  bool _menyiapkan = false;
  bool _mengambil = false;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.aktif) _siapkanKamera();
  }

  @override
  void didUpdateWidget(covariant HalamanKamera lama) {
    super.didUpdateWidget(lama);
    if (widget.aktif && !lama.aktif) {
      _siapkanKamera();
    } else if (!widget.aktif && lama.aktif) {
      _matikanKamera();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      _matikanKamera();
    } else if (state == AppLifecycleState.resumed && widget.aktif) {
      _siapkanKamera();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _kontrol?.dispose();
    super.dispose();
  }

  Future<void> _siapkanKamera({bool gantiKamera = false}) async {
    if (_menyiapkan) return;
    if (_kontrol != null && !gantiKamera) return; 
    _menyiapkan = true;
    if (mounted) setState(() => _pesan = null);

    try {
      if (_daftarKamera.isEmpty) {
        _daftarKamera = await availableCameras();
        final belakang = _daftarKamera.indexWhere((k) => k.lensDirection == CameraLensDirection.back);
        _indeksKamera = belakang >= 0 ? belakang : 0;
      }
      if (_daftarKamera.isEmpty) {
        if (mounted) setState(() => _pesan = 'Perangkat ini tidak memiliki kamera.');
        return;
      }

      final lama = _kontrol;
      _kontrol = null;
      if (mounted) setState(() {});
      await lama?.dispose();

      if (_indeksKamera < 0 || _indeksKamera >= _daftarKamera.length) _indeksKamera = 0;
      final baru = CameraController(
        _daftarKamera[_indeksKamera],
        ResolutionPreset.high,
        enableAudio: false,
      );
      await baru.initialize();

      if (!mounted || !widget.aktif) {
        await baru.dispose();
        return;
      }
      setState(() => _kontrol = baru);
    } on CameraException catch (e) {
      if (!mounted) return;
      setState(() {
        _pesan = e.code.startsWith('CameraAccess')
            ? 'Izin kamera tidak diberikan. Aktifkan izin kamera di pengaturan aplikasi.'
            : 'Kamera tidak dapat dibuka (${e.code}).';
      });
    } catch (_) {
      if (mounted) setState(() => _pesan = 'Kamera tidak dapat dibuka.');
    } finally {
      _menyiapkan = false;
    }
  }

  Future<void> _matikanKamera() async {
    final k = _kontrol;
    _kontrol = null;
    if (mounted) setState(() {});
    await k?.dispose();
  }

  Future<void> _gantiKamera() async {
    if (_daftarKamera.length < 2) return;
    _indeksKamera = (_indeksKamera + 1) % _daftarKamera.length;
    await _siapkanKamera(gantiKamera: true);
  }

  Future<void> _ambilFoto() async {
    final k = _kontrol;
    if (k == null || !k.value.isInitialized || _mengambil || k.value.isTakingPicture) return;
    setState(() => _mengambil = true);
    try {
      final hasil = await k.takePicture();
      if (!mounted) return;
      setState(() {
        _foto = hasil;
        _pesan = null;
      });
    } on CameraException {
      if (mounted) setState(() => _pesan = 'Gagal mengambil foto. Coba lagi.');
    } finally {
      if (mounted) setState(() => _mengambil = false);
    }
  }

  Future<void> _pilihDariGaleri() async {
    try {
      final hasil = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
      if (hasil == null) return; 
      setState(() {
        _foto = hasil;
        _pesan = null;
      });
    } catch (_) {
      if (mounted) setState(() => _pesan = 'Galeri tidak dapat dibuka. Periksa izin aplikasi.');
    }
  }

  Widget _isiKamera() {
    final foto = _foto;
    if (foto != null) {
      return kIsWeb
          ? Image.network(foto.path, fit: BoxFit.cover, width: double.infinity, height: double.infinity)
          : Image.file(File(foto.path), fit: BoxFit.cover, width: double.infinity, height: double.infinity);
    }

    final k = _kontrol;
    if (k != null && k.value.isInitialized) {
      final ukuran = k.value.previewSize!;
      final potret = MediaQuery.of(context).orientation == Orientation.portrait;
      return SizedBox.expand(
        child: FittedBox(
          fit: BoxFit.cover,
          clipBehavior: Clip.hardEdge,
          child: SizedBox(
            width: potret ? ukuran.height : ukuran.width,
            height: potret ? ukuran.width : ukuran.height,
            child: CameraPreview(k),
          ),
        ),
      );
    }

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (_menyiapkan)
          const CircularProgressIndicator()
        else
          const Icon(Icons.photo_camera_outlined, size: 72, color: Warna.ungu),
        const SizedBox(height: 8),
        Text(_menyiapkan ? 'Menyalakan kamera...' : 'Kamera belum menyala',
            style: const TextStyle(color: Warna.abu)),
        if (!_menyiapkan && _pesan != null) ...[
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: _siapkanKamera,
            icon: const Icon(Icons.refresh),
            label: const Text('Coba lagi'),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final adaFoto = _foto != null;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Kamera', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
          const Text('Foto kondisi kamar tidurmu.', style: TextStyle(color: Warna.abu, fontSize: 12)),
          const SizedBox(height: 12),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Container(
                width: double.infinity,
                color: Warna.lilac,
                child: _isiKamera(),
              ),
            ),
          ),
          if (_pesan != null) ...[
            const SizedBox(height: 8),
            Text(_pesan!, style: const TextStyle(color: Warna.merah, fontSize: 12)),
          ],
          const SizedBox(height: 12),
          if (adaFoto)
            Center(
              child: FilledButton.icon(
                onPressed: () => setState(() => _foto = null),
                icon: const Icon(Icons.replay),
                label: const Text('Foto ulang'),
              ),
            )
          else
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton.filledTonal(
                  tooltip: 'Pilih dari galeri',
                  onPressed: _pilihDariGaleri,
                  icon: const Icon(Icons.photo_library_outlined),
                ),
                IconButton.filled(
                  tooltip: 'Ambil foto',
                  onPressed: (_kontrol?.value.isInitialized ?? false) && !_mengambil ? _ambilFoto : null,
                  iconSize: 36,
                  icon: const Icon(Icons.photo_camera),
                  style: IconButton.styleFrom(minimumSize: const Size(76, 76)),
                ),
                IconButton.filledTonal(
                  tooltip: 'Ganti kamera',
                  onPressed: _daftarKamera.length > 1 ? _gantiKamera : null,
                  icon: const Icon(Icons.cameraswitch_outlined),
                ),
              ],
            ),
        ],
      ),
    );
  }
}