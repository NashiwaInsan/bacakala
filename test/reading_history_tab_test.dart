import 'dart:async';

import 'package:bacakala/models/reading_session.dart';
import 'package:bacakala/services/auth_service.dart';
import 'package:bacakala/widgets/reading_history_tab.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  final session = ReadingSession(
    id: 'session-1',
    bookId: 'book-1',
    userId: 'reader',
    halamanAwal: 12,
    halamanAkhir: 30,
    durasiMenit: 15,
    waktuMulai: DateTime(2026, 12, 6, 10),
  );

  Widget screen(
    Future<List<ReadingSession>> Function(String) loadSessions, {
    int revision = 0,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: ReadingHistoryTab(
          key: ValueKey(revision),
          bookId: 'book-1',
          loadSessions: loadSessions,
          emptyState: const Text('Belum ada riwayat membaca'),
        ),
      ),
    );
  }

  testWidgets('memuat riwayat buku dan menampilkan rincian sesi', (
    tester,
  ) async {
    final sessions = Completer<List<ReadingSession>>();
    await tester.pumpWidget(
      screen((bookId) {
        expect(bookId, 'book-1');
        return sessions.future;
      }),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    sessions.complete([session]);
    await tester.pumpAndSettle();

    expect(find.text('1 sesi membaca'), findsOneWidget);
    expect(find.text('Minggu, 6 Desember 2026'), findsOneWidget);
    expect(find.text('Halaman 12 \u2192 30'), findsOneWidget);
    expect(find.text('15 menit'), findsOneWidget);
    expect(find.text('+18 hal'), findsOneWidget);
  });

  testWidgets(
    'menampilkan keadaan kosong dan memuat ulang saat revisi berubah',
    (tester) async {
      Future<List<ReadingSession>> load(_) async => [];
      await tester.pumpWidget(screen(load));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada riwayat membaca'), findsOneWidget);

      await tester.pumpWidget(screen((_) async => [session], revision: 1));
      await tester.pumpAndSettle();
      expect(find.text('1 sesi membaca'), findsOneWidget);
    },
  );

  testWidgets('menampilkan pesan kegagalan dan bisa mencoba lagi', (
    tester,
  ) async {
    var attempts = 0;
    await tester.pumpWidget(
      screen((_) async {
        attempts++;
        if (attempts == 1) throw const ServiceException('Koneksi terputus');
        return [session];
      }),
    );
    await tester.pumpAndSettle();
    expect(find.text('Koneksi terputus'), findsOneWidget);

    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('1 sesi membaca'), findsOneWidget);
    expect(attempts, 2);
  });
}
