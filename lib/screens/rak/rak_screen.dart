import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../models/book.dart';
import '../../services/auth_service.dart';
import '../../services/book_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/book_cover.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../book_detail_screen.dart';
import 'tambah_buku_screen.dart';

/// Status buku di rak: (nilai di database, label di layar).
const statusRak = <(String, String)>[
  ('ingin_dibaca', 'Ingin dibaca'),
  ('sedang_dibaca', 'Sedang dibaca'),
  ('selesai', 'Selesai'),
];

/// Opsi pengurutan buku di rak.
enum UrutanBuku {
  terbaru('Terbaru'),
  judulAz('Judul (A-Z)'),
  judulZa('Judul (Z-A)'),
  penulis('Penulis (A-Z)'),
  halaman('Halaman Terbanyak');

  final String label;
  const UrutanBuku(this.label);
}

/// Layar Rak Buku: semua buku milik user, dikelompokkan per status.
class RakScreen extends StatefulWidget {
  const RakScreen({super.key});

  @override
  State<RakScreen> createState() => _RakScreenState();
}

class _RakScreenState extends State<RakScreen> {
  final _service = BookService();
  final _cariCtrl = TextEditingController();

  List<Book> _buku = [];
  bool _loading = true;
  String? _error;
  int _tab = 1; // default: Sedang dibaca
  String _kataCari = '';
  UrutanBuku _urutan = UrutanBuku.terbaru;
  Map<String, int> _posisiLama = {};
  int _sortAnimKey = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _cariCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    _posisiLama.clear();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final buku = await _service.getAllBooks();
      if (!mounted) return;
      setState(() => _buku = buku);
    } on ServiceException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _snack(String pesan) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(pesan)));
  }

  /// Buka Tambah buku. Setelah tersimpan: pindah ke tab status buku baru,
  /// beri tahu pengguna, lalu muat ulang rak.
  Future<void> _bukaTambah() async {
    final hasil = await Navigator.of(context)
        .pushNamed<TambahBukuHasil>('/rak/tambah');
    if (hasil == null || !mounted) return;

    final tab = statusRak.indexWhere((s) => s.$1 == hasil.buku.status);
    _cariCtrl.clear();
    setState(() {
      if (tab >= 0) _tab = tab;
      _kataCari = '';
    });
    _snack(
      hasil.sampulGagal
          ? 'Buku ditambahkan ke rak, tapi sampul gagal diunggah'
          : 'Buku ditambahkan ke rak',
    );
    await _load();
  }

  /// Buka Detail Buku, lalu muat ulang rak karena progres atau catatan
  /// bisa berubah dari sana.
  Future<void> _bukaDetail(Book b) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BookDetailScreen(bookId: b.id, initialBook: b),
      ),
    );
    if (mounted) await _load();
  }

  void _onNavTap(int i) {
    switch (i) {
      case 0:
        Navigator.of(context).pushNamedAndRemoveUntil('/home', (_) => false);
      case 1:
        break; // sudah di Rak
      case 4:
        Navigator.of(context).pushReplacementNamed('/profile');
      default:
        // Klub (2) dan Statistik (3) ditangani langsung oleh BottomNavBar.
        _snack('Segera hadir');
    }
  }

  /// Menu aksi untuk satu buku: edit atau hapus.
  Future<void> _bukaMenu(Book b) async {
    final aksi = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.card,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.screenPadding,
                0,
                AppSizes.screenPadding,
                8,
              ),
              child: Text(
                b.judul,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppText.caption,
              ),
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: Text('Edit buku', style: AppText.bodyStrong),
              onTap: () => Navigator.pop(context, 'edit'),
            ),
            ListTile(
              leading: const Icon(
                Icons.delete_outline,
                color: AppColors.danger,
              ),
              title: Text(
                'Hapus buku',
                style: AppText.bodyStrong.copyWith(color: AppColors.danger),
              ),
              onTap: () => Navigator.pop(context, 'hapus'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (aksi == null || !mounted) return;
    if (aksi == 'edit') {
      await _bukaEdit(b);
    } else {
      await _hapus(b);
    }
  }

  Future<void> _bukaEdit(Book b) async {
    final hasil = await Navigator.of(context).push<TambahBukuHasil>(
      MaterialPageRoute(builder: (_) => TambahBukuScreen(buku: b)),
    );
    if (hasil == null || !mounted) return;

    // Ikut pindah ke tab status terbaru supaya bukunya tetap terlihat.
    final tab = statusRak.indexWhere((s) => s.$1 == hasil.buku.status);
    if (tab >= 0) setState(() => _tab = tab);
    _snack(
      hasil.sampulGagal
          ? 'Perubahan disimpan, tapi sampul baru gagal diunggah'
          : 'Perubahan disimpan',
    );
    await _load();
  }

  Future<void> _hapus(Book b) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus buku?'),
        content: Text(
          '"${b.judul}" akan dihapus dari rak, termasuk riwayat membaca dan '
          'catatannya. Tindakan ini tidak bisa dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (yakin != true || !mounted) return;

    try {
      await _service.deleteBook(b.id);
    } on ServiceException catch (e) {
      if (mounted) _snack(e.message);
      return;
    }
    if (!mounted) return;
    setState(() => _buku = _buku.where((x) => x.id != b.id).toList());
    _snack('Buku dihapus dari rak');
    await _load();
  }

  // --- Data turunan ---

  int _jumlah(String status) => _buku.where((b) => b.status == status).length;

  List<Book> get _bukuTampil {
    final status = statusRak[_tab].$1;
    final list = _buku
        .where(
          (b) =>
              b.status == status &&
              (_kataCari.isEmpty ||
                  b.judul.toLowerCase().contains(_kataCari) ||
                  b.penulis.toLowerCase().contains(_kataCari)),
        )
        .toList();

    switch (_urutan) {
      case UrutanBuku.terbaru:
        list.sort((a, b) {
          final tA = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final tB = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          return tB.compareTo(tA);
        });
      case UrutanBuku.judulAz:
        list.sort(
          (a, b) => a.judul.toLowerCase().compareTo(b.judul.toLowerCase()),
        );
      case UrutanBuku.judulZa:
        list.sort(
          (a, b) => b.judul.toLowerCase().compareTo(a.judul.toLowerCase()),
        );
      case UrutanBuku.penulis:
        list.sort(
          (a, b) => a.penulis.toLowerCase().compareTo(b.penulis.toLowerCase()),
        );
      case UrutanBuku.halaman:
        list.sort((a, b) => b.totalHalaman.compareTo(a.totalHalaman));
    }

    return list;
  }

  static const _bulan = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', //
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];

  /// Mis. "2 Nov", atau "2 Nov 2025" jika bukan tahun ini.
  static String _tanggalSingkat(DateTime t) {
    final lokal = t.toLocal();
    final teks = '${lokal.day} ${_bulan[lokal.month - 1]}';
    return lokal.year == DateTime.now().year ? teks : '$teks ${lokal.year}';
  }

  String _keterangan(Book b) {
    switch (b.status) {
      case 'selesai':
        final t = b.tanggalSelesaiTampil;
        return t == null ? 'Selesai' : 'Selesai ${_tanggalSingkat(t)}';
      case 'sedang_dibaca':
        return 'Hal. ${b.halamanTerakhir} / ${b.totalHalaman} · ${b.persen}%';
      default:
        return b.penulis;
    }
  }

  // --- Tampilan ---

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: BottomNavBar(currentIndex: 1, onTap: _onNavTap),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _bukaTambah,
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.white,
        elevation: 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusCard),
        ),
        icon: const Icon(Icons.add, size: 26),
        label: Text('Tambah buku', style: AppText.button),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.screenPadding,
                21,
                AppSizes.screenPadding,
                0,
              ),
              child: _buildHeader(),
            ),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.screenPadding,
              ),
              child: _buildCari(),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.screenPadding,
              ),
              child: _buildTab(),
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.primary,
                onRefresh: _load,
                child: _buildIsi(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(child: Text('Rak Buku', style: AppText.display)),
        if (!_loading || _buku.isNotEmpty)
          Text('${_buku.length} buku', style: AppText.body),
      ],
    );
  }

  OutlineInputBorder _pil(Color warna) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(100),
    borderSide: BorderSide(color: warna, width: 1.5),
  );

  Widget _buildCari() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _cariCtrl,
            style: AppText.input,
            textInputAction: TextInputAction.search,
            onChanged: (v) => setState(() {
              _kataCari = v.trim().toLowerCase();
              _posisiLama.clear();
            }),
            decoration: InputDecoration(
              hintText: 'Cari judul atau penulis',
              contentPadding: const EdgeInsets.symmetric(vertical: 13),
              prefixIcon: const Padding(
                padding: EdgeInsets.only(left: 16, right: 10),
                child: Icon(
                  Icons.search,
                  size: 24,
                  color: AppColors.textSecondary,
                ),
              ),
              prefixIconConstraints: const BoxConstraints(minWidth: 48),
              suffixIcon: _kataCari.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Hapus pencarian',
                      icon: const Icon(
                        Icons.close,
                        color: AppColors.textSecondary,
                      ),
                      onPressed: () {
                        _cariCtrl.clear();
                        setState(() {
                          _kataCari = '';
                          _posisiLama.clear();
                        });
                      },
                    ),
              border: _pil(AppColors.border),
              enabledBorder: _pil(AppColors.border),
              focusedBorder: _pil(AppColors.primary),
            ),
          ),
        ),
        const SizedBox(width: 10),
        PopupMenuButton<UrutanBuku>(
          tooltip: 'Urutkan buku',
          onSelected: (u) {
            if (u == _urutan) return;
            final mapPosisi = <String, int>{};
            final daftar = _bukuTampil;
            for (var i = 0; i < daftar.length; i++) {
              mapPosisi[daftar[i].id] = i;
            }
            setState(() {
              _posisiLama = mapPosisi;
              _urutan = u;
              _sortAnimKey++;
            });
          },
          itemBuilder: (context) => [
            for (final u in UrutanBuku.values)
              PopupMenuItem(
                value: u,
                child: Row(
                  children: [
                    Icon(
                      _urutan == u
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      size: 18,
                      color: _urutan == u
                          ? AppColors.primary
                          : AppColors.textHint,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      u.label,
                      style: _urutan == u
                          ? AppText.bodyStrong.copyWith(color: AppColors.primary)
                          : AppText.body,
                    ),
                  ],
                ),
              ),
          ],
          child: Container(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.border, width: 1.5),
            ),
            child: const Icon(
              Icons.swap_vert_rounded,
              color: AppColors.textSecondary,
              size: 24,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTab() {
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border, width: 1.5)),
      ),
      child: Row(
        children: [
          for (var i = 0; i < statusRak.length; i++)
            Expanded(child: _tabItem(i)),
        ],
      ),
    );
  }

  Widget _tabItem(int i) {
    final aktif = i == _tab;
    final (status, label) = statusRak[i];
    return InkWell(
      onTap: () => setState(() {
        _tab = i;
        _posisiLama.clear();
      }),
      child: Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Center(
          child: IntrinsicWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: label,
                          style: aktif
                              ? AppText.tabActive
                              : AppText.tabInactive,
                        ),
                        TextSpan(
                          text: '  ${_jumlah(status)}',
                          style: aktif ? AppText.tabActive : AppText.tabCount,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  height: 3,
                  decoration: BoxDecoration(
                    color: aktif ? AppColors.primary : Colors.transparent,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(3),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Daftar yang bisa ditarik untuk refresh, berisi [children] di tengah.
  Widget _pesan(List<Widget> children) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSizes.screenPadding,
        72,
        AppSizes.screenPadding,
        AppSizes.screenPadding,
      ),
      children: children,
    );
  }

  Widget _buildIsi() {
    if (_loading && _buku.isEmpty && _error == null) {
      return _pesan(const [
        SizedBox(height: 60),
        Center(child: CircularProgressIndicator(color: AppColors.primary)),
      ]);
    }

    if (_error != null) {
      return _pesan([
        const Icon(
          Icons.cloud_off_outlined,
          size: 48,
          color: AppColors.textHint,
        ),
        const SizedBox(height: 16),
        Text(_error!, textAlign: TextAlign.center, style: AppText.bodyStrong),
        const SizedBox(height: 16),
        Center(
          child: TextButton(
            onPressed: _load,
            child: Text('Coba lagi', style: AppText.link),
          ),
        ),
      ]);
    }

    if (_jumlah(statusRak[_tab].$1) == 0) {
      return _pesan([
        const Icon(
          Icons.auto_stories_outlined,
          size: 44,
          color: AppColors.textHint,
        ),
        const SizedBox(height: 12),
        Text(
          'Belum ada buku di rak ini',
          textAlign: TextAlign.center,
          style: AppText.bodyStrong,
        ),
        const SizedBox(height: 4),
        Text(
          'Tambahkan buku supaya rakmu mulai terisi.',
          textAlign: TextAlign.center,
          style: AppText.caption,
        ),
        const SizedBox(height: 12),
        Center(
          child: TextButton.icon(
            onPressed: _bukaTambah,
            icon: const Icon(Icons.add, color: AppColors.primary),
            label: Text('Tambah buku', style: AppText.link),
          ),
        ),
      ]);
    }

    final buku = _bukuTampil;
    if (buku.isEmpty) {
      return _pesan([
        const Icon(Icons.search_off, size: 44, color: AppColors.textHint),
        const SizedBox(height: 12),
        Text(
          'Tidak ada judul yang cocok',
          textAlign: TextAlign.center,
          style: AppText.bodyStrong,
        ),
      ]);
    }

    // Grid 3 kolom dibuat per baris supaya tinggi item mengikuti isinya
    // (judul 1 atau 2 baris) dan tidak overflow.
    const kolom = 3;
    final jumlahBaris = (buku.length / kolom).ceil();
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      // Ruang bawah supaya baris terakhir tidak tertutup tombol Tambah buku
      padding: const EdgeInsets.fromLTRB(
        AppSizes.screenPadding,
        20,
        AppSizes.screenPadding,
        100,
      ),
      itemCount: jumlahBaris,
      itemBuilder: (context, baris) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 22),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var j = 0; j < kolom; j++) ...[
                if (j > 0) const SizedBox(width: 16),
                Expanded(
                  child: baris * kolom + j < buku.length
                      ? _itemBukuAnimasi(
                          buku[baris * kolom + j],
                          baris * kolom + j,
                          kolom,
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _itemBukuAnimasi(Book b, int index, int kolom) {
    final oldIndex = _posisiLama[b.id];
    Offset awal = Offset.zero;

    if (oldIndex != null && oldIndex != index) {
      final oldCol = oldIndex % kolom;
      final oldRow = oldIndex ~/ kolom;
      final newCol = index % kolom;
      final newRow = index ~/ kolom;

      final dx = (oldCol - newCol).toDouble();
      final dy = (oldRow - newRow).toDouble();
      awal = Offset(
        dx * 1.15,
        (dy * 1.12).clamp(-3.0, 3.0),
      );
    }

    final child = _itemBuku(b);

    if (awal == Offset.zero) {
      return child;
    }

    final jarakAwal = awal.distance;

    return TweenAnimationBuilder<Offset>(
      key: ValueKey('sort_${_sortAnimKey}_${b.id}'),
      tween: Tween<Offset>(begin: awal, end: Offset.zero),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
      builder: (context, offset, child) {
        final progress = jarakAwal > 0
            ? (1.0 - (offset.distance / jarakAwal)).clamp(0.0, 1.0)
            : 1.0;
        final scale = 1.0 + math.sin(progress * math.pi) * 0.04;
        return FractionalTranslation(
          translation: offset,
          child: Transform.scale(
            scale: scale,
            child: child,
          ),
        );
      },
      child: child,
    );
  }

  Widget _itemBuku(Book b) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Tekan lama sampul juga membuka menu edit/hapus.
        GestureDetector(
          onLongPress: () => _bukaMenu(b),
          child: BookCover(book: b, onTap: () => _bukaDetail(b)),
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                b.judul,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppText.gridTitle,
              ),
            ),
            Semantics(
              button: true,
              label: 'Opsi buku ${b.judul}',
              child: InkResponse(
                onTap: () => _bukaMenu(b),
                radius: 18,
                child: const Padding(
                  padding: EdgeInsets.only(left: 2, bottom: 6),
                  child: Icon(
                    Icons.more_vert,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          _keterangan(b),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppText.gridCaption,
        ),
      ],
    );
  }
}
