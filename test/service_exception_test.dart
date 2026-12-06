import 'package:bacakala/services/auth_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  PostgrestException dbError(String message, {String code = 'P0001'}) =>
      PostgrestException(message: message, code: code);

  group('ServiceException.from untuk error database', () {
    test('kode dari fungsi klub diterjemahkan ke bahasa Indonesia', () {
      expect(
        ServiceException.from(dbError('BUKAN_OWNER')).message,
        'Hanya pembuat klub yang dapat melakukan ini',
      );
      expect(
        ServiceException.from(dbError('OWNER_TIDAK_BISA_KELUAR')).message,
        'Pembuat klub tidak dapat keluar. Hapus klub jika tidak dipakai lagi',
      );
      expect(
        ServiceException.from(dbError('BUKAN_ANGGOTA')).message,
        'Kamu bukan anggota klub ini',
      );
    });

    test('kode dari trigger sesi baca diterjemahkan', () {
      expect(
        ServiceException.from(dbError('HALAMAN_MELEBIHI_TOTAL')).message,
        'Halaman melebihi jumlah halaman buku',
      );
      expect(
        ServiceException.from(dbError('BUKU_BUKAN_MILIK_ANDA')).message,
        'Buku ini bukan milik akunmu',
      );
    });

    test('ditolak RLS (42501) menjadi pesan izin', () {
      expect(
        ServiceException.from(dbError('new row violates row-level security policy', code: '42501')).message,
        'Kamu tidak punya izin untuk aksi ini',
      );
    });

    test('error database lain tetap pesan umum', () {
      expect(
        ServiceException.from(dbError('sesuatu yang lain', code: '12345')).message,
        'Gagal memuat data, coba lagi',
      );
    });

    test('ServiceException yang sudah ada tidak dibungkus ulang', () {
      const asli = ServiceException('pesan asli');
      expect(ServiceException.from(asli), same(asli));
    });
  });
}
