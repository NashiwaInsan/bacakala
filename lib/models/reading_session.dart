class ReadingSession {
  final String id;
  final String bookId;
  final String userId;
  final int halamanAwal;
  final int halamanAkhir;
  final int durasiMenit;
  /// Waktu mulai sesi (kolom `waktu_mulai`).
  final DateTime waktuMulai;

  const ReadingSession({
    required this.id,
    required this.bookId,
    required this.userId,
    required this.halamanAwal,
    required this.halamanAkhir,
    required this.durasiMenit,
    required this.waktuMulai,
  });

  int get jumlahHalaman => (halamanAkhir - halamanAwal).clamp(0, 999999);

  factory ReadingSession.fromJson(Map<String, dynamic> json) {
    return ReadingSession(
      id: (json['id'] ?? '').toString(),
      bookId: (json['book_id'] ?? '').toString(),
      userId: (json['user_id'] ?? '').toString(),
      halamanAwal: (json['halaman_awal'] as num?)?.toInt() ?? 0,
      halamanAkhir: (json['halaman_akhir'] as num?)?.toInt() ?? 0,
      durasiMenit: (json['durasi_menit'] as num?)?.toInt() ?? 0,
      waktuMulai:
          DateTime.tryParse((json['waktu_mulai'] ?? '').toString())?.toLocal() ??
          DateTime.now(),
    );
  }
}