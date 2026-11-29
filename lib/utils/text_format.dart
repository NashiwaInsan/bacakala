// Helper format teks untuk tampilan.

/// Setiap kata diawali huruf besar, sisanya huruf kecil.
/// Spasi berlebih dirapikan. Contoh: "  nashiwa   INSAN " -> "Nashiwa Insan".
String kapitalisasiNama(String nama) {
  final kata = nama.trim().split(RegExp(r'\s+')).where((k) => k.isNotEmpty);
  return kata
      .map((k) => k[0].toUpperCase() + k.substring(1).toLowerCase())
      .join(' ');
}

/// Nama depan dari email, dikapitalisasi.
/// Contoh: "nashiwa.insan@mail.com" -> "Nashiwa". Email kosong -> "".
String namaDariEmail(String email) {
  final lokal = email.split('@').first.replaceAll(RegExp(r'[._]'), ' ');
  final nama = kapitalisasiNama(lokal);
  return nama.isEmpty ? '' : nama.split(' ').first;
}
