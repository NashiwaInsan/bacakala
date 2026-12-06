import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/lupa_password_screen.dart';
import 'screens/auth/new_password_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/rak/rak_screen.dart';
import 'screens/rak/tambah_buku_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/stats/stats_screen.dart';
import 'screens/clubs/club_list_screen.dart';
import 'screens/clubs/club_form_screen.dart';
import 'services/auth_service.dart';
import 'theme/app_theme.dart';
import 'utils/navigasi_tab.dart';
import 'widgets/bottom_nav_bar.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Kunci ke portrait (berlaku di HP asli; di web tidak berpengaruh).
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // 1. Muat file .env (berisi URL dan kunci Supabase)
  // 2. Hubungkan ke Supabase
  String? errorSetup;
  try {
    await dotenv.load(fileName: '.env');
    await Supabase.initialize(
      url: dotenv.env['SUPABASE_URL'] ?? '',
      publishableKey: dotenv.env['SUPABASE_ANON_KEY'] ?? '',
    );
  } catch (e, st) {
    debugPrint('Gagal inisialisasi .env / Supabase: $e\n$st');
    errorSetup =
        'Isi SUPABASE_URL dan SUPABASE_ANON_KEY di file .env '
        'dengan data dari dashboard Supabase, lalu jalankan ulang aplikasi.';
  }

  runApp(BacakalaApp(errorSetup: errorSetup));
}

class BacakalaApp extends StatefulWidget {
  final String? errorSetup;
  const BacakalaApp({super.key, this.errorSetup});

  @override
  State<BacakalaApp> createState() => _BacakalaAppState();
}

class _BacakalaAppState extends State<BacakalaApp> {
  final _navKey = GlobalKey<NavigatorState>();
  StreamSubscription<AuthState>? _authSub;

  @override
  void initState() {
    super.initState();
    if (widget.errorSetup == null) {
      _authSub = AuthService().authStateChanges.listen((data) {
        if (data.event == AuthChangeEvent.passwordRecovery) {
          AuthService.sedangRecovery = true;
          _navKey.currentState?.pushNamedAndRemoveUntil(
            '/new-password',
            (_) => false,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  Widget _halamanAwal() => widget.errorSetup != null
      ? _SetupErrorPage(pesan: widget.errorSetup!)
      : const SplashScreen();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navKey,
      title: 'Bacakala',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      // Warna aplikasi di web (theme-color top bar browser/simulator).
      color: AppColors.primary,
      // Selalu mulai dari halaman awal (Splash), apa pun URL-nya. Tanpa ini,
      // membuka /#/home di web membuat HomeScreen dari URL DAN Splash membuka
      // /home lagi, sehingga ada dua Beranda.
      // (Flutter tidak mengizinkan `home` bersama onGenerateInitialRoutes,
      // jadi halaman awal didaftarkan sebagai route '/'.)
      onGenerateInitialRoutes: (_) => [
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: Navigator.defaultRouteName),
          builder: (_) => _halamanAwal(),
        ),
      ],
      routes: {
        // Jika .env belum diisi, tampilkan petunjuk (bukan crash)
        Navigator.defaultRouteName: (_) => _halamanAwal(),
        '/login': (_) => const LoginScreen(),
        '/lupa-password': (_) => const LupaPasswordScreen(),
        '/new-password': (_) => const NewPasswordScreen(),
        '/register': (_) => const RegisterScreen(),
        '/home': (_) => const HomeScreen(),
        '/profile': (_) => const ProfileScreen(showBottomNav: true),
        '/rak': (_) => const RakScreen(),
        '/rak/tambah': (_) => const TambahBukuScreen(),
        '/klub': (_) => const ClubListScreen(),
        '/klub/buat': (_) => const ClubFormScreen(),
        // Statistik → Rak lewat NavigasiTab supaya arahnya benar (ke kiri).
        '/statistik': (context) => StatsScreen(
              onStartSession: () => NavigasiTab.buka(
                context,
                dari: BottomNavBar.statistikIndex,
                ke: 1,
              ),
            ),
      },
    );
  }
}

class _SetupErrorPage extends StatelessWidget {
  final String pesan;
  const _SetupErrorPage({required this.pesan});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.screenPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('bacakala', style: AppText.logo),
              const SizedBox(height: 16),
              Text(pesan, textAlign: TextAlign.center, style: AppText.subtitle),
            ],
          ),
        ),
      ),
    );
  }
}
