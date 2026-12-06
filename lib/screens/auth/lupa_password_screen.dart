import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import 'verify_otp_screen.dart';

/// Halaman Lupa kata sandi: kirim link verifikasi ke email pengguna.
/// Dibuat dari fondasi & komponen yang sama dengan ChangePasswordScreen.
class LupaPasswordScreen extends StatefulWidget {
  const LupaPasswordScreen({super.key});

  @override
  State<LupaPasswordScreen> createState() => _LupaPasswordScreenState();
}

class _LupaPasswordScreenState extends State<LupaPasswordScreen> {
  static const _kTerakhirKirim = 'lupa_password_terakhir_kirim';
  static const _jeda = Duration(minutes: 5);

  final _auth = AuthService();
  final _emailCtrl = TextEditingController();

  bool _mengirim = false;
  bool _terkirim = false;
  String? _error;
  int _sisaDetik = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _muatSisaJeda();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _muatSisaJeda() async {
    final prefs = await SharedPreferences.getInstance();
    final terakhirMs = prefs.getInt(_kTerakhirKirim);
    if (terakhirMs == null) return;

    final lewat = DateTime.now().millisecondsSinceEpoch - terakhirMs;
    final sisa = _jeda.inSeconds - (lewat ~/ 1000);
    if (sisa > 0 && mounted) {
      _mulaiHitungMundur(sisa);
    }
  }

  void _mulaiHitungMundur(int detik) {
    _timer?.cancel();
    setState(() => _sisaDetik = detik);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_sisaDetik <= 1) {
        t.cancel();
        setState(() => _sisaDetik = 0);
      } else {
        setState(() => _sisaDetik--);
      }
    });
  }

  Future<void> _catatWaktuKirim() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kTerakhirKirim, DateTime.now().millisecondsSinceEpoch);
    if (mounted) _mulaiHitungMundur(_jeda.inSeconds);
  }

  String _formatSisa(int detik) {
    final m = (detik ~/ 60).toString().padLeft(2, '0');
    final s = (detik % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  String? _validasi() {
    final email = _emailCtrl.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return 'Format email tidak valid';
    }
    return null;
  }

  Future<void> _kirim() async {
    if (_sisaDetik > 0) return;

    final pesan = _validasi();
    if (pesan != null) {
      setState(() {
        _error = pesan;
        _terkirim = false;
      });
      return;
    }

    setState(() {
      _mengirim = true;
      _error = null;
      _terkirim = false;
    });
    try {
      final email = _emailCtrl.text.trim();
      await _auth.sendPasswordResetEmail(email);
      await _catatWaktuKirim();
      if (!mounted) return;
      setState(() => _mengirim = false);
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => VerifyOtpScreen(email: email),
        ),
      );
    } on ServiceException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _mengirim = false;
        });
      }
    }
  }

  Widget _field({
    required String label,
    required TextEditingController ctrl,
    TextInputAction aksi = TextInputAction.done,
    VoidCallback? onSubmit,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.label),
        const SizedBox(height: 8),
        TextField(
          controller: ctrl,
          keyboardType: TextInputType.emailAddress,
          textInputAction: aksi,
          style: AppText.input,
          onSubmitted: onSubmit == null ? null : (_) => onSubmit(),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bisaKirim = !_mengirim && _sisaDetik == 0;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSizes.screenPadding,
            8,
            AppSizes.screenPadding,
            AppSizes.screenPadding,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Transform.translate(
                offset: const Offset(-12, 0),
                child: IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(
                    Icons.chevron_left,
                    size: 32,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text('Lupa kata sandi', style: AppText.display),
              const SizedBox(height: 10),
              Text(
                'Masukkan email akunmu untuk menerima link verifikasi lewat Gmail.',
                style: AppText.subtitle,
              ),
              const SizedBox(height: 28),
              _field(
                label: 'Email',
                ctrl: _emailCtrl,
                onSubmit: bisaKirim ? _kirim : null,
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                Text(
                  _error!,
                  style: AppText.body.copyWith(color: AppColors.danger),
                ),
              ],
              if (_terkirim) ...[
                const SizedBox(height: 16),
                Text(
                  'Link verifikasi telah dikirim ke ${_emailCtrl.text.trim()}. '
                  'Cek kotak masuk atau folder spam, lalu klik link tersebut.',
                  style: AppText.body.copyWith(color: AppColors.primary),
                ),
              ],
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: AppSizes.buttonHeight,
                child: FilledButton(
                  onPressed: bisaKirim ? _kirim : null,
                  child: _mengirim
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: AppColors.white,
                          ),
                        )
                      : Text(
                          _sisaDetik > 0
                              ? 'Kirim ulang dalam ${_formatSisa(_sisaDetik)}'
                              : 'Verify email',
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
