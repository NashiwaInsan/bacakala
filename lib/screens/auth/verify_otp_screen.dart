import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';

/// Halaman Verifikasi OTP 6 digit setelah email verifikasi dikirim.
/// Duplikasi dari LupaPasswordScreen agar tampilan, fondasi, dan komponen tetap sama.
class VerifyOtpScreen extends StatefulWidget {
  final String email;

  const VerifyOtpScreen({super.key, required this.email});

  @override
  State<VerifyOtpScreen> createState() => _VerifyOtpScreenState();
}

class _VerifyOtpScreenState extends State<VerifyOtpScreen> {
  static const _kTerakhirKirim = 'lupa_password_terakhir_kirim';
  static const _jeda = Duration(minutes: 5);
  static const _jumlahDigit = 6;

  final _auth = AuthService();
  final _ctrls = List.generate(_jumlahDigit, (_) => TextEditingController());
  final _fokus = List.generate(_jumlahDigit, (_) => FocusNode());

  bool _memverifikasi = false;
  bool _mengirimUlang = false;
  String? _error;
  String? _info;
  int _sisaDetik = 0;
  Timer? _timer;

  String get _kode => _ctrls.map((c) => c.text).join();

  @override
  void initState() {
    super.initState();
    _muatSisaJeda();
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in _ctrls) {
      c.dispose();
    }
    for (final f in _fokus) {
      f.dispose();
    }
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
    if (_kode.length != _jumlahDigit) return 'Kode OTP harus 6 digit';
    return null;
  }

  void _onDigitChanged(int index, String value) {
    if (value.length > 1) {
      // Dukungan paste kode langsung (mis. 6 digit sekaligus)
      final digits = value.replaceAll(RegExp(r'\D'), '');
      for (var i = 0; i < _jumlahDigit - index && i < digits.length; i++) {
        _ctrls[index + i].text = digits[i];
      }
      final next = (index + digits.length).clamp(0, _jumlahDigit - 1);
      if (index + digits.length >= _jumlahDigit) {
        _fokus[_jumlahDigit - 1].unfocus();
      } else {
        _fokus[next].requestFocus();
      }
      return;
    }

    if (value.isNotEmpty) {
      if (index < _jumlahDigit - 1) {
        _fokus[index + 1].requestFocus();
      } else {
        _fokus[index].unfocus();
      }
    } else if (index > 0) {
      _fokus[index - 1].requestFocus();
    }
  }

  Future<void> _verifikasi() async {
    final pesan = _validasi();
    if (pesan != null) {
      setState(() {
        _error = pesan;
        _info = null;
      });
      return;
    }

    setState(() {
      _memverifikasi = true;
      _error = null;
      _info = null;
    });
    try {
      await _auth.verifyRecoveryOtp(email: widget.email, token: _kode);
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed('/new-password');
    } on ServiceException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _memverifikasi = false;
        });
      }
    }
  }

  Future<void> _kirimUlang() async {
    if (_sisaDetik > 0 || _mengirimUlang) return;

    setState(() {
      _mengirimUlang = true;
      _error = null;
      _info = null;
    });
    try {
      await _auth.sendPasswordResetEmail(widget.email);
      await _catatWaktuKirim();
      if (mounted) {
        setState(() {
          _mengirimUlang = false;
          _info = 'Kode OTP baru telah dikirim ke ${widget.email}.';
        });
      }
    } on ServiceException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _mengirimUlang = false;
        });
      }
    }
  }

  Widget _otpBoxes() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Kode OTP', style: AppText.label),
        const SizedBox(height: 8),
        Row(
          children: List.generate(_jumlahDigit, (i) {
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: i < _jumlahDigit - 1 ? 8 : 0),
                child: Focus(
                  onKeyEvent: (_, event) {
                    if (event is KeyDownEvent &&
                        event.logicalKey == LogicalKeyboardKey.backspace &&
                        _ctrls[i].text.isEmpty &&
                        i > 0) {
                      _ctrls[i - 1].clear();
                      _fokus[i - 1].requestFocus();
                      return KeyEventResult.handled;
                    }
                    return KeyEventResult.ignored;
                  },
                  child: TextField(
                    controller: _ctrls[i],
                    focusNode: _fokus[i],
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    textInputAction: i < _jumlahDigit - 1
                        ? TextInputAction.next
                        : TextInputAction.done,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: AppText.input.copyWith(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                    decoration: const InputDecoration(
                      contentPadding: EdgeInsets.symmetric(vertical: 14),
                    ),
                    onChanged: (v) => _onDigitChanged(i, v),
                    onSubmitted: i == _jumlahDigit - 1 && !_memverifikasi
                        ? (_) => _verifikasi()
                        : null,
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bisaKirimUlang = !_mengirimUlang && _sisaDetik == 0;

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
              Text('Verifikasi kode', style: AppText.display),
              const SizedBox(height: 10),
              Text(
                'Masukkan 6 digit kode OTP yang dikirim ke ${widget.email}.',
                style: AppText.subtitle,
              ),
              const SizedBox(height: 28),
              _otpBoxes(),
              if (_error != null) ...[
                const SizedBox(height: 16),
                Text(
                  _error!,
                  style: AppText.body.copyWith(color: AppColors.danger),
                ),
              ],
              if (_info != null) ...[
                const SizedBox(height: 16),
                Text(
                  _info!,
                  style: AppText.body.copyWith(color: AppColors.primary),
                ),
              ],
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: AppSizes.buttonHeight,
                child: FilledButton(
                  onPressed: _memverifikasi ? null : _verifikasi,
                  child: _memverifikasi
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: AppColors.white,
                          ),
                        )
                      : const Text('Verifikasi'),
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: TextButton(
                  onPressed: bisaKirimUlang ? _kirimUlang : null,
                  child: Text(
                    _sisaDetik > 0
                        ? 'Kirim ulang dalam ${_formatSisa(_sisaDetik)}'
                        : _mengirimUlang
                        ? 'Mengirim ulang...'
                        : 'Kirim ulang kode',
                    style: AppText.link.copyWith(
                      color: bisaKirimUlang
                          ? AppColors.primary
                          : AppColors.textHint,
                    ),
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
