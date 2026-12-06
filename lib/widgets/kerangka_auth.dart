import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../utils/layout.dart';
import 'bookshelf_illustration.dart';

/// Kerangka halaman Login/Register:
/// - ketuk area kosong menutup keyboard,
/// - isi bisa di-scroll (keyboard terbuka / layar pendek, tanpa overflow),
/// - lebar isi maksimal [Tata.lebarMaksKonten] di tengah (tablet/web),
/// - tinggi minimum isi = tinggi area (maks. [tinggiMaks]) supaya
///   `KolomPengisi` bisa membagi sisa ruang ke sela-sela.
///
/// [builder] menerima ukuran area isi (lebar & tinggi yang dipakai).
class KerangkaAuth extends StatelessWidget {
  final Widget Function(BuildContext context, BoxConstraints area) builder;

  const KerangkaAuth({super.key, required this.builder});

  /// Di atas tinggi ini (tablet/browser) isi tidak diregangkan lagi,
  /// tapi diletakkan di tengah secara vertikal.
  static const tinggiMaks = 880.0;

  /// Tinggi area di bawah ini dianggap layar pendek (mis. iPhone SE).
  static const batasPendek = 700.0;

  static bool pendek(BoxConstraints area) => area.maxHeight < batasPendek;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, c) {
              final tinggi = math.min(c.maxHeight, tinggiMaks);
              final lebar = math.min(c.maxWidth, Tata.lebarMaksKonten);
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: c.maxHeight),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: lebar,
                        minHeight: tinggi,
                      ),
                      child: builder(
                        context,
                        BoxConstraints(maxWidth: lebar, maxHeight: tinggi),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Linimasa animasi masuk Login/Register: setiap bagian muncul 300 ms,
/// bertahap, total [durasi] (500 ms).
class LinimasaAuth {
  LinimasaAuth._();

  static const durasi = Duration(milliseconds: 500);
  static const _bagianMs = 300;
  static const _jedaMaksMs = 60;

  /// Bagian ke-[i] dari [jumlah]. Jeda mengecil kalau bagiannya banyak
  /// supaya tetap selesai dalam [durasi].
  static Animation<double> bagian(Animation<double> induk, int i, int jumlah) {
    final totalMs = durasi.inMilliseconds;
    final jeda = jumlah > 1
        ? math.min(_jedaMaksMs, (totalMs - _bagianMs) / (jumlah - 1))
        : 0;
    final mulai = jeda * i;
    return CurvedAnimation(
      parent: induk,
      curve: Interval(
        (mulai / totalMs).clamp(0.0, 1.0),
        ((mulai + _bagianMs) / totalMs).clamp(0.0, 1.0),
        curve: Curves.easeOutCubic,
      ),
    );
  }
}

/// Tag Hero bersama Splash dan Login.
class TagHero {
  TagHero._();
  static const rak = 'hero-rak';
  static const logo = 'hero-logo';
}

/// Teks logo "bacakala" sebagai Hero. Selama terbang, teks diskalakan
/// (FittedBox) supaya ukurannya berubah halus dari Splash (40) ke Login (24).
class HeroLogo extends StatelessWidget {
  final TextStyle gaya;
  const HeroLogo({super.key, required this.gaya});

  @override
  Widget build(BuildContext context) {
    return Hero(
      tag: TagHero.logo,
      flightShuttleBuilder: (_, _, _, _, _) => Material(
        type: MaterialType.transparency,
        child: FittedBox(child: Text('bacakala', style: AppText.logoSplash)),
      ),
      child: Text('bacakala', style: gaya),
    );
  }
}

/// Ilustrasi rak buku sebagai Hero. Ukuran rak di-FittedBox, jadi selama
/// terbang rak berubah ukuran dengan halus.
class HeroRak extends StatelessWidget {
  final double skala;
  final Animation<double>? progres;

  const HeroRak({super.key, this.skala = 1, this.progres});

  @override
  Widget build(BuildContext context) {
    return Hero(
      tag: TagHero.rak,
      child: BookshelfIllustration(skala: skala, progres: progres),
    );
  }
}
