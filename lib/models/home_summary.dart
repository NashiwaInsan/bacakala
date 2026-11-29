/// Ringkasan sesi membaca untuk Beranda (RPC `ringkasan_beranda`).
class HomeSummary {
  /// Total menit membaca Senin minggu ini s.d. hari ini.
  final int menitMingguIni;

  /// Jumlah hari berturut-turut yang punya minimal satu sesi.
  final int beruntun;

  /// 7 nilai Sen..Min: `true` jika hari itu ada sesi.
  final List<bool> hariAktif;

  const HomeSummary({
    required this.menitMingguIni,
    required this.beruntun,
    required this.hariAktif,
  });

  /// Dipakai saat data belum ada atau ringkasan gagal dimuat.
  static const kosong = HomeSummary(
    menitMingguIni: 0,
    beruntun: 0,
    hariAktif: [false, false, false, false, false, false, false],
  );

  /// Aman terhadap null dan panjang array yang tidak 7.
  factory HomeSummary.fromJson(Map<String, dynamic> json) {
    final mentah = json['hari_aktif'];
    final daftar = mentah is List ? mentah : const [];
    return HomeSummary(
      menitMingguIni: (json['menit_minggu_ini'] as num?)?.toInt() ?? 0,
      beruntun: (json['beruntun'] as num?)?.toInt() ?? 0,
      hariAktif: List.generate(
        7,
        (i) => i < daftar.length && daftar[i] == true,
      ),
    );
  }
}
