import 'package:material_ui/material_ui.dart';

import 'package:bacakala/models/book.dart';
import 'package:bacakala/screens/notes/note_form_screen.dart';
import 'package:bacakala/screens/rak/tambah_buku_screen.dart';
import 'package:bacakala/services/auth_service.dart';
import 'package:bacakala/services/book_service.dart';
import 'package:bacakala/services/reading_session_service.dart';
import 'package:bacakala/theme/app_theme.dart';
import 'package:bacakala/widgets/note_list_tab.dart';
import 'package:bacakala/widgets/progress_bar.dart';
import 'package:bacakala/widgets/reading_history_tab.dart';
import 'package:bacakala/screens/session/reading_session_screen.dart';

enum _BookDetailAction { edit, delete }

class BookDetailScreen extends StatefulWidget {
  final String bookId;

  /// Opsional: data awal agar tampilan langsung muncul sambil memuat data terbaru.
  final Book? initialBook;

  const BookDetailScreen({
    super.key,
    required this.bookId,
    this.initialBook,
  });

  @override
  State<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends State<BookDetailScreen> {
  final _bookService = BookService();
  final _readingSessionService = ReadingSessionService();
  final _notesKey = GlobalKey<NoteListTabState>();

  Book? _book;
  bool _loading = true;
  bool _isDeleting = false;
  int _historyRevision = 0;
  String? _error;

  /// Jumlah catatan untuk label tab, diisi oleh NoteListTab.
  int? _jumlahCatatan;

  @override
  void initState() {
    super.initState();
    _book = widget.initialBook;
    _loadBook();
  }

  Future<void> _loadBook() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final data = await _bookService.getBookById(widget.bookId);
      if (!mounted) return;
      setState(() => _book = data);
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

  Future<void> _onMenuAction(_BookDetailAction action) async {
    if (_isDeleting || _book == null) return;
    switch (action) {
      case _BookDetailAction.edit:
        await _editBook();
      case _BookDetailAction.delete:
        await _deleteBook();
    }
  }

  Future<void> _editBook() async {
    final book = _book;
    if (book == null) return;

    final hasil = await Navigator.push<TambahBukuHasil>(
      context,
      MaterialPageRoute(
        builder: (_) => TambahBukuScreen(buku: book),
      ),
    );

    if (hasil == null || !mounted) return;

    _snack(
      hasil.sampulGagal
          ? 'Perubahan disimpan, tapi sampul baru gagal diunggah'
          : 'Perubahan disimpan',
    );
    await _loadBook();
  }

  Future<void> _deleteBook() async {
    final book = _book;
    if (book == null || _isDeleting) return;

    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus buku?'),
        content: Text(
          '"${book.judul}" akan dihapus dari rak, termasuk riwayat membaca dan '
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

    setState(() => _isDeleting = true);

    try {
      await _bookService.deleteBook(widget.bookId);
      if (!mounted) return;
      Navigator.pop(context, true);
    } on ServiceException catch (e) {
      if (!mounted) return;
      setState(() => _isDeleting = false);
      _snack(e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isDeleting = false);
      _snack('Gagal menghapus buku, coba lagi');
    }
  }

  Future<void> _mulaiMembaca(Book book) async {
  final tersimpan = await Navigator.push<bool>(
    context,
    MaterialPageRoute(
      builder: (_) => ReadingSessionScreen(book: book),
    ),
  );
  if (tersimpan == true) {
    _historyRevision++;
    _loadBook();
  }
}

  /// Membuka Form Catatan, lalu memuat ulang tab Catatan jika ada perubahan.
  Future<void> _tambahCatatan(Book book) async {
    final hasil = await Navigator.push<NoteFormResult>(
      context,
      MaterialPageRoute(
        builder: (_) => NoteFormScreen(
          bookId: widget.bookId,
          bookTitle: book.judul,
          lastPage: book.halamanTerakhir,
          totalPages: book.totalHalaman,
        ),
      ),
    );
    if (hasil != null) _notesKey.currentState?.reload();
  }

  String _labelStatus(String status) {
    switch (status) {
      case 'sedang_dibaca':
        return 'Sedang Dibaca';
      case 'selesai':
        return 'Selesai';
      default:
        return 'Ingin Dibaca';
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text('Detail Buku', style: AppText.bodyStrong),
          backgroundColor: Colors.transparent,
          elevation: 0,
          actions: [
            if (_isDeleting)
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              )
            else if (_book != null)
              PopupMenuButton<_BookDetailAction>(
                tooltip: 'Pilihan buku',
                onSelected: _onMenuAction,
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: _BookDetailAction.edit,
                    child: Row(
                      children: [
                        const Icon(Icons.edit_outlined, size: 20),
                        const SizedBox(width: 12),
                        Text('Edit buku', style: AppText.bodyStrong),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: _BookDetailAction.delete,
                    child: Row(
                      children: [
                        const Icon(
                          Icons.delete_outline,
                          size: 20,
                          color: AppColors.danger,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Hapus buku',
                          style: AppText.bodyStrong.copyWith(
                            color: AppColors.danger,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
          ],
        ),
        body: SafeArea(
          child: _buildBody(),
        ),
      ),
    );
  }

  Widget _buildBody() {
    // Loading awal jika belum ada data sama sekali
    if (_loading && _book == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    // Error jika gagal memuat dan tidak ada data awal
    if (_error != null && _book == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.screenPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_outlined,
                size: 48,
                color: AppColors.textHint,
              ),
              const SizedBox(height: 16),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: AppText.bodyStrong,
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: _loadBook,
                child: Text('Coba lagi', style: AppText.link),
              ),
            ],
          ),
        ),
      );
    }

    final book = _book!;

    final content = NestedScrollView(
      headerSliverBuilder: (context, innerBoxIsScrolled) => [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildBookHeader(book),
                const SizedBox(height: 20),
                _buildProgressCard(book),
                const SizedBox(height: 16),
                _buildActions(book),
              ],
            ),
          ),
        ),
        SliverPersistentHeader(
          pinned: true,
          delegate: _TabBarDelegate(
            TabBar(
              labelColor: AppColors.primary,
              unselectedLabelColor: AppColors.textHint,
              indicatorColor: AppColors.primary,
              labelStyle: AppText.bodyStrong,
              tabs: [
                const Tab(text: 'Riwayat'),
                Tab(
                  text: _jumlahCatatan == null
                      ? 'Catatan'
                      : 'Catatan $_jumlahCatatan',
                ),
              ],
            ),
          ),
        ),
      ],
      body: TabBarView(
        children: [
          ReadingHistoryTab(
            key: ValueKey((widget.bookId, _historyRevision)),
            bookId: widget.bookId,
            loadSessions: _readingSessionService.getSessionsByBook,
            emptyState: _buildEmptyTab(
              icon: Icons.history_rounded,
              judul: 'Belum ada riwayat membaca',
              deskripsi:
                  'Riwayat sesi membacamu untuk buku ini akan muncul di sini.',
            ),
          ),
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: NoteListTab(
              key: _notesKey,
              bookId: widget.bookId,
              bookTitle: book.judul,
              lastPage: book.halamanTerakhir,
              totalPages: book.totalHalaman,
              onCountChanged: (jumlah) {
                if (mounted) setState(() => _jumlahCatatan = jumlah);
              },
            ),
          ),
        ],
      ),
    );

    if (_isDeleting) {
      return Column(
        children: [
          const LinearProgressIndicator(
            color: AppColors.primary,
            backgroundColor: AppColors.primarySoft,
          ),
          Expanded(
            child: IgnorePointer(
              ignoring: true,
              child: content,
            ),
          ),
        ],
      );
    }

    return content;
  }

  /// Tombol Mulai/Lanjutkan Membaca dan + Catatan (Bab 2.2.4 poin 2).
  Widget _buildActions(Book book) {
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));

    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              onPressed: () => _mulaiMembaca(book),
              icon: const Icon(Icons.menu_book_rounded, size: 20),
              label: Text(
                book.halamanTerakhir > 0 ? 'Lanjutkan Membaca' : 'Mulai Membaca',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.white,
                shape: shape,
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          height: 48,
          child: OutlinedButton.icon(
            onPressed: () => _tambahCatatan(book),
            icon: const Icon(Icons.add, size: 20),
            label: const Text('Catatan'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 48),
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primary),
              shape: shape,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBookHeader(Book book) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Cover Buku
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 100,
            height: 145,
            color: AppColors.primarySoft,
            child: book.coverUrl != null
                ? Image.network(
                    book.coverUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => _coverPlaceholder(),
                  )
                : _coverPlaceholder(),
          ),
        ),
        const SizedBox(width: 16),
        // Info Buku
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _labelStatus(book.status),
                  style: AppText.hintStrong.copyWith(color: AppColors.primary),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                book.judul,
                style: AppText.bodyStrong.copyWith(fontSize: 18),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              Text(
                book.penulis,
                style: AppText.body,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 10),
              Text(
                '${book.totalHalaman} halaman',
                style: AppText.hintStrong,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _coverPlaceholder() {
    return const Center(
      child: Icon(
        Icons.book_outlined,
        size: 36,
        color: AppColors.primary,
      ),
    );
  }

  Widget _buildProgressCard(Book book) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppSizes.radiusCard),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Progres Membaca', style: AppText.bodyStrong),
              Text(
                '${book.persen}%',
                style: AppText.bodyStrong.copyWith(color: AppColors.primary),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Pakai ulang widgets/progress_bar.dart
          ProgressBar(value: book.progres, height: 8),
          const SizedBox(height: 8),
          Text(
            'Halaman ${book.halamanTerakhir} dari ${book.totalHalaman}',
            style: AppText.body,
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyTab({
    required IconData icon,
    required String judul,
    required String deskripsi,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: AppColors.textHint),
            const SizedBox(height: 12),
            Text(judul, style: AppText.bodyStrong, textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(deskripsi, style: AppText.body, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class _TabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  _TabBarDelegate(this.tabBar);

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: tabBar,
    );
  }

  // Dibangun ulang agar angka di label tab Catatan ikut berubah.
  @override
  bool shouldRebuild(covariant _TabBarDelegate oldDelegate) =>
      oldDelegate.tabBar != tabBar;
}