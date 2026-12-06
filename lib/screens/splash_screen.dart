import 'package:material_ui/material_ui.dart';

import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/bookshelf_illustration.dart';
import '../widgets/kerangka_auth.dart';

/// Layar awal: rak buku muncul satu per satu, logo, lalu tagline.
/// Setelah animasi DAN cek sesi selesai, pindah (fade) ke /home atau /login.
/// Rak dan logo terbang (Hero) ke posisinya di halaman Login.
class SplashScreen extends StatefulWidget {
  /// Opsional, untuk tes: pengganti cek sesi Supabase.
  final Future<bool> Function()? cekSesi;

  const SplashScreen({super.key, this.cekSesi});

  /// Lama animasi intro. Ditambah fade 300 ms tetap ≤ 1,8 detik.
  static const durasiIntro = Duration(milliseconds: 1400);

  /// Lama tampil keadaan akhir kalau animasi dimatikan sistem.
  static const jedaTanpaAnimasi = Duration(milliseconds: 300);

  /// Lama transisi fade ke halaman berikutnya.
  static const durasiFade = Duration(milliseconds: 300);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: SplashScreen.durasiIntro,
  );

  // Potongan linimasa (dalam ms dari 1400):
  // - rak: 0 → 890 (10 buku, jeda 60 ms, 350 ms per buku)
  // - logo: 300 → 750, fade + naik 8 px
  // - tagline: 800 → 1200, fade
  late final _rak = _potong(0, BookshelfIllustration.durasiMunculMs, null);
  late final _logo = _potong(300, 450, Curves.easeOutCubic);
  late final _tagline = _potong(800, 400, Curves.easeOut);

  bool _sudahMulai = false;

  Animation<double> _potong(int mulaiMs, int durasiMs, Curve? kurva) {
    final total = SplashScreen.durasiIntro.inMilliseconds;
    return CurvedAnimation(
      parent: _controller,
      curve: Interval(
        mulaiMs / total,
        ((mulaiMs + durasiMs) / total).clamp(0.0, 1.0),
        curve: kurva ?? Curves.linear,
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_sudahMulai) return;
    _sudahMulai = true;
    _jalankan(tanpaAnimasi: MediaQuery.disableAnimationsOf(context));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<bool> _cekSesi() async {
    final cek = widget.cekSesi;
    if (cek != null) return cek();
    return AuthService().currentSession != null;
  }

  /// Tunggu animasi minimal dan cek sesi (dua-duanya), lalu pindah halaman.
  Future<void> _jalankan({required bool tanpaAnimasi}) async {
    final Future<void> animasi;
    if (tanpaAnimasi) {
      _controller.value = 1;
      animasi = Future<void>.delayed(SplashScreen.jedaTanpaAnimasi);
    } else {
      animasi = _controller.forward();
    }

    final sesi = _cekSesi();
    await animasi;
    final adaSesi = await sesi;
    if (!mounted || AuthService.sedangRecovery) return;

    _pindah(adaSesi ? '/home' : '/login', tanpaAnimasi: tanpaAnimasi);
  }

  /// Ganti Splash dengan halaman [nama] memakai transisi fade.
  /// Builder diambil dari tabel `routes` MaterialApp supaya nama route dan
  /// halamannya tetap satu sumber (lihat main.dart).
  void _pindah(String nama, {required bool tanpaAnimasi}) {
    final navigator = Navigator.of(context);
    final builder = context
        .findAncestorWidgetOfExactType<MaterialApp>()
        ?.routes?[nama];
    if (builder == null) {
      navigator.pushReplacementNamed(nama);
      return;
    }

    navigator.pushReplacement(
      PageRouteBuilder<void>(
        settings: RouteSettings(name: nama),
        transitionDuration: tanpaAnimasi
            ? Duration.zero
            : SplashScreen.durasiFade,
        reverseTransitionDuration: SplashScreen.durasiFade,
        pageBuilder: (context, _, _) => builder(context),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.screenPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              HeroRak(skala: 0.8, progres: _rak),
              const SizedBox(height: 28),
              FadeTransition(
                opacity: _logo,
                child: AnimatedBuilder(
                  animation: _logo,
                  builder: (context, child) => Transform.translate(
                    offset: Offset(0, 8 * (1 - _logo.value)),
                    child: child,
                  ),
                  child: HeroLogo(gaya: AppText.logoSplash),
                ),
              ),
              const SizedBox(height: 8),
              FadeTransition(
                opacity: _tagline,
                child: Text(
                  'Catat bacaanmu, baca bersama.',
                  textAlign: TextAlign.center,
                  style: AppText.subtitle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
