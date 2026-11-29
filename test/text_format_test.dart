import 'package:bacakala/utils/text_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('kapitalisasiNama', () {
    test('setiap kata diawali huruf besar', () {
      expect(kapitalisasiNama('nashiwa insan'), 'Nashiwa Insan');
    });

    test('huruf besar semua jadi huruf kecil kecuali awal kata', () {
      expect(kapitalisasiNama('NASHIWA'), 'Nashiwa');
    });

    test('spasi berlebih dirapikan', () {
      expect(kapitalisasiNama('  nashiwa   INSAN  '), 'Nashiwa Insan');
    });

    test('string kosong tetap kosong', () {
      expect(kapitalisasiNama(''), '');
      expect(kapitalisasiNama('   '), '');
    });
  });

  group('namaDariEmail', () {
    test('ambil kata pertama sebelum @, titik/garis bawah jadi spasi', () {
      expect(namaDariEmail('nashiwa.insan@mail.com'), 'Nashiwa');
      expect(namaDariEmail('NASHIWA_insan@mail.com'), 'Nashiwa');
    });

    test('email kosong menghasilkan string kosong', () {
      expect(namaDariEmail(''), '');
    });
  });
}
