import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'animasi_beranda.dart';

/// Ilustrasi rak buku dari Container (bukan gambar).
///
/// - [skala]: perbesar/perkecil seluruh rak (1 = 229 × 106).
/// - [progres]: opsional, 0 → 1. Kalau diisi, buku-buku naik satu per satu
///   dari papan rak (dipakai di Splash). Kalau null, rak langsung utuh.
class BookshelfIllustration extends StatelessWidget {
  final double skala;
  final Animation<double>? progres;

  const BookshelfIllustration({super.key, this.skala = 1, this.progres});

  // Ukuran punggung buku (lebar, tinggi), urut dari kiri
  static const _ukuran = <List<double>>[
    [16, 89],
    [21, 73],
    [14, 98],
    [23, 80],
    [18, 66],
    [15, 94],
    [26, 85],
    [17, 76],
    [19, 101],
  ];
  static const _jarak = 3.2;
  static const _tinggiPapan = 5.0;
  static const lebar = 229.0;
  static const tinggi = 101 + _tinggiPapan;

  /// Jumlah buku yang dianimasikan: 9 berdiri + 1 bersandar.
  static const _jumlahBuku = 10;

  /// Rasio waktu tiap buku: jeda antar-buku 60 ms, durasi per buku 350 ms.
  /// Seluruh rak selesai dalam [durasiMunculMs].
  static const _jedaMs = 60;
  static const _bukuMs = 350;
  static const durasiMunculMs = _jedaMs * (_jumlahBuku - 1) + _bukuMs;

  /// Potongan animasi untuk buku ke-[i] dari [progres].
  Animation<double> _animasiBuku(Animation<double> induk, int i) {
    final mulai = _jedaMs * i / durasiMunculMs;
    final selesai = (_jedaMs * i + _bukuMs) / durasiMunculMs;
    return CurvedAnimation(
      parent: induk,
      curve: Interval(
        mulai,
        selesai.clamp(0.0, 1.0),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  /// Bungkus buku ke-[i] dengan animasi naik dari papan (bila ada [progres]).
  Widget _muncul(int i, Widget buku) {
    final induk = progres;
    if (induk == null) return buku;
    final a = _animasiBuku(induk, i);
    return FadeTransition(
      opacity: a,
      child: TumbuhDariBawah(animasi: a, child: buku),
    );
  }

  /// Satu punggung buku dengan satu garis pita di dekat atas.
  Widget _buku(double lebar, double tinggi, Color warna, Color pita) {
    return Container(
      width: lebar,
      height: tinggi,
      decoration: BoxDecoration(
        color: warna,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
      ),
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.only(top: 13),
          child: Container(height: 3.5, color: pita),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final buku = <Widget>[];
    for (var i = 0; i < _ukuran.length; i++) {
      buku.add(
        _muncul(
          i,
          _buku(
            _ukuran[i][0],
            _ukuran[i][1],
            AppColors.shelfBooks[i][0],
            AppColors.shelfBooks[i][1],
          ),
        ),
      );
      if (i < _ukuran.length - 1) buku.add(const SizedBox(width: _jarak));
    }

    final rak = SizedBox(
      width: lebar,
      height: tinggi,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Deretan buku berdiri
          Positioned(
            left: 0,
            bottom: _tinggiPapan,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: buku,
            ),
          ),
          // Buku hijau yang miring bersandar (~15 derajat), muncul terakhir
          Positioned(
            left: 192,
            bottom: _tinggiPapan,
            child: Transform.rotate(
              angle: 15 * math.pi / 180,
              alignment: Alignment.bottomLeft,
              child: _muncul(
                _jumlahBuku - 1,
                Container(
                  width: 20,
                  height: 86,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(3),
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Papan rak berujung bulat
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              height: _tinggiPapan,
              decoration: BoxDecoration(
                color: AppColors.shelf,
                borderRadius: BorderRadius.circular(_tinggiPapan),
              ),
            ),
          ),
        ],
      ),
    );

    // FittedBox: rak ikut mengecil/membesar mengikuti kotaknya. Ini juga
    // membuat penerbangan Hero (splash → login) berubah ukuran dengan halus.
    return SizedBox(
      width: lebar * skala,
      height: tinggi * skala,
      child: FittedBox(child: rak),
    );
  }
}
