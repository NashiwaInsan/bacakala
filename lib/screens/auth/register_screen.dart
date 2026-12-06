import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/animasi_beranda.dart';
import '../../widgets/kerangka_auth.dart';
import '../../widgets/kolom_auth.dart';
import '../../widgets/kolom_pengisi.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _auth = AuthService();
  final _namaCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _namaFokus = FocusNode();
  final _emailFokus = FocusNode();
  final _passFokus = FocusNode();
  bool _loading = false;

  /// true setelah tombol Daftar ditekan: semua error validasi ditampilkan.
  bool _sudahKirim = false;

  /// Tombol kembali (48 px, ikon 32 px) digeser ke kiri sejauh ini dari
  /// tepi konten supaya ikon chevron sejajar dengan teks di bawahnya.
  /// Isi lain diberi padding yang sama, jadi area sentuh tidak terpotong.
  static const _geserIkon = 20.0;

  @override
  void dispose() {
    _namaCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _namaFokus.dispose();
    _emailFokus.dispose();
    _passFokus.dispose();
    super.dispose();
  }

  void _pesan(String teks) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(teks)));
  }

  Future<void> _daftar() async {
    if (_loading) return;
    final nama = _namaCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;

    // Validasi: error tampil di bawah kolom, fokus ke kolom pertama yang salah.
    setState(() => _sudahKirim = true);
    if (ValidasiAuth.nama(nama) != null) {
      _namaFokus.requestFocus();
      return;
    }
    if (ValidasiAuth.email(email) != null) {
      _emailFokus.requestFocus();
      return;
    }
    if (ValidasiAuth.kataSandi(pass) != null) {
      _passFokus.requestFocus();
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    try {
      final langsungMasuk = await _auth.signUp(nama, email, pass);
      TextInput.finishAutofillContext();
      if (!mounted) return;
      if (langsungMasuk) {
        Navigator.of(context).pushNamedAndRemoveUntil('/home', (_) => false);
      } else {
        // Supabase mewajibkan konfirmasi email -> belum ada sesi
        _pesan('Cek email untuk konfirmasi akun');
        Navigator.of(context).pop();
      }
    } on ServiceException catch (e) {
      // Error dari server tetap SnackBar
      _pesan(e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return KerangkaAuth(
      builder: (context, area) {
        final pendek = KerangkaAuth.pendek(area);
        return MasukSetelahTransisi(
          durasi: LinimasaAuth.durasi,
          builder: (context, masuk) => Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.authPadding - _geserIkon,
            ),
            child: _isi(masuk, pendek),
          ),
        );
      },
    );
  }

  Widget _isi(Animation<double> masuk, bool pendek) {
    Widget muncul(int i, Widget child) => MasukBertahap(
      animasi: LinimasaAuth.bagian(masuk, i, 6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: _geserIkon),
        child: child,
      ),
    );

    return KolomPengisi(
      // Sela: atas, kembali–judul, judul–form, form–tombol, tombol–bantuan,
      // bantuan–masuk, bawah.
      jarakMin: pendek
          ? const [0, 4, 16, 16, 8, 0, 0]
          : const [8, 12, 28, 20, 16, 12, 8],
      bobot: const [1, 1, 2, 1, 1, 4, 1],
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: IconButton(
            tooltip: 'Kembali',
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(
              Icons.chevron_left,
              size: 32,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            muncul(
              0,
              Text(
                'Buat akun',
                style: pendek ? AppText.displayCompact : AppText.display,
              ),
            ),
            const SizedBox(height: 10),
            muncul(
              1,
              Text(
                'Satu akun untuk rak buku, sesi membaca, dan klub bacamu.',
                style: AppText.subtitle,
              ),
            ),
          ],
        ),
        muncul(2, _form()),
        muncul(
          3,
          TombolUtama(label: 'Daftar', loading: _loading, onPressed: _daftar),
        ),
        muncul(
          4,
          Text(
            'Profilmu dibuat otomatis setelah daftar.',
            textAlign: TextAlign.center,
            style: AppText.hint,
          ),
        ),
        muncul(
          5,
          Center(
            child: TautanAuth(
              onPressed: _loading ? null : () => Navigator.of(context).pop(),
              child: Text.rich(
                TextSpan(
                  text: 'Sudah punya akun? ',
                  style: AppText.body,
                  children: [
                    TextSpan(
                      text: 'Masuk',
                      style: AppText.link.copyWith(fontSize: 16),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _form() {
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          KolomAuth(
            label: 'Nama',
            controller: _namaCtrl,
            focusNode: _namaFokus,
            enabled: !_loading,
            keyboardType: TextInputType.name,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.name],
            onSubmitted: (_) => _emailFokus.requestFocus(),
            validator: ValidasiAuth.nama,
            paksaValidasi: _sudahKirim,
          ),
          const SizedBox(height: 16),
          KolomAuth(
            label: 'Email',
            controller: _emailCtrl,
            focusNode: _emailFokus,
            enabled: !_loading,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
            onSubmitted: (_) => _passFokus.requestFocus(),
            validator: ValidasiAuth.email,
            paksaValidasi: _sudahKirim,
          ),
          const SizedBox(height: 16),
          KolomAuth(
            label: 'Kata sandi',
            controller: _passCtrl,
            focusNode: _passFokus,
            enabled: !_loading,
            kataSandi: true,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.newPassword],
            onSubmitted: (_) => _daftar(),
            validator: ValidasiAuth.kataSandi,
            paksaValidasi: _sudahKirim,
            // Indikator syarat menggantikan teks error kolom ini.
            bawah: (context, pesanError) => SyaratKataSandi(
              terpenuhi: _passCtrl.text.length >= ValidasiAuth.panjangSandiMin,
              error: pesanError != null,
            ),
          ),
        ],
      ),
    );
  }
}

/// Indikator "Minimal 8 karakter" di bawah kolom kata sandi. Warnanya
/// berubah halus: abu-abu → hijau saat terpenuhi, merah saat jadi error.
class SyaratKataSandi extends StatelessWidget {
  final bool terpenuhi;
  final bool error;

  const SyaratKataSandi({
    super.key,
    required this.terpenuhi,
    required this.error,
  });

  static const _durasi = Duration(milliseconds: 200);

  @override
  Widget build(BuildContext context) {
    final warna = terpenuhi
        ? AppColors.primary
        : (error ? AppColors.danger : AppColors.textHint);

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: TweenAnimationBuilder<Color?>(
        tween: ColorTween(end: warna),
        duration: _durasi,
        builder: (context, c, _) => Row(
          children: [
            Icon(
              error && !terpenuhi ? Icons.close : Icons.check,
              size: 18,
              color: c,
            ),
            const SizedBox(width: 8),
            Text('Minimal 8 karakter', style: AppText.body.copyWith(color: c)),
          ],
        ),
      ),
    );
  }
}
