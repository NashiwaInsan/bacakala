import 'package:bacakala/models/reading_session.dart';
import 'package:bacakala/services/auth_service.dart';
import 'package:bacakala/theme/app_theme.dart';
import 'package:bacakala/utils/date_label.dart';
import 'package:material_ui/material_ui.dart';

class ReadingHistoryTab extends StatefulWidget {
  final String bookId;
  final Future<List<ReadingSession>> Function(String) loadSessions;
  final Widget emptyState;

  const ReadingHistoryTab({
    super.key,
    required this.bookId,
    required this.loadSessions,
    required this.emptyState,
  });

  @override
  State<ReadingHistoryTab> createState() => _ReadingHistoryTabState();
}

class _ReadingHistoryTabState extends State<ReadingHistoryTab> {
  late Future<List<ReadingSession>> _sessions;

  @override
  void initState() {
    super.initState();
    _sessions = widget.loadSessions(widget.bookId);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ReadingSession>>(
      future: _sessions,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }

        if (snapshot.hasError) {
          final error = snapshot.error;
          return ListView(
            padding: const EdgeInsets.all(AppSizes.screenPadding),
            children: [
              Text(
                error is ServiceException
                    ? error.message
                    : 'Riwayat membaca gagal dimuat.',
                textAlign: TextAlign.center,
                style: AppText.body,
              ),
              TextButton(
                onPressed: () {
                  setState(() {
                    _sessions = widget.loadSessions(widget.bookId);
                  });
                },
                child: const Text('Coba lagi'),
              ),
            ],
          );
        }

        final sessions = snapshot.requireData;
        if (sessions.isEmpty) return widget.emptyState;

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          itemCount: sessions.length + 1,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            if (index == 0) {
              return Text(
                '${sessions.length} sesi membaca',
                style: AppText.bodyStrong,
              );
            }

            return _SessionCard(session: sessions[index - 1]);
          },
        );
      },
    );
  }
}

class _SessionCard extends StatelessWidget {
  final ReadingSession session;

  const _SessionCard({required this.session});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppSizes.radiusCard),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(DateLabel.full(session.waktuMulai), style: AppText.bodyStrong),
          const SizedBox(height: 6),
          Text(
            'Halaman ${session.halamanAwal} \u2192 ${session.halamanAkhir}',
            style: AppText.body,
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              Text('${session.durasiMenit} menit', style: AppText.hintStrong),
              Text(
                '+${session.jumlahHalaman} hal',
                style: AppText.hintStrong.copyWith(color: AppColors.primary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
