import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/foto_dokumentasi.dart';
import '../providers/dokumentasi_provider.dart';
import '../utils/izin_perangkat.dart';

class KameraPreviewScreen extends StatefulWidget {
  const KameraPreviewScreen({super.key});

  @override
  State<KameraPreviewScreen> createState() => _KameraPreviewScreenState();
}

class _KameraPreviewScreenState extends State<KameraPreviewScreen> {
  CameraController? _controller;
  bool _siap = false;
  bool _mengambil = false;
  String? _pesanError;

  @override
  void initState() {
    super.initState();
    _inisialisasiKamera();
  }

  Future<void> _inisialisasiKamera() async {
    final status = await mintaIzinKamera();
    if (!mounted) return;

    if (status == StatusIzin.ditolak) {
      setState(() {
        _pesanError =
            'Izin kamera ditolak. Berikan izin untuk membuka pratinjau.';
      });
      return;
    }
    if (status == StatusIzin.ditolakPermanen) {
      setState(() {
        _pesanError =
            'Izin kamera ditolak permanen. Aktifkan melalui Pengaturan aplikasi.';
      });
      return;
    }

    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (mounted) {
          setState(() => _pesanError = 'Kamera tidak ditemukan pada perangkat.');
        }
        return;
      }

      final kameraBelakang = cameras.firstWhere(
        (kamera) => kamera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        kameraBelakang,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await controller.initialize();

      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _controller = controller;
        _siap = true;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _pesanError = 'Gagal menginisialisasi kamera: $e');
      }
    }
  }

  Future<void> _ambilFoto() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized || _mengambil) {
      return;
    }

    setState(() => _mengambil = true);
    try {
      final hasil = await controller.takePicture();
      if (!mounted) return;

      context.read<DokumentasiProvider>().tambahFoto(
            FotoDokumentasi.dariPath(hasil.path),
          );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengambil foto: $e')),
      );
    } finally {
      if (mounted) setState(() => _mengambil = false);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pratinjau Kamera Langsung')),
      body: _pesanError != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_pesanError!, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: bukaPengaturanAplikasi,
                      child: const Text('Buka Pengaturan'),
                    ),
                  ],
                ),
              ),
            )
          : (!_siap || _controller == null)
              ? const Center(child: CircularProgressIndicator())
              : Stack(
                  fit: StackFit.expand,
                  children: [
                    CameraPreview(_controller!),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 28,
                      child: Center(
                        child: FloatingActionButton.large(
                          onPressed: _mengambil ? null : _ambilFoto,
                          child: _mengambil
                              ? const CircularProgressIndicator()
                              : const Icon(Icons.camera),
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }
}