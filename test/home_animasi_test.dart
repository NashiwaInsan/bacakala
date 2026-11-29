import 'package:bacakala/main.dart';
import 'package:bacakala/models/book.dart';
import 'package:bacakala/models/home_summary.dart';
import 'package:bacakala/screens/home/home_content.dart';
import 'package:bacakala/screens/home/home_screen.dart';
import 'package:bacakala/widgets/animasi_beranda.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _buku = Book(
  id: 'b1',
  userId: 'u1',
  judul: 'Orang-Orang Pesisir',
  penulis: 'Lakshi Hartono',
  totalHalaman: 394,
  halamanTerakhir: 231,
  status: 'sedang_dibaca',
);

HomeSummary _ringkasan(int menit, int beruntun) => HomeSummary(
  menitMingguIni: menit,
  beruntun: beruntun,
  hariAktif: const [true, false, false, false, false, false, false],
);

Widget _app(
  HomeSummary ringkasan, {
  Animation<double> masuk = kAlwaysCompleteAnimation,
  bool animasiMati = false,
}) => MaterialApp(
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: animasiMati),
    child: child!,
  ),
  home: Scaffold(body: _konten(ringkasan, masuk)),
);

HomeContent _konten(HomeSummary ringkasan, Animation<double> masuk) =>
    HomeContent(
      namaDepan: 'Nashiwa',
      book: _buku,
      selesai: 3,
      target: 12,
      ringkasan: ringkasan,
      onContinue: () {},
      sekarang: DateTime(2026, 11, 29, 16),
      masuk: masuk,
    );

/// Beranda seperti di HomeScreen: animasi masuk dimiliki MasukSetelahTransisi.
Widget _berandaBeranimasi(HomeSummary ringkasan) => Scaffold(
  body: MasukSetelahTransisi(
    durasi: HomeContent.durasiMasuk,
    builder: (context, masuk) => _konten(ringkasan, masuk),
  ),
);

Future<void> _ukuranHp(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = const Size(393, 708);
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets(
    'Beranda yang dibuka lewat route: animasi masuk menunggu transisi '
    'halaman selesai, lalu berjalan sampai selesai',
    (tester) async {
      await _ukuranHp(tester);
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigator,
          home: const Scaffold(body: Text('splash')),
        ),
      );

      // Seperti Splash: ganti halaman ke Beranda.
      navigator.currentState!.pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => _berandaBeranimasi(_ringkasan(45, 2)),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Transisi halaman masih berjalan: animasi masuk belum dimulai.
      final route = ModalRoute.of(tester.element(find.byType(HomeContent)))!;
      expect(route.animation!.status, isNot(AnimationStatus.completed));
      expect(_opasitasBeranda(tester), everyElement(0.0));

      await tester.pumpAndSettle();
      expect(route.animation!.status, AnimationStatus.completed);
      expect(_opasitasBeranda(tester), isNotEmpty);
      expect(_opasitasBeranda(tester), everyElement(1.0));
      expect(tester.takeException(), isNull);

      // Refresh (rebuild dengan data baru, widget yang sama): tidak diulang.
      tester.element(find.byType(MasukSetelahTransisi)).markNeedsBuild();
      await tester.pump();
      expect(_opasitasBeranda(tester), everyElement(1.0));
    },
  );

  testWidgets('kembali dari halaman yang di-push: animasi masuk tidak diulang',
      (tester) async {
    await _ukuranHp(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        home: _berandaBeranimasi(_ringkasan(45, 2)),
      ),
    );
    await tester.pumpAndSettle();
    expect(_opasitasBeranda(tester), everyElement(1.0));

    navigator.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('detail buku')),
      ),
    );
    await tester.pumpAndSettle();
    navigator.currentState!.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(_opasitasBeranda(tester), everyElement(1.0));
    await tester.pumpAndSettle();
  });

  testWidgets('web /#/home: aplikasi tetap mulai dari halaman awal, '
      'tanpa HomeScreen dari URL', (tester) async {
    tester.platformDispatcher.defaultRouteNameTestValue = '/home';
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);

    // errorSetup membuat halaman awal = halaman petunjuk (tanpa Supabase).
    await tester.pumpWidget(const BacakalaApp(errorSetup: 'isi .env'));
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsNothing);
    expect(find.text('isi .env'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pertama tampil: angka langsung nilainya, tidak hitung dari 0', (
    tester,
  ) async {
    await _ukuranHp(tester);
    await tester.pumpWidget(_app(_ringkasan(45, 2)));
    expect(find.text('45'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('angka berubah: bergerak ke nilai baru dalam 400 ms', (
    tester,
  ) async {
    await _ukuranHp(tester);
    await tester.pumpWidget(_app(_ringkasan(45, 2)));
    await tester.pumpWidget(_app(_ringkasan(75, 3)));

    // Di tengah animasi: belum sampai nilai akhir.
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('75'), findsNothing);

    await tester.pumpAndSettle();
    expect(find.text('75'), findsOneWidget);
    expect(find.text('3'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('animasi dimatikan sistem: angka baru langsung tampil', (
    tester,
  ) async {
    await _ukuranHp(tester);
    await tester.pumpWidget(_app(_ringkasan(45, 2), animasiMati: true));
    await tester.pumpWidget(_app(_ringkasan(75, 3), animasiMati: true));
    await tester.pump();
    expect(find.text('75'), findsOneWidget);
  });

  testWidgets('animasi masuk berjalan tanpa error dan selesai ≤ 1 detik', (
    tester,
  ) async {
    await _ukuranHp(tester);
    final controller = AnimationController(
      vsync: const TestVSync(),
      duration: HomeContent.durasiMasuk,
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(_app(_ringkasan(45, 2), masuk: controller));
    controller.forward();
    for (var ms = 0; ms <= 1000; ms += 100) {
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
    }
    // Ticker mulai di frame pertama setelah forward(); satu frame lagi.
    await tester.pump(const Duration(milliseconds: 50));
    expect(controller.isCompleted, isTrue);
    // Setelah selesai, semua bagian tampil penuh.
    final opasitas = tester
        .widgetList<FadeTransition>(find.byType(FadeTransition))
        .map((f) => f.opacity.value);
    expect(opasitas, everyElement(1.0));
  });
}

/// FadeTransition milik bagian-bagian Beranda (bukan milik transisi halaman).
Iterable<double> _opasitasBeranda(WidgetTester tester) => tester
    .widgetList<FadeTransition>(
      find.descendant(
        of: find.byType(HomeContent),
        matching: find.byType(FadeTransition),
      ),
    )
    .map((f) => f.opacity.value);
