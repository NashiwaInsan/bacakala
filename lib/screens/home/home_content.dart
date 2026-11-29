import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../models/book.dart';
import '../../models/home_summary.dart';
import '../../theme/app_theme.dart';
import '../../utils/layout.dart';
import '../../widgets/avatar_circle.dart';
import '../../widgets/animasi_beranda.dart';
import '../../widgets/book_card.dart';
import '../../widgets/kolom_pengisi.dart';

/// Tampilan Beranda. Hanya menerima data lewat parameter (tanpa Supabase),
/// supaya bisa diuji di berbagai ukuran layar.
///
/// Tata letak mengisi seluruh tinggi area konten: sisa ruang dibagi ke
/// sela-sela antar-bagian (lihat [KolomPengisi]), bukan menumpuk di bawah.
/// Tetap berupa [ListView] agar tarik-untuk-refresh jalan dan layar pendek
/// bisa di-scroll.
class HomeContent extends StatelessWidget {
  /// Nama depan yang sudah dikapitalisasi. Kosong = sapaan tanpa nama.
  final String namaDepan;
  final String? avatarUrl;
  final Book? book;
  final int selesai;
  final int target;
  final HomeSummary ringkasan;
  final VoidCallback onContinue;

  /// Waktu acuan untuk sapaan, hari ini, dan tahun target. Default: sekarang.
  final DateTime? sekarang;

  /// Linimasa animasi masuk 0..1 selama [durasiMasuk] (lihat [Linimasa]).
  /// Default: sudah selesai, jadi tampil langsung tanpa animasi.
  final Animation<double> masuk;

  const HomeContent({
    super.key,
    required this.namaDepan,
    required this.book,
    required this.selesai,
    required this.target,
    required this.ringkasan,
    required this.onContinue,
    this.avatarUrl,
    this.sekarang,
    this.masuk = kAlwaysCompleteAnimation,
  });

  /// Total durasi linimasa animasi masuk (dipakai controller di HomeScreen).
  static const durasiMasuk = Duration(milliseconds: Linimasa.totalMs);

  /// Kunci baris 7 hari, dipakai uji tata letak.
  static const kunciBarisHari = Key('beranda-baris-hari');

  /// Kunci teks "dari N buku tahun ini" (layar normal), dipakai uji.
  static const kunciKeteranganTarget = Key('beranda-keterangan-target');

  /// Sela antar-bagian: atas, header→buku, buku→target, target→statistik,
  /// statistik→7 hari, 7 hari→bottom nav.
  static const _jarakMin = [16.0, 16.0, 12.0, 12.0, 12.0, 12.0];
  static const _bobot = [2, 3, 2, 2, 2, 1];

  /// "Selamat sore, Nashiwa", atau "Selamat sore" bila nama kosong.
  static String sapaan(DateTime waktu, String nama) {
    final jam = waktu.hour;
    final bagian = jam >= 4 && jam <= 10
        ? 'pagi'
        : jam >= 11 && jam <= 14
        ? 'siang'
        : jam >= 15 && jam <= 17
        ? 'sore'
        : 'malam';
    return nama.isEmpty ? 'Selamat $bagian' : 'Selamat $bagian, $nama';
  }

  @override
  Widget build(BuildContext context) {
    final waktu = sekarang ?? DateTime.now();
    // Umpan balik perubahan data (angka, lingkaran hari) mati kalau
    // pengguna meminta animasi dikurangi.
    final animasiMati = MediaQuery.of(context).disableAnimations;

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: LayoutBuilder(
        builder: (context, c) {
          final s = Tata.skala(c);
          final sempit = Tata.sempit(c);
          final pendek = Tata.pendek(c);
          final padding = Tata.paddingSamping(c);
          final lebarKonten =
              math.min(c.maxWidth, Tata.lebarMaksKonten) - padding * 2;
          // Di tablet/browser yang sangat tinggi, konten tidak diregangkan.
          final tinggiIsi = math.min(c.maxHeight, Tata.tinggiMaksKonten);

          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(minHeight: c.maxHeight),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: Tata.lebarMaksKonten,
                      minHeight: tinggiIsi,
                    ),
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: padding),
                      child: KolomPengisi(
                        jarakMin: _jarakMin,
                        bobot: _bobot,
                        children: [
                          for (final (i, bagian) in [
                            _buildHeader(waktu, sempit: sempit, pendek: pendek),
                            BookCard(
                              book: book,
                              onContinue: onContinue,
                              skala: s,
                              sempit: sempit,
                              isiProgres: Linimasa.progres(masuk),
                              animasiMati: animasiMati,
                            ),
                            _buildTarget(waktu, s, sempit: sempit),
                            _buildStatRow(s, sempit: sempit, mati: animasiMati),
                            _buildWeek(
                              waktu,
                              s,
                              lebarKonten,
                              mati: animasiMati,
                            ),
                          ].indexed)
                            MasukBertahap(
                              animasi: Linimasa.bagian(masuk, i),
                              child: bagian,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeader(
    DateTime waktu, {
    required bool sempit,
    required bool pendek,
  }) {
    final b = book;
    final judul = b == null
        ? 'Yuk mulai\nbuku pertamamu.'
        : b.halamanTerakhir == 0
        ? 'Yuk mulai\nhalaman pertama.'
        : 'Hal. ${b.halamanTerakhir}\nmasih menunggumu.';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                sapaan(waktu, namaDepan),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.greeting,
              ),
              const SizedBox(height: 2),
              Text(
                judul,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: pendek ? AppText.homeTitleCompact : AppText.homeTitle,
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        AvatarCircle(
          inisial: namaDepan.isEmpty ? '?' : namaDepan[0].toUpperCase(),
          url: avatarUrl,
          size: sempit ? 40 : 46,
        ),
      ],
    );
  }

  BoxDecoration _kartu([Color warna = AppColors.card, bool border = true]) {
    return BoxDecoration(
      color: warna,
      borderRadius: BorderRadius.circular(AppSizes.radiusCard),
      border: border ? Border.all(color: AppColors.border) : null,
    );
  }

  /// Angka besar yang mengecil sendiri kalau tidak muat (mis. "1240").
  Widget _angka(String teks, TextStyle gaya) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: Text(teks, maxLines: 1, style: gaya),
  );

  Widget _buildTarget(DateTime waktu, double s, {required bool sempit}) {
    final angka = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 72),
      child: _angka('$selesai', AppText.bigNumberGreen),
    );
    final teksKeterangan = 'dari $target buku tahun ini';
    // Layar normal: satu baris dan selalu utuh. "Target 2026" memakai lebar
    // alaminya, keterangan mendapat SELURUH sisa lebar. Kalau tetap tidak
    // muat, keterangan sedikit mengecil (bukan dipotong dengan "...").
    // Layar sempit: boleh turun baris.
    final keterangan = sempit
        ? Text(
            teksKeterangan,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppText.body,
          )
        : FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              teksKeterangan,
              key: kunciKeteranganTarget,
              maxLines: 1,
              softWrap: false,
              style: AppText.body,
            ),
          );
    final labelTarget = Text(
      'Target ${waktu.year}',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppText.hintStrong,
    );

    return Container(
      padding: EdgeInsets.symmetric(horizontal: sempit ? 16 : 19, vertical: 12),
      decoration: _kartu(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Di layar sempit "Target 2026" turun ke baris sendiri.
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              angka,
              const SizedBox(width: 8),
              Expanded(child: keterangan),
              if (!sempit) ...[const SizedBox(width: 8), labelTarget],
            ],
          ),
          if (sempit) ...[const SizedBox(height: 4), labelTarget],
          const SizedBox(height: 10),
          _TargetShelf(
            target: target,
            selesai: selesai,
            skala: s,
            masuk: masuk,
          ),
        ],
      ),
    );
  }

  Widget _buildStatRow(double s, {required bool sempit, required bool mati}) {
    final padding = EdgeInsets.fromLTRB(
      sempit ? 14 : 18,
      14,
      sempit ? 14 : 18,
      12,
    );
    final tinggiMin = BoxConstraints(minHeight: 80 * s);

    Widget isiKartu(Widget label, Widget angka) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [label, const SizedBox(height: 6), angka],
    );

    Widget angkaSatuan(
      int nilai,
      TextStyle gayaAngka,
      String satuan,
      TextStyle gayaSatuan,
    ) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          AngkaBergerak(nilai: nilai, gaya: gayaAngka, mati: mati),
          const SizedBox(width: 6),
          Text(satuan, style: gayaSatuan),
        ],
      ),
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Container(
            constraints: tinggiMin,
            padding: padding,
            decoration: _kartu(),
            child: isiKartu(
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text('Minggu ini', style: AppText.body),
              ),
              angkaSatuan(
                ringkasan.menitMingguIni,
                AppText.bigNumber,
                'menit',
                AppText.body,
              ),
            ),
          ),
        ),
        SizedBox(width: sempit ? 10 : 14),
        Expanded(
          child: Container(
            constraints: tinggiMin,
            padding: padding,
            decoration: _kartu(AppColors.yellowSoft, false),
            child: isiKartu(
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DenyutSekali(
                      nilai: ringkasan.beruntun,
                      mati: mati,
                      child: const Icon(
                        Icons.local_fire_department_outlined,
                        size: 18,
                        color: AppColors.brown,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text('Beruntun', style: AppText.brownLabel),
                  ],
                ),
              ),
              angkaSatuan(
                ringkasan.beruntun,
                AppText.bigNumberBrown,
                'hari',
                AppText.brownUnit,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWeek(
    DateTime waktu,
    double s,
    double lebarKonten, {
    required bool mati,
  }) {
    const label = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    final hariIni = waktu.weekday - 1;
    // Diameter berskala, tapi 7 lingkaran + 6 jarak minimal 6 harus muat.
    final diameter = math.max(
      28.0,
      math.min(36 * s, (lebarKonten - 6 * 6) / 7),
    );

    return Row(
      key: kunciBarisHari,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (var i = 0; i < 7; i++)
          SizedBox(
            width: diameter,
            child: Column(
              children: [
                _LingkaranHari(
                  diameter: diameter,
                  ada: ringkasan.hariAktif[i],
                  hariIni: i == hariIni,
                  mati: mati,
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label[i],
                    maxLines: 1,
                    style: i == hariIni
                        ? AppText.dayLabelToday
                        : AppText.dayLabel,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Lingkaran satu hari. Saat berubah jadi tercentang (setelah sesi disimpan),
/// isi hijau muncul halus: scale 0.85 → 1 + fade, 220 ms. Saat pertama tampil
/// langsung pada keadaan akhirnya.
class _LingkaranHari extends StatelessWidget {
  final double diameter;
  final bool ada;
  final bool hariIni;
  final bool mati;

  const _LingkaranHari({
    required this.diameter,
    required this.ada,
    required this.hariIni,
    required this.mati,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: diameter,
      height: diameter,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: ada ? 1 : 0),
        duration: mati ? Duration.zero : const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        builder: (context, t, _) => Container(
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.card,
          ),
          // Ring digambar di depan isi supaya tetap terlihat.
          foregroundDecoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              // Hari ini diberi ring gelap
              color: hariIni
                  ? AppColors.textPrimary
                  : Color.lerp(AppColors.border, AppColors.primary, t)!,
              width: hariIni ? 2.5 : 1.5,
            ),
          ),
          child: t == 0
              ? null
              : Opacity(
                  opacity: t.clamp(0.0, 1.0),
                  child: Transform.scale(
                    scale: 0.85 + 0.15 * t,
                    child: Container(
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.primary,
                      ),
                      child: Icon(
                        Icons.check,
                        size: diameter * 0.55,
                        color: AppColors.white,
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

/// Deretan punggung buku sejumlah target: selesai berwarna, sisanya putus-putus.
class _TargetShelf extends StatelessWidget {
  final int target;
  final int selesai;
  final double skala;
  final Animation<double> masuk;
  const _TargetShelf({
    required this.target,
    required this.selesai,
    required this.masuk,
    this.skala = 1,
  });

  static const _tinggi = [
    37.0,
    31.0,
    40.0,
    34.0,
    32.0,
    39.0,
    31.0,
    37.0,
    41.0,
    32.0,
    33.0,
    39.0,
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        // Jarak maks. 6, mengecil kalau target besar, supaya deretan selalu
        // muat di lebar kartu (target 52 di layar 280 pun tidak meluap).
        final jarak = target > 1
            ? math.min(6.0, c.maxWidth * 0.25 / (target - 1))
            : 0.0;
        final lebar = math.min(
          20.0,
          (c.maxWidth - jarak * (target - 1)) / target,
        );

        return SizedBox(
          height: 42 * skala,
          child: Row(
            mainAxisAlignment: target <= 12
                ? MainAxisAlignment.spaceBetween
                : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < target; i++)
                Padding(
                  padding: EdgeInsets.only(
                    right: (target > 12 && i < target - 1) ? jarak : 0,
                  ),
                  child: i < selesai
                      // Buku selesai "ditaruh di rak": tumbuh dari bawah.
                      ? TumbuhDariBawah(
                          animasi: Linimasa.punggung(masuk, i, selesai),
                          child: Container(
                            width: lebar,
                            height: _tinggi[i % _tinggi.length] * skala,
                            decoration: BoxDecoration(
                              color:
                                  AppColors.finishedSpines[i %
                                      AppColors.finishedSpines.length],
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        )
                      : CustomPaint(
                          size: Size(
                            lebar,
                            _tinggi[i % _tinggi.length] * skala,
                          ),
                          painter: _DashedBoxPainter(),
                        ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Kotak bergaris putus-putus abu-abu.
class _DashedBoxPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.textHint
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(4)),
      );

    // Potong path menjadi dash pendek
    for (final metric in path.computeMetrics()) {
      double jarak = 0;
      while (jarak < metric.length) {
        canvas.drawPath(metric.extractPath(jarak, jarak + 4), paint);
        jarak += 7;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
