import 'package:bacakala/models/home_summary.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('HomeSummary.fromJson', () {
    test('membaca data lengkap dari RPC', () {
      final s = HomeSummary.fromJson({
        'menit_minggu_ini': 45,
        'beruntun': 2,
        'hari_aktif': [true, true, false, false, false, false, false],
      });
      expect(s.menitMingguIni, 45);
      expect(s.beruntun, 2);
      expect(s.hariAktif, [true, true, false, false, false, false, false]);
    });

    test('null menjadi 0 dan 7x false', () {
      final s = HomeSummary.fromJson({
        'menit_minggu_ini': null,
        'beruntun': null,
        'hari_aktif': null,
      });
      expect(s.menitMingguIni, 0);
      expect(s.beruntun, 0);
      expect(s.hariAktif, List.filled(7, false));
    });

    test('array yang kurang dari 7 dilengkapi false', () {
      final s = HomeSummary.fromJson({'hari_aktif': [true]});
      expect(s.hariAktif.length, 7);
      expect(s.hariAktif.first, isTrue);
      expect(s.hariAktif.skip(1), everyElement(isFalse));
    });

    test('HomeSummary.kosong bernilai nol', () {
      expect(HomeSummary.kosong.menitMingguIni, 0);
      expect(HomeSummary.kosong.beruntun, 0);
      expect(HomeSummary.kosong.hariAktif, List.filled(7, false));
    });
  });
}
