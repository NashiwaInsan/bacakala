import 'package:material_ui/material_ui.dart';

import '../models/book.dart';
import '../theme/app_theme.dart';
import 'progress_bar.dart';

/// Kartu "Sedang Dibaca". Jika [book] null, tampil empty state.
class BookCard extends StatelessWidget {
  final Book? book;
  final VoidCallback onContinue;

  /// Faktor skala elemen visual (sampul), lihat `Tata.skala`.
  final double skala;

  /// Layar sempit: lebar sampul dibatasi 22% lebar kartu.
  final bool sempit;

  /// Faktor 0..1 untuk animasi bar progres terisi saat pertama tampil.
  final Animation<double> isiProgres;

  /// Matikan animasi perubahan nilai progres.
  final bool animasiMati;

  const BookCard({
    super.key,
    required this.book,
    required this.onContinue,
    this.skala = 1,
    this.sempit = false,
    this.isiProgres = kAlwaysCompleteAnimation,
    this.animasiMati = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppSizes.radiusCard),
        border: Border.all(color: AppColors.border),
      ),
      child: book == null ? _buildEmpty() : _buildBook(book!),
    );
  }

  Widget _buildEmpty() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Column(
        children: [
          const Icon(
            Icons.menu_book_outlined,
            size: 40,
            color: AppColors.primary,
          ),
          const SizedBox(height: 12),
          Text(
            'Belum ada buku yang sedang dibaca',
            textAlign: TextAlign.center,
            style: AppText.bodyStrong,
          ),
          const SizedBox(height: 4),
          Text(
            'Tambahkan buku ke rakmu untuk mulai melacak progres.',
            textAlign: TextAlign.center,
            style: AppText.caption,
          ),
        ],
      ),
    );
  }

  Widget _buildBook(Book b) {
    return LayoutBuilder(
      builder: (context, c) {
        // Sampul berskala dengan rasio tetap 1 : 1.5.
        var lebarSampul = 87 * skala;
        if (sempit) {
          final lebarKartu = c.maxWidth + 19 * 2;
          lebarSampul = lebarSampul.clamp(0.0, lebarKartu * 0.22);
        }
        final tinggiSampul = lebarSampul * 1.5;

        return Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Cover(book: b, lebar: lebarSampul, tinggi: tinggiSampul),
                SizedBox(width: sempit ? 12 : 16),
                Expanded(
                  // Minimal setinggi sampul agar progres rata bawah; tumbuh
                  // kalau isinya lebih tinggi (mis. huruf sistem diperbesar).
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: tinggiSampul),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'SEDANG DIBACA',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.overline,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              b.judul,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.bookTitle,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              b.penulis,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.body,
                            ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Pertama tampil: terisi 0 → nilai. Saat nilai
                              // berubah (mis. 59% → 62%): bergerak dari nilai
                              // lama ke baru. Teks di bawahnya langsung tampil.
                              TweenAnimationBuilder<double>(
                                tween: Tween(end: b.progres),
                                duration: animasiMati
                                    ? Duration.zero
                                    : const Duration(milliseconds: 600),
                                curve: Curves.easeOutCubic,
                                builder: (context, nilai, _) => AnimatedBuilder(
                                  animation: isiProgres,
                                  builder: (context, _) => ProgressBar(
                                    value: nilai * isiProgres.value,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'hal ${b.halamanTerakhir} / ${b.totalHalaman}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppText.caption,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Text('${b.persen}%', style: AppText.percent),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onContinue,
                // Minimal 52, boleh lebih tinggi kalau huruf diperbesar.
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                icon: const Icon(Icons.play_arrow_rounded, size: 28),
                label: const Text(
                  'Lanjutkan baca',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Sampul buku: gambar dari cover_url, atau placeholder bila kosong/gagal.
class _Cover extends StatelessWidget {
  final Book book;
  final double lebar;
  final double tinggi;
  const _Cover({required this.book, required this.lebar, required this.tinggi});

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(8);

    return Container(
      width: lebar,
      height: tinggi,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: book.coverUrl == null
            ? _placeholder()
            : Image.network(
                book.coverUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _placeholder(),
              ),
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      color: AppColors.coverDefault,
      padding: const EdgeInsets.fromLTRB(8, 10, 6, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Judul mengisi sisa tinggi; sampul kecil tidak membuatnya meluap.
          Expanded(
            child: Text(
              book.judul,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: AppText.coverTitle,
            ),
          ),
          // Tiga garis tipis
          for (var i = 0; i < 3; i++) ...[
            Container(
              height: 1,
              color: AppColors.coverText.withValues(alpha: 0.35),
            ),
            if (i < 2) const SizedBox(height: 4),
          ],
          const SizedBox(height: 10),
          Text(
            book.penulis.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.coverAuthor,
          ),
        ],
      ),
    );
  }
}
