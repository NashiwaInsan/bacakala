import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/book.dart';
import '../../models/home_summary.dart';
import '../../models/profile.dart';
import '../../services/auth_service.dart';
import '../../services/book_service.dart';
import '../../services/profile_service.dart';
import '../../services/stats_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/text_format.dart';
import '../../widgets/animasi_beranda.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../book_detail_screen.dart';
import 'home_content.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _auth = AuthService();
  final _profileService = ProfileService();
  final _bookService = BookService();
  final _statsService = StatsService();

  bool _loading = true;
  bool _sudahDimuat = false; // true setelah pemuatan pertama berhasil
  String? _error;
  Profile? _profile;
  Book? _book;
  int _selesai = 0;
  HomeSummary _ringkasan = HomeSummary.kosong;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Ambil semua data Beranda sekaligus: profil, buku yang sedang dibaca,
  /// jumlah buku selesai, dan ringkasan sesi membaca.
  ///
  /// Data lama tetap tampil selama memuat. Kalau gagal tapi data lama ada,
  /// cukup tampilkan SnackBar; layar error hanya untuk pemuatan pertama.
  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final hasil = await Future.wait<Object?>([
        _profileService.getMyProfile(),
        _bookService.getCurrentlyReading(),
        _bookService.countFinishedThisYear(),
        // Ringkasan boleh gagal sendiri (mis. fungsi SQL belum dijalankan):
        // Beranda tetap tampil dengan angka 0.
        _statsService.getHomeSummary().catchError((Object e) {
          debugPrint('Ringkasan Beranda gagal dimuat: $e');
          return HomeSummary.kosong;
        }),
      ]);
      if (!mounted) return;
      setState(() {
        _profile = hasil[0] as Profile?;
        _book = hasil[1] as Book?;
        _selesai = hasil[2] as int;
        _ringkasan = hasil[3] as HomeSummary;
        _sudahDimuat = true;
      });
    } catch (e) {
      if (!mounted) return;
      final pesan = ServiceException.from(e).message;
      if (_sudahDimuat) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text('Gagal memuat ulang: $pesan')));
      } else {
        setState(() => _error = pesan);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Buka halaman lalu muat ulang Beranda saat kembali.
  Future<void> _bukaLaluMuatUlang(Future<Object?> Function() buka) async {
    await buka();
    if (mounted) _load();
  }

  void _segeraHadir() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Segera hadir')));
  }

  /// Nama depan berhuruf kapital dari profil, atau dari email sebagai cadangan.
  String get _namaDepan {
    final dariProfil = _profile?.namaDepan ?? '';
    if (dariProfil.isNotEmpty) return dariProfil;
    final email = _profile?.email ?? '';
    return namaDariEmail(
      email.isNotEmpty ? email : (_auth.currentUser?.email ?? ''),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: BottomNavBar(
        currentIndex: 0,
        onTap: (i) async {
          if (i == 1) {
            // Muat ulang saat kembali, supaya buku baru dari Rak ikut tampil.
            await _bukaLaluMuatUlang(
              () => Navigator.pushNamed(context, '/rak'),
            );
          } else if (i == 4) {
            // Muat ulang supaya nama atau foto baru langsung tampil.
            await _bukaLaluMuatUlang(
              () => Navigator.pushNamed(context, '/profile'),
            );
          } else if (i != 0) {
            _segeraHadir();
          }
        },
      ),
      // Status bar hijau dengan ikon/jam putih (HP asli). Latar hijau setinggi
      // inset atas; konten tetap di bawahnya seperti sebelumnya.
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          // Harus hijau, bukan transparan: di web Flutter memakai nilai ini
          // sebagai meta theme-color, yang dibaca Mobile Simulator untuk
          // warna status bar. Transparan membuatnya tampil hitam.
          statusBarColor: AppColors.primary,
          statusBarIconBrightness: Brightness.light, // Android
          statusBarBrightness: Brightness.dark, // iOS
        ),
        child: Column(
          children: [
            Container(
              height: MediaQuery.paddingOf(context).top,
              color: AppColors.primary,
            ),
            Expanded(
              child: SafeArea(
                top: false,
                // Izinkan tarik-untuk-refresh dengan mouse/trackpad di web,
                // bukan hanya sentuhan.
                child: ScrollConfiguration(
                  behavior: ScrollConfiguration.of(context).copyWith(
                    dragDevices: {
                      PointerDeviceKind.touch,
                      PointerDeviceKind.mouse,
                      PointerDeviceKind.trackpad,
                      PointerDeviceKind.stylus,
                    },
                  ),
                  child: RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: _load,
                    child: _buildBody(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    // Loading pertama kali
    if (_loading && !_sudahDimuat && _error == null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 240),
          Center(child: CircularProgressIndicator(color: AppColors.primary)),
        ],
      );
    }

    // Gagal memuat: pesan ramah + tombol coba lagi (tetap bisa tarik untuk refresh)
    if (_error != null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSizes.screenPadding),
        children: [
          const SizedBox(height: 120),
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
        ],
      );
    }

    final target = (_profile?.targetTahunan ?? 0) > 0
        ? _profile!.targetTahunan!
        : 12; // target 0/null -> 12

    // Animasi masuk dimiliki widget ini (per instance): diputar sekali saat
    // Beranda pertama tampil dengan data, setelah transisi halaman selesai.
    // Refresh dan kembali dari halaman yang di-push tidak memutarnya ulang
    // karena widget ini tetap hidup.
    return MasukSetelahTransisi(
      durasi: HomeContent.durasiMasuk,
      builder: (context, masuk) => HomeContent(
        namaDepan: _namaDepan,
        avatarUrl: _profile?.avatarUrl,
        book: _book,
        selesai: _selesai,
        target: target,
        ringkasan: _ringkasan,
        masuk: masuk,
        onContinue: () {
          final book = _book;
          if (book == null) return;
          // Muat ulang setelah kembali dari detail/sesi membaca, supaya
          // halaman terakhir dan ringkasan sesi ikut berubah.
          _bukaLaluMuatUlang(
            () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    BookDetailScreen(bookId: book.id, initialBook: book),
              ),
            ),
          );
        },
      ),
    );
  }
}
