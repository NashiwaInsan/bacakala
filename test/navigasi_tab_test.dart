import 'package:bacakala/utils/navigasi_tab.dart';
import 'package:bacakala/widgets/bottom_nav_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _label = ['Beranda', 'Rak', 'Klub', 'Statistik', 'Profil'];

/// Halaman tab tiruan (tanpa Supabase): judul + navbar asli.
class _HalamanTab extends StatelessWidget {
  final int indeks;
  final VoidCallback? onKembali;
  const _HalamanTab(this.indeks, {this.onKembali});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(child: Text('Halaman ${_label[indeks]}')),
    bottomNavigationBar: BottomNavBar(
      currentIndex: indeks,
      onKembali: onKembali,
    ),
  );
}

/// Mencatat isi tumpukan navigasi.
class _Pencatat extends NavigatorObserver {
  final _rute = <Route<dynamic>>[];

  List<String?> get nama => [for (final r in _rute) r.settings.name];

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _rute.add(route);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _rute.remove(route);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _rute.remove(route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final i = _rute.indexOf(oldRoute!);
    _rute[i] = newRoute!;
  }
}

class _Uji {
  final pencatat = _Pencatat();
  var muatUlang = 0;

  Widget app({bool animasiMati = false}) => MaterialApp(
    navigatorObservers: [pencatat],
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: animasiMati),
      child: child!,
    ),
    home: _HalamanTab(0, onKembali: () => muatUlang++),
    routes: {
      for (var i = 1; i < NavigasiTab.rute.length; i++)
        NavigasiTab.rute[i]: (_) => _HalamanTab(i),
    },
  );
}

/// Tombol tab di navbar yang sedang tampil (bukan shuttle Hero).
Finder _tab(int i) => find.descendant(
  of: find.byType(BottomNavBar),
  matching: find.text(_label[i]),
);

Finder _halaman(int i) => find.ancestor(
  of: find.text('Halaman ${_label[i]}'),
  matching: find.byType(Scaffold),
);

double _x(WidgetTester tester, int i) => tester.getTopLeft(_halaman(i)).dx;

/// Ketuk tab lalu maju ke tengah animasi (±150 dari 300 ms).
Future<void> _ketukSampaiTengah(WidgetTester tester, int i) async {
  await tester.tap(_tab(i));
  await tester.pump(); // frame pertama (halaman baru diukur offstage)
  await tester.pump(const Duration(milliseconds: 150));
}

void main() {
  testWidgets('Beranda → Rak: Rak masuk dari kanan, Beranda bergeser ke '
      'kiri, navbar diam', (tester) async {
    final uji = _Uji();
    await tester.pumpWidget(uji.app());
    final yNavbar = tester.getTopLeft(find.byType(BottomNavBar)).dy;

    await _ketukSampaiTengah(tester, 1);

    final lebar = tester.getSize(find.byType(Navigator)).width;
    expect(_x(tester, 1), greaterThan(0));
    expect(_x(tester, 1), lessThan(lebar));
    expect(_x(tester, 0), lessThan(0));
    // Navbar (shuttle Hero) tetap di tempat.
    final navbar = tester.getTopLeft(find.byType(BottomNavBar).last);
    expect(navbar.dx, 0);
    expect(navbar.dy, yNavbar);

    await tester.pumpAndSettle();
    expect(_x(tester, 1), 0);
    expect(uji.pencatat.nama, ['/', '/rak']);
  });

  testWidgets('Rak → Beranda: Beranda masuk dari kiri, tumpukan kembali '
      'satu route, Beranda dimuat ulang', (tester) async {
    final uji = _Uji();
    await tester.pumpWidget(uji.app());
    await tester.tap(_tab(1));
    await tester.pumpAndSettle();

    await _ketukSampaiTengah(tester, 0);
    expect(_x(tester, 0), lessThan(0));
    expect(_x(tester, 1), greaterThan(0));

    await tester.pumpAndSettle();
    expect(uji.pencatat.nama, ['/']);
    expect(_x(tester, 0), 0);
    expect(uji.muatUlang, 1);
  });

  testWidgets('Beranda → Klub → Statistik: tumpukan tetap [Beranda, '
      'Statistik]', (tester) async {
    final uji = _Uji();
    await tester.pumpWidget(uji.app());

    await tester.tap(_tab(2));
    await tester.pumpAndSettle();
    expect(uji.pencatat.nama, ['/', '/klub']);

    await tester.tap(_tab(3));
    await tester.pumpAndSettle();
    expect(uji.pencatat.nama, ['/', '/statistik']);
    // Pindah antar-tab bukan "kembali ke Beranda": belum dimuat ulang.
    expect(uji.muatUlang, 0);
  });

  testWidgets('Statistik → Rak (mis. tombol mulai sesi): Rak masuk dari '
      'kiri, Statistik keluar ke kanan', (tester) async {
    final uji = _Uji();
    await tester.pumpWidget(uji.app());
    await tester.tap(_tab(3));
    await tester.pumpAndSettle();

    NavigasiTab.buka(tester.element(_halaman(3)), dari: 3, ke: 1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(_x(tester, 1), lessThan(0));
    expect(_x(tester, 3), greaterThan(0));

    await tester.pumpAndSettle();
    expect(uji.pencatat.nama, ['/', '/rak']);
  });

  testWidgets('Profil → Rak lalu back: Rak keluar ke kanan, Beranda masuk '
      'dari kiri dan dimuat ulang sekali', (tester) async {
    final uji = _Uji();
    await tester.pumpWidget(uji.app());
    await tester.tap(_tab(4));
    await tester.pumpAndSettle();

    // Profil → Rak: Rak di kiri Profil, jadi masuk dari kiri.
    await _ketukSampaiTengah(tester, 1);
    expect(_x(tester, 1), lessThan(0));
    expect(_x(tester, 4), greaterThan(0));
    await tester.pumpAndSettle();
    expect(uji.pencatat.nama, ['/', '/rak']);

    // Tombol back Android.
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(_x(tester, 1), greaterThan(0));
    expect(_x(tester, 0), lessThan(0));

    await tester.pumpAndSettle();
    expect(uji.pencatat.nama, ['/']);
    expect(uji.muatUlang, 1);
  });

  group('semua 20 kombinasi pindah tab', () {
    for (var dari = 0; dari < 5; dari++) {
      for (var ke = 0; ke < 5; ke++) {
        if (dari == ke) continue;
        testWidgets('${_label[dari]} → ${_label[ke]}', (tester) async {
          final uji = _Uji();
          await tester.pumpWidget(uji.app());
          if (dari != 0) {
            await tester.tap(_tab(dari));
            await tester.pumpAndSettle();
          }

          await _ketukSampaiTengah(tester, ke);
          // Ke kanan: tujuan masuk dari kanan, asal bergeser ke kiri.
          if (ke > dari) {
            expect(_x(tester, ke), greaterThan(0));
            expect(_x(tester, dari), lessThan(0));
          } else {
            expect(_x(tester, ke), lessThan(0));
            expect(_x(tester, dari), greaterThan(0));
          }

          await tester.pumpAndSettle();
          expect(uji.pencatat.nama, ['/', if (ke != 0) NavigasiTab.rute[ke]]);
          expect(uji.muatUlang, ke == 0 ? 1 : 0);
        });
      }
    }
  });

  group('tombol back dari setiap tab', () {
    for (var tab = 1; tab < 5; tab++) {
      testWidgets('${_label[tab]} → Beranda (keluar ke kanan)', (tester) async {
        final uji = _Uji();
        await tester.pumpWidget(uji.app());
        await tester.tap(_tab(tab));
        await tester.pumpAndSettle();

        await tester.binding.handlePopRoute();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));
        expect(_x(tester, tab), greaterThan(0));
        expect(_x(tester, 0), lessThan(0));

        await tester.pumpAndSettle();
        expect(uji.pencatat.nama, ['/']);
        expect(uji.muatUlang, 1);
      });
    }
  });

  testWidgets('menekan tab yang sedang aktif tidak melakukan apa-apa', (
    tester,
  ) async {
    final uji = _Uji();
    await tester.pumpWidget(uji.app());
    await tester.tap(_tab(1));
    await tester.pumpAndSettle();

    await tester.tap(_tab(1));
    await tester.pumpAndSettle();
    expect(uji.pencatat.nama, ['/', '/rak']);
  });

  testWidgets('disableAnimations: pindah langsung tanpa animasi', (
    tester,
  ) async {
    final uji = _Uji();
    await tester.pumpWidget(uji.app(animasiMati: true));

    await tester.tap(_tab(1));
    await tester.pump();
    expect(_x(tester, 1), 0);
    expect(find.text('Halaman Beranda'), findsNothing);
    // Transisi route sudah selesai di frame pertama (durasi nol).
    final rute = ModalRoute.of(tester.element(_halaman(1)))!;
    expect(rute.animation!.status, AnimationStatus.completed);

    await tester.tap(_tab(0));
    await tester.pump();
    expect(_x(tester, 0), 0);
    expect(find.text('Halaman Rak'), findsNothing);
    expect(uji.pencatat.nama, ['/']);
  });
}
