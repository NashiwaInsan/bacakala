import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Perpindahan antar-tab navbar bawah dengan arah yang mengikuti posisi
/// tombol: Beranda (0) · Rak (1) · Klub (2) · Statistik (3) · Profil (4).
///
/// Aturan tumpukan (selalu `[Beranda]` atau `[Beranda, <tab lain>]`):
/// - Beranda → tab X: push X di atas Beranda.
/// - Tab X → tab Y (keduanya bukan Beranda): ganti X dengan Y.
/// - Tab X → Beranda: pop sampai Beranda yang sudah ada (bukan Beranda baru).
///
/// Arah:
/// - Ke tab di kanan (indeks lebih besar): halaman baru masuk dari kanan,
///   halaman lama bergeser ke kiri.
/// - Ke tab di kiri: halaman baru masuk dari kiri, halaman lama ke kanan.
/// - Kembali ke Beranda (navbar atau tombol back) selalu "ke kiri": halaman
///   sekarang keluar ke kanan, Beranda masuk dari kiri.
class NavigasiTab {
  NavigasiTab._();

  /// Nama route tiap tab, urut sesuai posisi tombol di navbar.
  static const rute = ['/home', '/rak', '/klub', '/statistik', '/profile'];

  static const beranda = 0;

  /// Lama transisi geser antar-tab.
  static const durasi = Duration(milliseconds: 300);

  /// Pindah dari tab [dari] ke tab [ke] sesuai aturan di atas.
  ///
  /// Kalau dibuka dari Beranda, Future selesai saat pengguna kembali ke
  /// Beranda (lewat navbar atau tombol back), walaupun di antaranya sempat
  /// pindah ke tab lain. Beranda memakainya untuk memuat ulang datanya.
  /// Selain itu Future langsung selesai.
  static Future<void> buka(
    BuildContext context, {
    required int dari,
    required int ke,
  }) {
    if (dari == ke) return Future.value();

    final navigator = Navigator.of(context);
    final tanpaAnimasi = MediaQuery.disableAnimationsOf(context);

    if (ke == beranda) {
      if (navigator.canPop()) {
        // Beranda ada di dasar tumpukan: kembali ke sana. Arah keluar
        // (ke kanan) diatur oleh RuteTab.didPop.
        navigator.popUntil((route) => route.isFirst);
      } else {
        // Jaga-jaga: tab ini dasar tumpukan (Beranda tidak ada).
        _ganti(context, navigator, beranda, -1, tanpaAnimasi, null);
      }
      return Future.value();
    }

    final arah = ke > dari ? 1 : -1;

    if (dari == beranda) {
      final kembali = Completer<void>();
      final rute = _rute(context, ke, arah, tanpaAnimasi, kembali);
      if (rute == null) {
        navigator.pushNamed(NavigasiTab.rute[ke]).then((_) {
          if (!kembali.isCompleted) kembali.complete();
        });
      } else {
        navigator.push(rute);
      }
      return kembali.future;
    }

    // Tab → tab: ganti halaman. "Janji kembali ke Beranda" milik halaman
    // lama ikut dibawa supaya Beranda tetap dimuat ulang nanti.
    final sekarang = ModalRoute.of(context);
    final kembali = sekarang is RuteTab ? sekarang.kembali : null;
    _ganti(context, navigator, ke, arah, tanpaAnimasi, kembali);
    return Future.value();
  }

  static void _ganti(
    BuildContext context,
    NavigatorState navigator,
    int ke,
    int arah,
    bool tanpaAnimasi,
    Completer<void>? kembali,
  ) {
    final rute = _rute(context, ke, arah, tanpaAnimasi, kembali);
    if (rute == null) {
      navigator.pushReplacementNamed(NavigasiTab.rute[ke]);
    } else {
      navigator.pushReplacement(rute);
    }
  }

  /// RuteTab untuk tab [ke]. Halamannya diambil dari tabel `routes`
  /// MaterialApp supaya nama route dan halamannya tetap satu sumber
  /// (main.dart). Null kalau tidak ditemukan (pakai route bernama biasa).
  static RuteTab? _rute(
    BuildContext context,
    int ke,
    int arah,
    bool tanpaAnimasi,
    Completer<void>? kembali,
  ) {
    final nama = NavigasiTab.rute[ke];
    final builder = context
        .findAncestorWidgetOfExactType<MaterialApp>()
        ?.routes?[nama];
    if (builder == null) return null;
    return RuteTab(
      nama: nama,
      builder: builder,
      arah: arah,
      tanpaAnimasi: tanpaAnimasi,
      kembali: kembali,
    );
  }
}

/// Route tab yang tahu arah masuknya, sekaligus mengatur arah keluar halaman
/// di bawahnya lewat [delegatedTransition]. Keduanya bergeser bersamaan
/// seperti pager.
class RuteTab extends PageRouteBuilder<void> {
  RuteTab({
    required String nama,
    required WidgetBuilder builder,
    required this.arah,
    bool tanpaAnimasi = false,
    this.kembali,
  }) : super(
         settings: RouteSettings(name: nama),
         transitionDuration: tanpaAnimasi ? Duration.zero : NavigasiTab.durasi,
         reverseTransitionDuration: tanpaAnimasi
             ? Duration.zero
             : NavigasiTab.durasi,
         pageBuilder: (context, _, _) => builder(context),
       );

  /// +1: masuk dari kanan (halaman di bawah bergeser ke kiri).
  /// −1: masuk dari kiri (halaman di bawah bergeser ke kanan).
  /// Menjadi +1 saat route ini di-pop (lihat [didPop]).
  int arah;

  /// Selesai saat route ini di-pop kembali ke Beranda. Dibawa berpindah
  /// ke route pengganti saat pindah tab → tab.
  final Completer<void>? kembali;

  @override
  bool didPop(void result) {
    // Pop selalu kembali ke Beranda (paling kiri): keluar ke kanan,
    // apa pun arah masuknya tadi (mis. Profil → Rak lalu back).
    arah = 1;
    final hasil = super.didPop(result);
    final janji = kembali;
    if (janji != null && !janji.isCompleted) janji.complete();
    return hasil;
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    // Halaman ini: dari ±1 lebar → 0.
    return _Geser(
      animasi: animation,
      posisiX: (t) => arah * (1 - t),
      child: child,
    );
  }

  /// Halaman di bawah: 0 → ∓1 lebar, bersamaan dengan halaman ini.
  /// Arah dibaca saat animasi berjalan, jadi ikut berubah saat pop.
  Widget _geserBawah(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    bool allowSnapshotting,
    Widget? child,
  ) => _Geser(
    animasi: secondaryAnimation,
    posisiX: (t) => -arah * t,
    child: child,
  );

  // Tear-off method dari instance yang sama selalu `==`, sedangkan milik
  // RuteTab lain tidak; Flutter memakai perbandingan ini untuk memutuskan
  // apakah halaman di bawah memakai transisi ini.
  @override
  DelegatedTransitionBuilder? get delegatedTransition => _geserBawah;
}

/// Geser horizontal sejauh `posisiX(t)` × lebar halaman. `t` memakai
/// easeOutCubic saat maju dan cerminannya (easeInCubic) saat mundur,
/// sehingga keduanya terasa sama: cepat di awal, melambat di akhir.
class _Geser extends StatelessWidget {
  final Animation<double> animasi;
  final double Function(double t) posisiX;
  final Widget? child;

  const _Geser({required this.animasi, required this.posisiX, this.child});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animasi,
      child: child,
      builder: (context, child) {
        final mundur = animasi.status == AnimationStatus.reverse;
        final t = (mundur ? Curves.easeInCubic : Curves.easeOutCubic).transform(
          animasi.value,
        );
        return FractionalTranslation(
          translation: Offset(posisiX(t), 0),
          child: child,
        );
      },
    );
  }
}
