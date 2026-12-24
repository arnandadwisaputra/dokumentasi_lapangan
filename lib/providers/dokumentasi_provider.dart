import 'package:flutter/foundation.dart';
import '../models/foto_dokumentasi.dart';
import '../services/kamera_service.dart';

class DokumentasiProvider extends ChangeNotifier {
  DokumentasiProvider({KameraService? kameraService})
      : _kameraService = kameraService ?? KameraService();

  final KameraService _kameraService;
  final List<FotoDokumentasi> _daftarFoto = [];
  bool _sedangMemuat = false;

  List<FotoDokumentasi> get daftarFoto => List.unmodifiable(_daftarFoto);
  bool get sedangMemuat => _sedangMemuat;
  bool get kosong => _daftarFoto.isEmpty;

  Future<bool> tambahDariKamera() async {
    return _tambahDariSumber(_kameraService.ambilDariKamera);
  }

  Future<bool> tambahDariGaleri() async {
    return _tambahDariSumber(_kameraService.pilihDariGaleri);
  }

  Future<bool> _tambahDariSumber(Future<String?> Function() ambilFoto) async {
    _sedangMemuat = true;
    notifyListeners();
    try {
      final pathFoto = await ambilFoto();
      if (pathFoto == null) return false;
      _daftarFoto.insert(0, FotoDokumentasi.dariPath(pathFoto));
      return true;
    } finally {
      _sedangMemuat = false;
      notifyListeners();
    }
  }

  // Latihan 4: dipakai KameraPreviewScreen setelah takePicture()
  void tambahFoto(FotoDokumentasi foto) {
    _daftarFoto.insert(0, foto);
    notifyListeners();
  }

  void hapusFoto(String id) {
    _daftarFoto.removeWhere((foto) => foto.id == id);
    notifyListeners();
  }

  // Latihan 2: hapus banyak foto sekaligus
  void hapusBanyak(Set<String> ids) {
    _daftarFoto.removeWhere((foto) => ids.contains(foto.id));
    notifyListeners();
  }

  // Latihan 1: ubah judul foto
  void ubahJudul(String id, String judulBaru) {
    final indeks = _daftarFoto.indexWhere((foto) => foto.id == id);
    if (indeks == -1) return;
    _daftarFoto[indeks] = _daftarFoto[indeks].copyWith(judul: judulBaru);
    notifyListeners();
  }
}