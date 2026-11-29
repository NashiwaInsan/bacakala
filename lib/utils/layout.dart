import 'package:material_ui/material_ui.dart';

/// Kategori area konten Beranda (di antara status bar dan bottom nav).
/// Dihitung dari constraints LayoutBuilder, BUKAN MediaQuery.size.
class Tata {
  Tata._();

  /// Tinggi area konten di iPhone 14 Pro, acuan desain.
  /// Diukur di Mobile Simulator (Edge): 390 × 695.
  static const tinggiAcuan = 695.0;

  /// Lebar maksimum konten di layar lebar (tablet/browser).
  static const lebarMaksKonten = 480.0;

  /// Di atas tinggi ini (tablet/browser) konten tidak diregangkan lagi,
  /// tapi diletakkan di tengah secara vertikal.
  static const tinggiMaksKonten = tinggiAcuan * 1.25;

  /// Faktor skala elemen visual, 0.88 (HP pendek) sampai 1.12 (HP tinggi).
  /// Di layar pendek selalu 0.88 supaya sebanyak mungkin isi muat.
  static double skala(BoxConstraints c) =>
      pendek(c) ? 0.88 : (c.maxHeight / tinggiAcuan).clamp(0.88, 1.12);

  /// Lebar < 340, mis. Galaxy Z Fold terlipat (280).
  static bool sempit(BoxConstraints c) => c.maxWidth < 340;

  /// Tinggi area < 600, mis. iPhone SE (±523).
  static bool pendek(BoxConstraints c) => c.maxHeight < 600;

  /// Lebar ≥ 600: tablet atau browser lebar.
  static bool lebar(BoxConstraints c) => c.maxWidth >= 600;

  /// Padding samping konten.
  static double paddingSamping(BoxConstraints c) => sempit(c) ? 16 : 24;
}
