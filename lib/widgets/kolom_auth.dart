import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Aturan validasi form Login dan Register. Mengembalikan pesan error,
/// atau null kalau isinya sudah benar.
class ValidasiAuth {
  ValidasiAuth._();

  static final _polaEmail = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static const panjangSandiMin = 8;

  static String? nama(String nilai) =>
      nilai.trim().isEmpty ? 'Nama wajib diisi' : null;

  static String? email(String nilai) {
    final teks = nilai.trim();
    if (teks.isEmpty) return 'Email wajib diisi';
    if (!_polaEmail.hasMatch(teks)) return 'Format email tidak valid';
    return null;
  }

  static String? kataSandi(String nilai) {
    if (nilai.isEmpty) return 'Kata sandi wajib diisi';
    if (nilai.length < panjangSandiMin) return 'Kata sandi minimal 8 karakter';
    return null;
  }
}

/// Kolom isian halaman Login/Register: label di atas, kolom putih, dan
/// pesan error di bawah kolom (bukan SnackBar).
///
/// Error tampil kalau [paksaValidasi] true (tombol utama sudah ditekan) atau
/// kolom pernah diisi lalu ditinggalkan. Setelah tampil, error ikut hilang
/// begitu isinya diperbaiki.
class KolomAuth extends StatefulWidget {
  final String label;
  final TextEditingController controller;
  final FocusNode? focusNode;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final TextCapitalization textCapitalization;

  /// Mengembalikan pesan error, atau null kalau valid.
  final String? Function(String nilai)? validator;

  /// true setelah tombol utama ditekan: error ditampilkan walau kolom
  /// belum pernah disentuh.
  final bool paksaValidasi;

  /// Mode kata sandi: teks disembunyikan + tombol mata tampil/sembunyi.
  final bool kataSandi;
  final bool enabled;

  /// Opsional: pengganti teks error di bawah kolom (mis. indikator
  /// "Minimal 8 karakter" di Register). Menerima pesan error yang sedang
  /// tampil (null kalau tidak ada). Border kolom tetap ikut berwarna error.
  final Widget Function(BuildContext context, String? pesanError)? bawah;

  const KolomAuth({
    super.key,
    required this.label,
    required this.controller,
    this.focusNode,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.onSubmitted,
    this.onChanged,
    this.textCapitalization = TextCapitalization.none,
    this.validator,
    this.paksaValidasi = false,
    this.kataSandi = false,
    this.enabled = true,
    this.bawah,
  });

  @override
  State<KolomAuth> createState() => _KolomAuthState();
}

class _KolomAuthState extends State<KolomAuth> {
  FocusNode? _fokusSendiri;
  FocusNode get _fokus => widget.focusNode ?? (_fokusSendiri ??= FocusNode());

  /// true setelah kolom pernah diisi lalu ditinggalkan (fokus pindah).
  bool _ditinggalkan = false;
  bool _tersembunyi = true;

  @override
  void initState() {
    super.initState();
    _fokus.addListener(_saatFokusBerubah);
    widget.controller.addListener(_saatTeksBerubah);
  }

  @override
  void didUpdateWidget(KolomAuth lama) {
    super.didUpdateWidget(lama);
    if (lama.focusNode != widget.focusNode) {
      (lama.focusNode ?? _fokusSendiri)?.removeListener(_saatFokusBerubah);
      _fokus.addListener(_saatFokusBerubah);
    }
    if (lama.controller != widget.controller) {
      lama.controller.removeListener(_saatTeksBerubah);
      widget.controller.addListener(_saatTeksBerubah);
    }
  }

  @override
  void dispose() {
    _fokus.removeListener(_saatFokusBerubah);
    widget.controller.removeListener(_saatTeksBerubah);
    _fokusSendiri?.dispose();
    super.dispose();
  }

  void _saatFokusBerubah() {
    if (!_fokus.hasFocus && widget.controller.text.isNotEmpty) {
      setState(() => _ditinggalkan = true);
    }
  }

  // Bangun ulang supaya error ikut hilang/berubah saat isinya diperbaiki.
  void _saatTeksBerubah() => setState(() {});

  String? get _pesanError {
    if (!(widget.paksaValidasi || _ditinggalkan)) return null;
    return widget.validator?.call(widget.controller.text);
  }

  @override
  Widget build(BuildContext context) {
    final pesan = _pesanError;
    final adaError = pesan != null;
    final borderError = AppTheme.borderKolom(AppColors.danger);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label, style: AppText.label),
        const SizedBox(height: 8),
        TextFormField(
          controller: widget.controller,
          focusNode: _fokus,
          enabled: widget.enabled,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          autofillHints: widget.autofillHints,
          textCapitalization: widget.textCapitalization,
          onFieldSubmitted: widget.onSubmitted,
          onChanged: widget.onChanged,
          obscureText: widget.kataSandi && _tersembunyi,
          autocorrect: !widget.kataSandi,
          enableSuggestions: !widget.kataSandi,
          style: AppText.input,
          // Saat keyboard terbuka, sisakan ruang di bawah kolom supaya
          // tombol utama di bawahnya ikut terlihat.
          scrollPadding: const EdgeInsets.fromLTRB(20, 20, 20, 160),
          decoration: InputDecoration(
            enabledBorder: adaError ? borderError : null,
            focusedBorder: adaError ? borderError : null,
            suffixIcon: widget.kataSandi ? _tombolMata() : null,
          ),
        ),
        if (widget.bawah != null)
          widget.bawah!(context, pesan)
        else
          PesanErrorKolom(pesan: pesan),
      ],
    );
  }

  Widget _tombolMata() {
    return IconButton(
      tooltip: _tersembunyi ? 'Tampilkan kata sandi' : 'Sembunyikan kata sandi',
      onPressed: widget.enabled
          ? () => setState(() => _tersembunyi = !_tersembunyi)
          : null,
      icon: Icon(
        _tersembunyi
            ? Icons.visibility_outlined
            : Icons.visibility_off_outlined,
        color: AppColors.textSecondary,
      ),
    );
  }
}

/// Teks error kecil di bawah kolom. Ruangnya muncul/hilang dengan halus.
class PesanErrorKolom extends StatelessWidget {
  final String? pesan;
  const PesanErrorKolom({super.key, required this.pesan});

  @override
  Widget build(BuildContext context) {
    final teks = pesan;
    return AnimatedSize(
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOut,
      alignment: Alignment.topLeft,
      child: teks == null
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Semantics(
                liveRegion: true,
                child: Text(teks, style: AppText.error),
              ),
            ),
    );
  }
}

/// Tombol utama (Masuk/Daftar) setinggi [AppSizes.buttonHeight] dengan
/// state loading berupa spinner putih.
class TombolUtama extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  const TombolUtama({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSizes.buttonHeight,
      width: double.infinity,
      child: FilledButton(
        onPressed: loading ? null : onPressed,
        child: loading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppColors.white,
                ),
              )
            : Text(label),
      ),
    );
  }
}

/// Teks tautan (mis. "Lupa kata sandi?", "Belum punya akun? Daftar") dengan
/// area sentuh minimal 48 px tinggi. Tampilan teksnya tidak berubah; saat
/// nonaktif dibuat pudar.
class TautanAuth extends StatelessWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final EdgeInsetsGeometry padding;

  const TautanAuth({
    super.key,
    required this.child,
    required this.onPressed,
    this.padding = const EdgeInsets.symmetric(horizontal: 8),
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: onPressed == null ? 0.5 : 1,
      duration: const Duration(milliseconds: 150),
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          padding: padding,
          minimumSize: const Size(48, 48),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: child,
      ),
    );
  }
}
