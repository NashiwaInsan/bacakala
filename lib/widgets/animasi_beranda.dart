import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Linimasa animasi masuk Beranda. Satu controller 0..1 selama [totalMs];
/// setiap elemen memakai potongan waktunya sendiri lewat [Interval].
///
/// - Lima bagian: 320 ms per bagian, jeda 50 ms (selesai di ±520 ms).
/// - Bar progres: 600 ms, mulai setelah kartu buku selesai muncul.
/// - Punggung buku selesai: 240 ms per buku, jeda 40 ms, mulai bersama
///   kartu target. Jeda mengecil kalau bukunya banyak supaya tetap selesai
///   di dalam linimasa.
class Linimasa {
  Linimasa._();

  static const totalMs = 1000;
  static const _bagianMs = 320;
  static const _jedaBagianMs = 50;
  static const _progresMs = 600;
  static const _punggungMs = 240;
  static const _jedaPunggungMs = 40;

  /// Indeks bagian: 0 header, 1 kartu buku, 2 target, 3 statistik, 4 hari.
  static const _bagianBuku = 1;
  static const _bagianTarget = 2;

  static Animation<double> _potong(
    Animation<double> induk,
    double mulaiMs,
    double durasiMs,
  ) => CurvedAnimation(
    parent: induk,
    curve: Interval(
      (mulaiMs / totalMs).clamp(0.0, 1.0),
      ((mulaiMs + durasiMs) / totalMs).clamp(0.0, 1.0),
      curve: Curves.easeOutCubic,
    ),
  );

  static double _mulaiBagian(int i) => (_jedaBagianMs * i).toDouble();

  /// Bagian ke-[i] muncul: opacity 0 → 1 dan geser naik.
  static Animation<double> bagian(Animation<double> induk, int i) =>
      _potong(induk, _mulaiBagian(i), _bagianMs.toDouble());

  /// Bar progres terisi, setelah kartu buku selesai muncul.
  static Animation<double> progres(Animation<double> induk) => _potong(
    induk,
    _mulaiBagian(_bagianBuku) + _bagianMs,
    _progresMs.toDouble(),
  );

  /// Punggung buku selesai ke-[i] dari [jumlah].
  static Animation<double> punggung(
    Animation<double> induk,
    int i,
    int jumlah,
  ) {
    final mulai = _mulaiBagian(_bagianTarget);
    final ruang = totalMs - mulai - _punggungMs;
    final jeda = jumlah > 1
        ? math.min(_jedaPunggungMs.toDouble(), ruang / (jumlah - 1))
        : 0.0;
    return _potong(induk, mulai + jeda * i, _punggungMs.toDouble());
  }
}

/// Muncul dari bawah: opacity 0 → 1 dan geser naik 12 px → 0.
/// Hanya opacity dan transform, tata letak tidak berubah.
class MasukBertahap extends StatelessWidget {
  final Animation<double> animasi;
  final Widget child;

  const MasukBertahap({super.key, required this.animasi, required this.child});

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: animasi,
      child: AnimatedBuilder(
        animation: animasi,
        child: child,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, 12 * (1 - animasi.value)),
          child: child,
        ),
      ),
    );
  }
}

/// Tumbuh dari bawah: scaleY 0 → 1, berpangkal di tepi bawah.
class TumbuhDariBawah extends StatelessWidget {
  final Animation<double> animasi;
  final Widget child;

  const TumbuhDariBawah({
    super.key,
    required this.animasi,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animasi,
      child: child,
      builder: (context, child) => Transform(
        alignment: Alignment.bottomCenter,
        // Jangan tepat 0 supaya matriksnya tetap bisa dibalik.
        transform: Matrix4.diagonal3Values(
          1,
          math.max(animasi.value, 0.001),
          1,
        ),
        child: child,
      ),
    );
  }
}

/// Angka yang bergerak dari nilai lama ke nilai baru (400 ms) saat berubah.
/// Saat pertama tampil langsung menunjukkan nilainya (tidak hitung dari 0).
class AngkaBergerak extends StatelessWidget {
  final int nilai;
  final TextStyle gaya;
  final bool mati;

  const AngkaBergerak({
    super.key,
    required this.nilai,
    required this.gaya,
    this.mati = false,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: nilai.toDouble()),
      duration: mati ? Duration.zero : const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Text('${v.round()}', style: gaya),
    );
  }
}

/// Berdenyut sekali (scale 1 → 1.12 → 1, 300 ms) saat [nilai] naik.
class DenyutSekali extends StatefulWidget {
  final int nilai;
  final bool mati;
  final Widget child;

  const DenyutSekali({
    super.key,
    required this.nilai,
    required this.child,
    this.mati = false,
  });

  @override
  State<DenyutSekali> createState() => _DenyutSekaliState();
}

class _DenyutSekaliState extends State<DenyutSekali>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );

  late final _skala = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1, end: 1.12), weight: 1),
    TweenSequenceItem(tween: Tween(begin: 1.12, end: 1), weight: 1),
  ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

  @override
  void didUpdateWidget(DenyutSekali lama) {
    super.didUpdateWidget(lama);
    if (!widget.mati && widget.nilai > lama.nilai) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ScaleTransition(scale: _skala, child: widget.child);
}

/// Memiliki controller animasi masuk dan memutarnya SEKALI per instance,
/// setelah transisi halaman (ModalRoute) selesai. Kalau animasi masuk
/// diputar saat halaman masih tertutup transisi, pengguna tidak melihatnya.
///
/// - Rute tidak ada atau transisinya sudah selesai: langsung mulai.
/// - Masih transisi: tunggu status `completed`, baru mulai.
/// - Animasi dikurangi oleh sistem: langsung ke keadaan akhir.
///
/// Catatan: di frame pertama setelah push, Navigator merender halaman baru
/// secara offstage (untuk Hero) dan selama itu `route.animation` sengaja
/// berstatus `completed`. Karena itu tunggu sampai rute tidak offstage.
class MasukSetelahTransisi extends StatefulWidget {
  final Duration durasi;
  final Widget Function(BuildContext context, Animation<double> masuk) builder;

  const MasukSetelahTransisi({
    super.key,
    required this.durasi,
    required this.builder,
  });

  @override
  State<MasukSetelahTransisi> createState() => _MasukSetelahTransisiState();
}

class _MasukSetelahTransisiState extends State<MasukSetelahTransisi>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: widget.durasi,
  );

  /// true setelah keputusan kapan mulai sudah diambil (sekali per instance).
  bool _sudahDijadwalkan = false;
  Animation<double>? _transisi;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _cobaMulai();
  }

  /// Ambil keputusan kapan animasi mulai. Selama rute masih offstage
  /// (frame pertama setelah push), coba lagi di frame berikutnya.
  void _cobaMulai() {
    if (_sudahDijadwalkan || !mounted) return;

    if (MediaQuery.disableAnimationsOf(context)) {
      _sudahDijadwalkan = true;
      _controller.value = 1;
      return;
    }

    final rute = ModalRoute.of(context);
    if (rute != null && rute.offstage) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _cobaMulai());
      WidgetsBinding.instance.scheduleFrame();
      return;
    }

    _sudahDijadwalkan = true;
    final transisi = rute?.animation;
    if (transisi == null || transisi.status == AnimationStatus.completed) {
      _controller.forward();
    } else {
      _transisi = transisi..addStatusListener(_saatTransisiBerubah);
    }
  }

  void _saatTransisiBerubah(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    _lepasTransisi();
    if (mounted) _controller.forward();
  }

  void _lepasTransisi() {
    _transisi?.removeStatusListener(_saatTransisiBerubah);
    _transisi = null;
  }

  @override
  void dispose() {
    _lepasTransisi();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _controller);
}
