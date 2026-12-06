import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/animasi_beranda.dart';
import '../../widgets/kerangka_auth.dart';
import '../../widgets/kolom_auth.dart';
import '../../widgets/kolom_pengisi.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _auth = AuthService();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _emailFokus = FocusNode();
  final _passFokus = FocusNode();
  bool _loading = false;

  /// true setelah tombol Masuk ditekan: semua error validasi ditampilkan.
  bool _sudahKirim = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _emailFokus.dispose();
    _passFokus.dispose();
    super.dispose();
  }

  void _pesan(String teks) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(teks)));
  }

  Future<void> _masuk() async {
    if (_loading) return;
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;

    // Validasi: error tampil di bawah kolom, fokus ke kolom pertama yang salah.
    setState(() => _sudahKirim = true);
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
      await _auth.signIn(email, pass);
      // Minta sistem menyimpan email & kata sandi (pengelola sandi).
      TextInput.finishAutofillContext();
      if (!mounted) return;
      // Ke Beranda dan hapus riwayat navigasi
      Navigator.of(context).pushNamedAndRemoveUntil('/home', (_) => false);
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
              horizontal: AppSizes.authPadding,
            ),
            child: _isi(masuk, pendek),
          ),
        );
      },
    );
  }

  Widget _isi(Animation<double> masuk, bool pendek) {
    // Bagian bawah muncul bertahap. Logo dan rak tidak dianimasikan
    // karena datang dari Hero Splash.
    Widget muncul(int i, Widget child) =>
        MasukBertahap(animasi: LinimasaAuth.bagian(masuk, i, 5), child: child);

    return KolomPengisi(
      // Sela: atas, logo–rak, rak–judul, judul–form, form–tombol,
      // tombol–daftar, bawah. Sisa ruang dibagi menurut bobot.
      jarakMin: pendek
          ? const [8, 12, 14, 14, 0, 0, 0]
          : const [16, 20, 20, 20, 4, 8, 4],
      bobot: const [4, 2, 2, 1, 1, 4, 1],
      children: [
        const Align(alignment: Alignment.centerLeft, child: _LogoLogin()),
        Align(
          alignment: Alignment.centerLeft,
          child: HeroRak(skala: pendek ? 0.7 : 1),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            muncul(
              0,
              Text(
                'Masuk dulu,\nlanjut halaman\nberikutnya.',
                style: pendek ? AppText.displayCompact : AppText.display,
              ),
            ),
            const SizedBox(height: 6),
            muncul(
              1,
              Text(
                'Rak, sesi, dan catatanmu tersimpan di akun ini.',
                style: AppText.subtitle,
              ),
            ),
          ],
        ),
        muncul(2, _form()),
        muncul(
          3,
          TombolUtama(label: 'Masuk', loading: _loading, onPressed: _masuk),
        ),
        muncul(
          4,
          Center(
            child: TautanAuth(
              onPressed: _loading
                  ? null
                  : () => Navigator.of(context).pushNamed('/register'),
              child: Text.rich(
                TextSpan(
                  text: 'Belum punya akun? ',
                  style: AppText.body,
                  children: [
                    TextSpan(
                      text: 'Daftar',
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
            autofillHints: const [AutofillHints.password],
            onSubmitted: (_) => _masuk(),
            validator: ValidasiAuth.kataSandi,
            paksaValidasi: _sudahKirim,
          ),
          // Area sentuh 48 px; jaraknya ke kolom tetap terlihat seperti desain.
          Align(
            alignment: Alignment.centerRight,
            child: TautanAuth(
              padding: EdgeInsets.zero,
              onPressed: _loading
                  ? null
                  : () => Navigator.of(context).pushNamed('/lupa-password'),
              child: Text('Lupa kata sandi?', style: AppText.link),
            ),
          ),
        ],
      ),
    );
  }
}

/// Logo kecil Login; Hero yang sama dengan logo besar di Splash.
class _LogoLogin extends StatelessWidget {
  const _LogoLogin();

  @override
  Widget build(BuildContext context) => HeroLogo(gaya: AppText.logo);
}
