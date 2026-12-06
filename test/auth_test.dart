import 'package:bacakala/screens/auth/login_screen.dart';
import 'package:bacakala/screens/auth/register_screen.dart';
import 'package:bacakala/screens/splash_screen.dart';
import 'package:bacakala/theme/app_theme.dart';
import 'package:bacakala/widgets/kerangka_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget halaman) =>
    MaterialApp(theme: AppTheme.light, home: halaman);

/// Kolom isian ke-[i] (0 = paling atas).
Finder _kolom(int i) => find.byType(TextField).at(i);

bool _tersembunyi(WidgetTester tester, int i) =>
    tester.widget<TextField>(_kolom(i)).obscureText;

class _Perangkat {
  final String nama;
  final Size layar;
  final double atas;
  final double bawah;
  const _Perangkat(this.nama, this.layar, this.atas, this.bawah);
}

const _perangkat = [
  _Perangkat('Android 360 × 640', Size(360, 640), 24, 0),
  _Perangkat('iPhone SE', Size(375, 667), 20, 0),
  _Perangkat('iPhone 14 Pro', Size(393, 852), 59, 34),
  _Perangkat('iPhone 15 Pro Max', Size(430, 932), 59, 34),
];

Future<void> _pasangLayar(
  WidgetTester tester,
  _Perangkat p, {
  double keyboard = 0,
}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = p.layar;
  tester.view.padding = FakeViewPadding(top: p.atas, bottom: p.bawah);
  tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
  addTearDown(tester.view.reset);
}

void main() {
  group('Login', () {
    testWidgets('email tidak valid: error tampil di bawah kolom Email, '
        'bukan SnackBar', (tester) async {
      await tester.pumpWidget(_app(const LoginScreen()));
      await tester.pumpAndSettle();

      await tester.enterText(_kolom(0), 'bukan-email');
      await tester.enterText(_kolom(1), 'rahasia123');
      await tester.ensureVisible(find.text('Masuk'));
      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();

      final error = find.text('Format email tidak valid');
      expect(error, findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      // Letaknya di bawah kolom Email dan di atas kolom Kata sandi.
      final yError = tester.getTopLeft(error).dy;
      expect(yError, greaterThan(tester.getBottomLeft(_kolom(0)).dy));
      expect(yError, lessThan(tester.getTopLeft(_kolom(1)).dy));

      // Error hilang begitu emailnya diperbaiki.
      await tester.enterText(_kolom(0), 'rani@mail.com');
      await tester.pumpAndSettle();
      expect(error, findsNothing);
    });

    testWidgets('kolom kosong: error wajib diisi untuk keduanya', (
      tester,
    ) async {
      await tester.pumpWidget(_app(const LoginScreen()));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Masuk'));
      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();

      expect(find.text('Email wajib diisi'), findsOneWidget);
      expect(find.text('Kata sandi wajib diisi'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('ikon mata menampilkan dan menyembunyikan kata sandi', (
      tester,
    ) async {
      await tester.pumpWidget(_app(const LoginScreen()));
      await tester.pumpAndSettle();

      expect(_tersembunyi(tester, 0), isFalse); // email
      expect(_tersembunyi(tester, 1), isTrue);

      await tester.tap(find.byTooltip('Tampilkan kata sandi'));
      await tester.pump();
      expect(_tersembunyi(tester, 1), isFalse);

      await tester.tap(find.byTooltip('Sembunyikan kata sandi'));
      await tester.pump();
      expect(_tersembunyi(tester, 1), isTrue);
    });
  });

  group('Register', () {
    testWidgets('ikon mata menampilkan dan menyembunyikan kata sandi', (
      tester,
    ) async {
      await tester.pumpWidget(_app(const RegisterScreen()));
      await tester.pumpAndSettle();

      expect(_tersembunyi(tester, 2), isTrue);
      await tester.tap(find.byTooltip('Tampilkan kata sandi'));
      await tester.pump();
      expect(_tersembunyi(tester, 2), isFalse);
    });

    testWidgets('indikator "Minimal 8 karakter" berubah saat teks ≥ 8', (
      tester,
    ) async {
      await tester.pumpWidget(_app(const RegisterScreen()));
      await tester.pumpAndSettle();

      Color? warnaSyarat() =>
          tester.widget<Text>(find.text('Minimal 8 karakter')).style?.color;

      expect(warnaSyarat(), AppColors.textHint);

      await tester.enterText(_kolom(2), '1234567');
      await tester.pumpAndSettle();
      expect(warnaSyarat(), AppColors.textHint);

      await tester.enterText(_kolom(2), '12345678');
      await tester.pumpAndSettle();
      expect(warnaSyarat(), AppColors.primary);
    });

    testWidgets('kolom Nama memakai huruf kapital tiap kata; tombol kembali '
        'berukuran 48 × 48 dengan tooltip', (tester) async {
      await tester.pumpWidget(_app(const RegisterScreen()));
      await tester.pumpAndSettle();

      expect(
        tester.widget<TextField>(_kolom(0)).textCapitalization,
        TextCapitalization.words,
      );
      final kembali = find.byTooltip('Kembali');
      expect(kembali, findsOneWidget);
      final ukuran = tester.getSize(
        find.ancestor(
          of: find.byIcon(Icons.chevron_left),
          matching: find.byType(IconButton),
        ),
      );
      expect(ukuran.width, greaterThanOrEqualTo(48));
      expect(ukuran.height, greaterThanOrEqualTo(48));
    });

    testWidgets('validasi tampil di bawah kolom, bukan SnackBar', (
      tester,
    ) async {
      await tester.pumpWidget(_app(const RegisterScreen()));
      await tester.pumpAndSettle();

      await tester.enterText(_kolom(1), 'salah');
      final daftar = find.widgetWithText(FilledButton, 'Daftar');
      await tester.ensureVisible(daftar);
      await tester.tap(daftar);
      await tester.pumpAndSettle();

      expect(find.text('Nama wajib diisi'), findsOneWidget);
      expect(find.text('Format email tidak valid'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });
  });

  group('Tata letak tanpa overflow', () {
    for (final p in _perangkat) {
      for (final keyboard in [0.0, 300.0]) {
        final ket = keyboard > 0 ? 'keyboard terbuka' : 'keyboard tertutup';
        testWidgets('Login & Register di ${p.nama}, $ket', (tester) async {
          await _pasangLayar(tester, p, keyboard: keyboard);

          await tester.pumpWidget(_app(const LoginScreen()));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(_app(const RegisterScreen()));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('Splash', () {
    Widget appSplash({bool animasiMati = false}) => MaterialApp(
      theme: AppTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: animasiMati),
        child: child!,
      ),
      home: SplashScreen(cekSesi: () async => false),
      routes: {'/login': (_) => const LoginScreen()},
    );

    testWidgets('animasi selesai lalu fade ke Login; rak & logo terbang '
        '(Hero) tanpa error', (tester) async {
      await tester.pumpWidget(appSplash());
      expect(find.text('Catat bacaanmu, baca bersama.'), findsOneWidget);

      // Belum pindah sebelum animasi intro selesai.
      await tester.pump(const Duration(milliseconds: 1000));
      expect(find.byType(LoginScreen), findsNothing);

      await tester.pump(SplashScreen.durasiIntro);
      await tester.pump(const Duration(milliseconds: 150));
      // Di tengah transisi Hero sedang terbang.
      expect(find.byType(HeroLogo), findsWidgets);

      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(SplashScreen), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('animasi dimatikan sistem: langsung keadaan akhir, pindah '
        'setelah ±300 ms', (tester) async {
      await tester.pumpWidget(appSplash(animasiMati: true));
      await tester.pump();
      expect(find.byType(LoginScreen), findsNothing);

      await tester.pump(SplashScreen.jedaTanpaAnimasi);
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
    });
  });
}
