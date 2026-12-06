import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../utils/layout.dart';
import '../utils/navigasi_tab.dart';

/// Navigasi bawah: Beranda, Rak, Klub, Statistik, Profil.
///
/// Semua tab dibuka lewat [NavigasiTab.buka]: arah geser mengikuti posisi
/// tombol dan tumpukan tetap `[Beranda]` atau `[Beranda, tab]`.
///
/// Navbar dibungkus [Hero] bertag tetap, jadi selama transisi antar-tab ia
/// "terbang" dari posisi yang sama ke posisi yang sama (terlihat diam),
/// sementara pil hijau berpindah halus ke tab tujuan.
class BottomNavBar extends StatelessWidget {
  final int currentIndex;

  /// Opsional: dipanggil saat pengguna kembali ke halaman ini setelah
  /// membuka tab lain dari navbar ini. Dipakai Beranda untuk muat ulang.
  final VoidCallback? onKembali;

  /// Hanya untuk shuttle Hero: tab asal pil dan progres perpindahannya
  /// (0 = pil di [_dari], 1 = pil di [currentIndex]).
  final int? _dari;
  final double _progres;

  const BottomNavBar({super.key, required this.currentIndex, this.onKembali})
    : _dari = null,
      _progres = 1;

  const BottomNavBar._terbang(this.currentIndex, this._dari, this._progres)
    : onKembali = null;

  static const int klubIndex = 2;
  static const int statistikIndex = 3;

  /// Tag Hero navbar; sama di semua halaman tab.
  static const tagHero = 'navbar-bawah';

  static const _item = <(String, IconData)>[
    ('Beranda', Icons.home_outlined),
    ('Rak', Icons.collections_bookmark_outlined),
    ('Klub', Icons.people_outline),
    ('Statistik', Icons.bar_chart),
    ('Profil', Icons.person_outline),
  ];

  /// HP berbentuk "klasik" (rasio tinggi/lebar < 1.9, mis. iPhone SE 667/375)
  /// tidak punya garis home, jadi cukup 8. HP layar penuh (iPhone 14, S20)
  /// minimum 20. Tidak bisa dari inset karena di simulator web insetnya 0.
  static double _jarakBawahMin(BuildContext context) {
    final ukuran = MediaQuery.sizeOf(context);
    if (ukuran.width <= 0) return 20;
    return ukuran.height / ukuran.width < 1.9 ? 8 : 20;
  }

  void _handleTap(BuildContext context, int i) {
    if (i == currentIndex) return;

    final selesai = NavigasiTab.buka(context, dari: currentIndex, ke: i);
    final kembali = onKembali;
    if (kembali != null) selesai.then((_) => kembali());
  }

  /// Shuttle Hero: navbar yang sama, pil berpindah dari tab asal ke tujuan
  /// mengikuti animasi penerbangan (push maupun pop).
  static Widget _shuttle(
    BuildContext flightContext,
    Animation<double> animation,
    HeroFlightDirection arah,
    BuildContext dariContext,
    BuildContext keContext,
  ) {
    int indeks(BuildContext c) =>
        c.findAncestorWidgetOfExactType<BottomNavBar>()?.currentIndex ?? 0;
    final dari = indeks(dariContext);
    final ke = indeks(keContext);

    return Material(
      type: MaterialType.transparency,
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, _) => BottomNavBar._terbang(
          ke,
          dari,
          arah == HeroFlightDirection.push
              ? animation.value
              : 1 - animation.value,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Shuttle tidak perlu Hero lagi (sudah berada di dalam penerbangan).
    if (_dari != null) return _isi(context);
    return Hero(
      tag: tagHero,
      flightShuttleBuilder: _shuttle,
      child: _isi(context),
    );
  }

  Widget _isi(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.card,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      // Jarak bawah = nilai terbesar antara inset perangkat dan minimum,
      // supaya label tidak tertutup garis home (mis. di simulator web yang
      // insetnya 0) tanpa menjadi dobel di iPhone asli.
      child: SafeArea(
        top: false,
        minimum: EdgeInsets.only(bottom: _jarakBawahMin(context)),
        // Di layar lebar (tablet/browser) item tetap di tengah selebar
        // konten Beranda; latar putih tetap penuh.
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Tata.lebarMaksKonten),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 10, 8, 4),
              child: Row(
                children: [
                  for (var i = 0; i < _item.length; i++)
                    Expanded(child: _buildItem(context, i)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Seberapa "aktif" item ke-[i]: 1 aktif penuh, 0 tidak aktif. Di luar
  /// penerbangan Hero nilainya selalu 0 atau 1.
  double _kadarAktif(int i) {
    final dari = _dari;
    if (dari == null) return i == currentIndex ? 1 : 0;
    var nilai = 0.0;
    if (i == currentIndex) nilai += _progres;
    if (i == dari) nilai += 1 - _progres;
    return nilai.clamp(0.0, 1.0);
  }

  Widget _buildItem(BuildContext context, int i) {
    final kadar = _kadarAktif(i);
    final aktif = kadar >= 0.5;
    final warna = Color.lerp(
      AppColors.textSecondary,
      AppColors.primary,
      kadar,
    )!;

    return InkWell(
      onTap: _dari == null ? () => _handleTap(context, i) : null,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Pil hijau muda di belakang ikon untuk item aktif. Lebar 64
          // otomatis menyempit kalau slot item lebih kecil (layar sempit).
          Container(
            width: 64,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.primarySoft.withValues(
                alpha: AppColors.primarySoft.a * kadar,
              ),
              borderRadius: BorderRadius.circular(17),
            ),
            child: Icon(_item[i].$2, size: 26, color: warna),
          ),
          const SizedBox(height: 4),
          // Label tidak boleh pindah baris atau terpotong: mengecil sedikit
          // kalau slotnya terlalu sempit (mis. "Statistik" di lebar 280).
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _item[i].$1,
              maxLines: 1,
              softWrap: false,
              style: _dari == null
                  ? (aktif ? AppText.navActive : AppText.navInactive)
                  : TextStyle.lerp(
                      AppText.navInactive,
                      AppText.navActive,
                      kadar,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
