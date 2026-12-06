import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Error ramah pengguna. Semua service melempar ini, bukan error mentah.
class ServiceException implements Exception {
  final String message;
  const ServiceException(this.message);

  /// Ubah error apa pun (Supabase, jaringan, dll.) jadi pesan bahasa Indonesia.
  factory ServiceException.from(Object error) {
    if (error is ServiceException) return error;

    final teks = error.toString().toLowerCase();

    // Masalah jaringan
    if (teks.contains('socketexception') ||
        teks.contains('failed host lookup') ||
        teks.contains('clientexception') ||
        teks.contains('xmlhttprequest') ||
        teks.contains('network') ||
        teks.contains('timeout')) {
      return const ServiceException('Tidak ada koneksi internet');
    }

    if (error is AuthException) {
      final pesan = error.message.toLowerCase();
      final kode = (error.code ?? '').toLowerCase();
      if (pesan.contains('invalid login credentials') ||
          kode == 'invalid_credentials') {
        return const ServiceException('Email atau kata sandi salah');
      }
      if (pesan.contains('already registered') ||
          kode == 'user_already_exists' ||
          kode == 'email_exists') {
        return const ServiceException('Email sudah terdaftar');
      }
      if (pesan.contains('email not confirmed') ||
          kode == 'email_not_confirmed') {
        return const ServiceException(
          'Email belum dikonfirmasi, cek kotak masukmu',
        );
      }
      if (kode == 'weak_password' || pesan.contains('password should be')) {
        return const ServiceException('Kata sandi terlalu lemah');
      }
      if (pesan.contains('rate limit') || kode.contains('rate_limit')) {
        return const ServiceException(
          'Terlalu banyak percobaan, coba lagi nanti',
        );
      }
      if (pesan.contains('invalid') && pesan.contains('email')) {
        return const ServiceException('Format email tidak valid');
      }
      return const ServiceException('Gagal masuk, coba lagi');
    }

    if (error is PostgrestException) {
      // 42P01 / PGRST205 = tabel belum ada
      if (error.code == '42P01' || error.code == 'PGRST205') {
        return const ServiceException(
          'Data belum tersedia (tabel belum dibuat di Supabase)',
        );
      }
      // Pesan dari fungsi dan trigger database (raise exception 'KODE').
      final pesanDatabase = _pesanDatabase.entries
          .where((e) => error.message.contains(e.key))
          .map((e) => e.value)
          .firstOrNull;
      if (pesanDatabase != null) return ServiceException(pesanDatabase);

      // 42501 = ditolak oleh Row Level Security atau hak akses
      if (error.code == '42501') {
        return const ServiceException('Kamu tidak punya izin untuk aksi ini');
      }
      return const ServiceException('Gagal memuat data, coba lagi');
    }

    return const ServiceException('Terjadi kesalahan, coba lagi');
  }

  /// Kode error dari fungsi dan trigger Supabase (folder supabase/) dan
  /// pesan yang ditampilkan ke pengguna.
  static const Map<String, String> _pesanDatabase = {
    'BELUM_LOGIN': 'Sesi login berakhir. Silakan masuk ulang.',
    'DATA_TIDAK_LENGKAP': 'Nama klub dan judul buku wajib diisi',
    'TARGET_SUDAH_LEWAT': 'Target selesai tidak boleh sebelum hari ini',
    'BUKAN_OWNER': 'Hanya pembuat klub yang dapat melakukan ini',
    'OWNER_TIDAK_BISA_KELUAR':
        'Pembuat klub tidak dapat keluar. Hapus klub jika tidak dipakai lagi',
    'BUKAN_ANGGOTA': 'Kamu bukan anggota klub ini',
    'KODE_TIDAK_DITEMUKAN': 'Kode undangan tidak ditemukan',
    'HALAMAN_MELEBIHI_TOTAL': 'Halaman melebihi jumlah halaman buku',
    'BUKU_BUKAN_MILIK_ANDA': 'Buku ini bukan milik akunmu',
  };

  @override
  String toString() => message;
}

/// Semua urusan login/daftar/keluar lewat sini.
class AuthService {
  static bool sedangRecovery = false;
  SupabaseClient get _client => Supabase.instance.client;

  User? get currentUser => _client.auth.currentUser;
  Session? get currentSession => _client.auth.currentSession;

  /// Stream setiap kali status login berubah.
  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  /// Daftar akun baru. Nama dikirim lewat metadata agar trigger di database
  /// bisa membuat baris profil otomatis.
  /// Mengembalikan true jika langsung punya sesi (tanpa konfirmasi email).
  Future<bool> signUp(String nama, String email, String password) async {
    try {
      final res = await _client.auth.signUp(
        email: email,
        password: password,
        data: {'nama': nama},
      );
      return res.session != null;
    } catch (e) {
      throw ServiceException.from(e);
    }
  }

  Future<void> signIn(String email, String password) async {
    try {
      await _client.auth.signInWithPassword(email: email, password: password);
    } catch (e) {
      throw ServiceException.from(e);
    }
  }

  /// Ganti kata sandi akun yang sedang login.
  /// Kata sandi lama diperiksa dulu dengan masuk ulang, supaya orang lain yang
  /// memegang HP yang sedang terbuka tidak bisa mengganti kata sandinya.
  Future<void> changePassword(String lama, String baru) async {
    final email = currentUser?.email;
    if (email == null) {
      throw const ServiceException('Sesi berakhir, silakan masuk lagi');
    }

    try {
      await _client.auth.signInWithPassword(email: email, password: lama);
    } on AuthException catch (e) {
      final salah =
          e.code == 'invalid_credentials' ||
          e.message.toLowerCase().contains('invalid login credentials');
      if (salah) throw const ServiceException('Kata sandi lama salah');
      throw ServiceException.from(e);
    } catch (e) {
      throw ServiceException.from(e);
    }

    try {
      await _client.auth.updateUser(UserAttributes(password: baru));
    } on AuthException catch (e) {
      if (e.code == 'same_password') {
        throw const ServiceException(
          'Kata sandi baru harus berbeda dari yang lama',
        );
      }
      final pesan = ServiceException.from(e).message;
      // Pesan umum untuk AuthException adalah untuk login, tidak cocok di sini.
      throw ServiceException(
        pesan == 'Gagal masuk, coba lagi'
            ? 'Gagal mengganti kata sandi, coba lagi'
            : pesan,
      );
    } catch (e) {
      throw ServiceException.from(e);
    }
  }

  static const resetRedirectUrl = 'bacakala://reset-password';

  /// Kirim email verifikasi (kode OTP) untuk atur ulang kata sandi.
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _client.auth.resetPasswordForEmail(
        email,
        redirectTo: kIsWeb ? Uri.base.origin : resetRedirectUrl,
      );
    } on AuthException catch (e) {
      final pesan = ServiceException.from(e).message;
      throw ServiceException(
        pesan == 'Gagal masuk, coba lagi'
            ? 'Gagal mengirim email verifikasi, coba lagi'
            : pesan,
      );
    } catch (e) {
      throw ServiceException.from(e);
    }
  }

  /// Verifikasi kode OTP 6 digit dari email reset kata sandi.
  Future<void> verifyRecoveryOtp({
    required String email,
    required String token,
  }) async {
    try {
      sedangRecovery = true;
      await _client.auth.verifyOTP(
        email: email,
        token: token,
        type: OtpType.recovery,
      );
    } on AuthException catch (e) {
      sedangRecovery = false;
      final kode = (e.code ?? '').toLowerCase();
      final pesan = e.message.toLowerCase();
      if (kode == 'otp_expired' ||
          pesan.contains('expired') ||
          pesan.contains('invalid')) {
        throw const ServiceException('Kode OTP salah atau sudah kedaluwarsa');
      }
      final ramah = ServiceException.from(e).message;
      throw ServiceException(
        ramah == 'Gagal masuk, coba lagi'
            ? 'Kode OTP tidak valid, coba lagi'
            : ramah,
      );
    } catch (e) {
      sedangRecovery = false;
      throw ServiceException.from(e);
    }
  }

  /// Simpan kata sandi baru setelah user membuka link verifikasi dari email.
  Future<void> updateRecoveredPassword(String baru) async {
    try {
      await _client.auth.updateUser(UserAttributes(password: baru));
      sedangRecovery = false;
    } on AuthException catch (e) {
      if (e.code == 'same_password') {
        throw const ServiceException(
          'Kata sandi baru harus berbeda dari yang lama',
        );
      }
      final pesan = ServiceException.from(e).message;
      throw ServiceException(
        pesan == 'Gagal masuk, coba lagi'
            ? 'Gagal mengganti kata sandi, coba lagi'
            : pesan,
      );
    } catch (e) {
      throw ServiceException.from(e);
    }
  }

  Future<void> signOut() async {
    try {
      sedangRecovery = false;
      await _client.auth.signOut();
    } catch (e) {
      throw ServiceException.from(e);
    }
  }
}
