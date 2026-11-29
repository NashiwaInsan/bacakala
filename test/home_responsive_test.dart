import 'package:bacakala/models/book.dart';
import 'package:bacakala/models/home_summary.dart';
import 'package:bacakala/screens/home/home_content.dart';
import 'package:bacakala/widgets/bottom_nav_bar.dart';
import 'package:bacakala/widgets/kolom_pengisi.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Status bar ±59 dan bottom nav ±85: area konten = layar − 144.
const _statusBar = 59.0;
const _bottomNav = 85.0;

/// Jarak maksimum tepi bawah baris 7 hari ke tepi bawah area konten.
const _bolongMaks = 40.0;

class _Perangkat {
  final String nama;
  final Size layar;
  final bool tanpaScroll;
  const _Perangkat(this.nama, this.layar, {this.tanpaScroll = true});

  Size get area => Size(layar.width, layar.height - _statusBar - _bottomNav);
}

const _perangkat = [
  _Perangkat('iPhone 14 Pro', Size(393, 852)),
  _Perangkat('iPhone 15 Pro Max', Size(430, 932)),
  _Perangkat('Pixel 7', Size(412, 915)),
  _Perangkat('Galaxy S20', Size(360, 800)),
  _Perangkat('iPhone SE', Size(375, 667), tanpaScroll: false),
  _Perangkat('Galaxy Z Fold terlipat', Size(280, 653), tanpaScroll: false),
];

final _sekarang = DateTime(2026, 11, 29, 16); // Minggu sore

const _bukuBiasa = Book(
  id: 'b1',
  userId: 'u1',
  judul: 'Orang-Orang Pesisir',
  penulis: 'Lakshi Hartono',
  totalHalaman: 394,
  halamanTerakhir: 231,
  status: 'sedang_dibaca',
);

const _bukuPanjang = Book(
  id: 'b2',
  userId: 'u1',
  judul:
      'Sebuah Judul Buku yang Sangat Panjang Sekali Hingga Tidak Mungkin '
      'Muat dalam Dua Baris di Kartu',
  penulis: 'Penulis dengan Nama yang Juga Sangat Panjang dan Bergelar',
  totalHalaman: 1200,
  halamanTerakhir: 1199,
  status: 'sedang_dibaca',
);

const _ringkasanBiasa = HomeSummary(
  menitMingguIni: 45,
  beruntun: 2,
  hariAktif: [true, true, false, false, false, false, true],
);

const _ringkasanBesar = HomeSummary(
  menitMingguIni: 1240,
  beruntun: 365,
  hariAktif: [true, true, true, true, true, true, true],
);

HomeContent _konten({
  Book? book = _bukuBiasa,
  String nama = 'Nashiwa',
  int selesai = 1,
  int target = 12,
  HomeSummary ringkasan = _ringkasanBiasa,
}) => HomeContent(
  namaDepan: nama,
  book: book,
  selesai: selesai,
  target: target,
  ringkasan: ringkasan,
  onContinue: () {},
  sekarang: _sekarang,
);

/// Render [konten] di area seukuran [area], dengan bottom nav di bawahnya
/// bila [denganNav] (tinggi view = area + tinggi nav sebenarnya).
Future<void> _pasang(
  WidgetTester tester,
  Size area,
  HomeContent konten, {
  double skalaTeks = 1,
}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = area;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(skalaTeks)),
        child: child!,
      ),
      home: Scaffold(body: konten),
    ),
  );
  await tester.pump();
}

/// Tepi bawah baris 7 hari, relatif terhadap atas area konten.
double _bawahBarisHari(WidgetTester tester) =>
    tester.getRect(find.byKey(HomeContent.kunciBarisHari)).bottom;

double _maksScroll(WidgetTester tester) => tester
    .state<ScrollableState>(find.byType(Scrollable).first)
    .position
    .maxScrollExtent;

/// Teks keterangan target tampil utuh: satu baris, tidak terpotong, dan
/// tidak bertumpuk dengan "Target 2026".
void _cekKeteranganTargetUtuh(WidgetTester tester) {
  final finder = find.byKey(HomeContent.kunciKeteranganTarget);
  expect(finder, findsOneWidget);

  final teks = tester.widget<Text>(finder);
  expect(teks.data, 'dari 12 buku tahun ini');
  expect(teks.overflow, isNot(TextOverflow.ellipsis));

  final paragraf = tester.renderObject<RenderParagraph>(
    find.descendant(of: finder, matching: find.byType(RichText)),
  );
  expect(paragraf.didExceedMaxLines, isFalse, reason: 'teks terpotong');
  // Seluruh teks terlihat (lebar yang tersedia cukup setelah penyesuaian).
  expect(paragraf.size.width, closeTo(paragraf.getMaxIntrinsicWidth(double.infinity), 0.5));

  final kotakTeks = tester.getRect(finder);
  final kotakLabel = tester.getRect(find.text('Target 2026'));
  expect(
    kotakTeks.right,
    lessThanOrEqualTo(kotakLabel.left),
    reason: 'keterangan bertumpuk dengan label Target',
  );
}

void main() {
  group('Beranda di berbagai ukuran layar', () {
    for (final p in _perangkat) {
      testWidgets('${p.nama} ${p.layar.width.toInt()}×${p.layar.height.toInt()}',
          (tester) async {
        await _pasang(tester, p.area, _konten());
        expect(tester.takeException(), isNull);

        if (p.tanpaScroll) {
          expect(
            _maksScroll(tester),
            lessThan(0.5),
            reason: 'konten tidak boleh melebihi tinggi area',
          );
          final sisa = p.area.height - _bawahBarisHari(tester);
          expect(
            sisa,
            lessThanOrEqualTo(_bolongMaks),
            reason: 'tidak boleh ada bolong di bawah baris 7 hari ($sisa px)',
          );
          expect(sisa, greaterThanOrEqualTo(12));
        }

        // "dari 12 buku tahun ini" harus utuh (tanpa "...") dari 360 sampai 430.
        if (p.layar.width >= 360 && p.layar.width <= 430) {
          _cekKeteranganTargetUtuh(tester);
        }
      });
    }

    testWidgets('Tablet 800×1280: konten di tengah, lebar maks. 480',
        (tester) async {
      const area = Size(800, 1280 - _statusBar - _bottomNav);
      await _pasang(tester, area, _konten());
      expect(tester.takeException(), isNull);

      final kolom = tester.getRect(find.byType(KolomPengisi));
      expect(kolom.width, lessThanOrEqualTo(480));
      expect(kolom.center.dx, closeTo(area.width / 2, 1));
      // Tidak diregangkan setinggi layar: diletakkan di tengah vertikal.
      expect(kolom.center.dy, closeTo(area.height / 2, 1));
    });
  });

  group('Data ekstrem tidak membuat tampilan rusak', () {
    const ukuran = {
      'iPhone 14 Pro': Size(393, 852 - _statusBar - _bottomNav),
      'Galaxy Z Fold terlipat': Size(280, 653 - _statusBar - _bottomNav),
    };

    for (final e in ukuran.entries) {
      testWidgets('${e.key}: judul & nama panjang, angka besar, target 52',
          (tester) async {
        await _pasang(
          tester,
          e.value,
          _konten(
            book: _bukuPanjang,
            nama: 'Nashiwaputriandayaniwulansari',
            selesai: 30,
            target: 52,
            ringkasan: _ringkasanBesar,
          ),
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('${e.key}: belum ada buku yang sedang dibaca',
          (tester) async {
        await _pasang(tester, e.value, _konten(book: null));
        expect(tester.takeException(), isNull);
        expect(find.text('Yuk mulai\nbuku pertamamu.'), findsOneWidget);
      });

      testWidgets('${e.key}: skala teks 1.3', (tester) async {
        await _pasang(
          tester,
          e.value,
          _konten(book: _bukuPanjang, ringkasan: _ringkasanBesar),
          skalaTeks: 1.3,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('Bottom nav', () {
    for (final lebar in [280.0, 393.0, 800.0]) {
      testWidgets('lebar $lebar: label tidak meluap', (tester) async {
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = Size(lebar, 200);
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(bottomNavigationBar: BottomNavBar(currentIndex: 0)),
          ),
        );
        expect(tester.takeException(), isNull);
      });
    }
  });

  test('sapaan per waktu', () {
    expect(HomeContent.sapaan(DateTime(2026, 1, 1, 4), 'Ani'), 'Selamat pagi, Ani');
    expect(HomeContent.sapaan(DateTime(2026, 1, 1, 11), 'Ani'), 'Selamat siang, Ani');
    expect(HomeContent.sapaan(DateTime(2026, 1, 1, 17, 59), 'Ani'), 'Selamat sore, Ani');
    expect(HomeContent.sapaan(DateTime(2026, 1, 1, 3), ''), 'Selamat malam');
  });
}
