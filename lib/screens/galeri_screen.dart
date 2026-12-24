import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/foto_dokumentasi.dart';
import '../providers/dokumentasi_provider.dart';
import '../utils/izin_perangkat.dart';
import '../widgets/empty_state.dart';
import '../widgets/foto_card.dart';
import 'detail_foto_screen.dart';
import 'kamera_preview_screen.dart';

enum ModeUrut { terbaru, terlama, judulAsc, judulDesc }

class GaleriScreen extends StatefulWidget {
  const GaleriScreen({super.key});

  @override
  State<GaleriScreen> createState() => _GaleriScreenState();
}

class _GaleriScreenState extends State<GaleriScreen> {
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _terpilihIds = {};
  ModeUrut _modeUrut = ModeUrut.terbaru;
  String _kataKunci = '';

  bool get _modeSeleksi => _terpilihIds.isNotEmpty;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<FotoDokumentasi> _saringDanUrutkan(List<FotoDokumentasi> sumber) {
    final salinan = sumber.where((foto) {
      if (_kataKunci.trim().isEmpty) return true;
      return foto.judul.toLowerCase().contains(_kataKunci.toLowerCase());
    }).toList();

    salinan.sort((a, b) {
      switch (_modeUrut) {
        case ModeUrut.terbaru:
          return b.waktuAmbil.compareTo(a.waktuAmbil);
        case ModeUrut.terlama:
          return a.waktuAmbil.compareTo(b.waktuAmbil);
        case ModeUrut.judulAsc:
          return a.judul.toLowerCase().compareTo(b.judul.toLowerCase());
        case ModeUrut.judulDesc:
          return b.judul.toLowerCase().compareTo(a.judul.toLowerCase());
      }
    });
    return salinan;
  }

  @override
  Widget build(BuildContext context) {
    final sedangMemuat = context.watch<DokumentasiProvider>().sedangMemuat;
    final provider = context.read<DokumentasiProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _modeSeleksi
              ? '${_terpilihIds.length} foto terpilih'
              : 'Dokumentasi Lapangan',
        ),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        leading: _modeSeleksi
            ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => setState(_terpilihIds.clear),
              )
            : null,
        actions: [
          if (_modeSeleksi)
            IconButton(
              icon: const Icon(Icons.delete),
              tooltip: 'Hapus foto terpilih',
              onPressed: () => _hapusTerpilih(context, provider),
            )
          else
            PopupMenuButton<ModeUrut>(
              initialValue: _modeUrut,
              tooltip: 'Urutkan foto',
              onSelected: (mode) => setState(() => _modeUrut = mode),
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: ModeUrut.terbaru,
                  child: Text('Waktu: Terbaru'),
                ),
                PopupMenuItem(
                  value: ModeUrut.terlama,
                  child: Text('Waktu: Terlama'),
                ),
                PopupMenuItem(
                  value: ModeUrut.judulAsc,
                  child: Text('Judul: A - Z'),
                ),
                PopupMenuItem(
                  value: ModeUrut.judulDesc,
                  child: Text('Judul: Z - A'),
                ),
              ],
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Cari judul foto...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                suffixIcon: _kataKunci.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _kataKunci = '');
                        },
                      ),
              ),
              onChanged: (value) => setState(() => _kataKunci = value),
            ),
          ),
          Expanded(
            child: Consumer<DokumentasiProvider>(
              builder: (context, prov, _) {
                if (prov.kosong) return const EmptyState();
                final daftarTampil = _saringDanUrutkan(prov.daftarFoto);
                if (daftarTampil.isEmpty) {
                  return const Center(child: Text('Foto tidak ditemukan.'));
                }
                return GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.85,
                  ),
                  itemCount: daftarTampil.length,
                  itemBuilder: (context, indeks) {
                    final foto = daftarTampil[indeks];
                    return _itemGaleri(context, prov, foto);
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: _modeSeleksi
          ? null
          : FloatingActionButton(
              onPressed:
                  sedangMemuat ? null : () => _tampilkanPilihanSumber(context),
              tooltip: 'Tambah foto',
              child: sedangMemuat
                  ? const CircularProgressIndicator()
                  : const Icon(Icons.add_a_photo),
            ),
    );
  }

  Widget _itemGaleri(
    BuildContext context,
    DokumentasiProvider provider,
    FotoDokumentasi foto,
  ) {
    final terpilih = _terpilihIds.contains(foto.id);

    final card = FotoCard(
      foto: foto,
      modeSeleksi: _modeSeleksi,
      terpilih: terpilih,
      onTap: () {
        if (_modeSeleksi) {
          setState(() {
            if (terpilih) {
              _terpilihIds.remove(foto.id);
            } else {
              _terpilihIds.add(foto.id);
            }
          });
        } else {
          _bukaDetail(context, foto);
        }
      },
      onLongPress: () {
        if (_modeSeleksi) {
          _tampilkanOpsi(context, provider, foto);
        } else {
          setState(() => _terpilihIds.add(foto.id));
        }
      },
    );

    if (_modeSeleksi) return card;

    return Dismissible(
      key: ValueKey(foto.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: Colors.red,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (_) => _konfirmasiHapus(context, foto),
      onDismissed: (_) {
        provider.hapusFoto(foto.id);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Foto "${foto.judul}" dihapus')),
        );
      },
      child: card,
    );
  }

  Future<void> _hapusTerpilih(
    BuildContext context,
    DokumentasiProvider provider,
  ) async {
    final jumlah = _terpilihIds.length;
    final yakin = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Hapus Foto Terpilih'),
            content: Text('Hapus $jumlah foto terpilih dari galeri?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Batal'),
              ),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Hapus'),
              ),
            ],
          ),
        ) ??
        false;

    if (!yakin) return;
    provider.hapusBanyak(Set<String>.from(_terpilihIds));
    setState(_terpilihIds.clear);
  }

  void _bukaDetail(BuildContext context, FotoDokumentasi foto) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DetailFotoScreen(foto: foto, pathFoto: foto.pathFoto),
      ),
    );
  }

  void _tampilkanOpsi(
    BuildContext context,
    DokumentasiProvider provider,
    FotoDokumentasi foto,
  ) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.visibility),
              title: const Text('Lihat Detail'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _bukaDetail(context, foto);
              },
            ),
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Ubah Judul'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _tampilkanDialogUbahJudul(context, provider, foto);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete),
              title: const Text('Hapus Foto'),
              onTap: () async {
                Navigator.of(sheetContext).pop();
                final yakin = await _konfirmasiHapus(context, foto);
                if (yakin) provider.hapusFoto(foto.id);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _tampilkanDialogUbahJudul(
    BuildContext context,
    DokumentasiProvider provider,
    FotoDokumentasi foto,
  ) async {
    final controller = TextEditingController(text: foto.judul);
    String? errorText;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Ubah Judul'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: InputDecoration(
              labelText: 'Judul foto',
              errorText: errorText,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () {
                final judulBaru = controller.text.trim();
                if (judulBaru.isEmpty) {
                  setDialogState(() => errorText = 'Judul tidak boleh kosong');
                  return;
                }
                context
                    .read<DokumentasiProvider>()
                    .ubahJudul(foto.id, judulBaru);
                Navigator.of(dialogContext).pop();
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
  }

  Future<bool> _konfirmasiHapus(
    BuildContext context,
    FotoDokumentasi foto,
  ) async {
    final hasil = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Foto'),
        content: Text('Hapus foto "${foto.judul}" dari galeri?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    return hasil ?? false;
  }

  void _tampilkanPilihanSumber(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Ambil dari Kamera'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _tambahFoto(context, dariKamera: true);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Pilih dari Galeri'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _tambahFoto(context, dariKamera: false);
              },
            ),
            ListTile(
              leading: const Icon(Icons.videocam),
              title: const Text('Pratinjau Kamera Langsung'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const KameraPreviewScreen(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _tambahFoto(
    BuildContext context, {
    required bool dariKamera,
  }) async {
    final status =
        dariKamera ? await mintaIzinKamera() : StatusIzin.diizinkan;
    if (!context.mounted) return;

    if (status == StatusIzin.ditolak) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Izin ditolak. Aktifkan izin untuk melanjutkan.'),
        ),
      );
      return;
    }
    if (status == StatusIzin.ditolakPermanen) {
      await _tampilkanDialogPengaturan(context);
      return;
    }

    final provider = context.read<DokumentasiProvider>();
    if (dariKamera) {
      await provider.tambahDariKamera();
    } else {
      await provider.tambahDariGaleri();
    }
  }

  Future<void> _tampilkanDialogPengaturan(BuildContext context) async {
    final buka = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Izin Diperlukan'),
        content: const Text(
          'Izin kamera/galeri ditolak permanen. '
          'Aktifkan izin melalui Pengaturan aplikasi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Nanti'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Buka Pengaturan'),
          ),
        ],
      ),
    );
    if (buka ?? false) await bukaPengaturanAplikasi();
  }
}