import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_colors.dart';
import '../../services/auth_service.dart';

Future<String?> showLupaPasswordSheet(
  BuildContext context, {
  String initialEmail = '',
}) async {
  try {
    return await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _LupaPasswordSheet(initialEmail: initialEmail),
    );
  } finally {
    if (AuthService.isRecoveringPassword.value) {
      try {
        await AuthService().signOut();
      } catch (_) {}
      AuthService.isRecoveringPassword.value = false;
    }
  }
}

class _LupaPasswordSheet extends StatefulWidget {
  const _LupaPasswordSheet({required this.initialEmail});
  final String initialEmail;

  @override
  State<_LupaPasswordSheet> createState() => _LupaPasswordSheetState();
}

class _LupaPasswordSheetState extends State<_LupaPasswordSheet> {
  final _authService = AuthService();
  late final TextEditingController _emailCtrl;
  final _otpCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  int _step = 0;
  bool _busy = false;
  bool _otpVerified = false;
  bool _hideNew = true;
  bool _hideConfirm = true;
  String? _error;
  String? _info;

  @override
  void initState() {
    super.initState();
    _emailCtrl = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _otpCtrl.dispose();
    _newPassCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendCode({bool isResend = false}) async {
    if (_busy) return;
    final email = _emailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _error = 'Masukkan alamat email yang valid.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    try {
      await _authService.sendPasswordReset(email);
      if (!mounted) return;
      setState(() {
        _step = 1;
        _otpVerified = false;
        _busy = false;
        _info = isResend
            ? 'Kode verifikasi baru telah dikirim ke $email.'
            : 'Kode verifikasi telah dikirim ke $email. Cek kotak masuk atau folder Spam.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = AuthService.friendlyError(e);
      });
    }
  }

  Future<void> _resetPassword() async {
    if (_busy) return;
    final email = _emailCtrl.text.trim();
    final otp = _otpCtrl.text.trim();
    final newPass = _newPassCtrl.text;
    final confirmPass = _confirmCtrl.text;

    if (!_otpVerified && otp.length < 6) {
      setState(() => _error = 'Masukkan kode verifikasi 6–8 digit dari email.');
      return;
    }
    if (newPass.length < 6) {
      setState(() => _error = 'Password baru minimal 6 karakter.');
      return;
    }
    if (newPass != confirmPass) {
      setState(() => _error = 'Konfirmasi password baru tidak cocok.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });

    try {
      if (!_otpVerified) {
        AuthService.isRecoveringPassword.value = true;
        try {
          await _authService.verifyRecoveryOtp(email: email, token: otp);
          _otpVerified = true;
        } catch (e) {
          AuthService.isRecoveringPassword.value = false;
          rethrow;
        }
      }

      await _authService.updatePassword(newPass);
      try {
        await _authService.signOut();
      } catch (_) {}
      AuthService.isRecoveringPassword.value = false;

      if (!mounted) return;
      Navigator.of(context).pop(email);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = AuthService.friendlyError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final maxH = MediaQuery.of(context).size.height * 0.92;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH),
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 12, 20, bottom + 18),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  _step == 0 ? 'Lupa Password' : 'Verifikasi & Buat Password',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _step == 0
                      ? 'Masukkan email akun SANAD untuk menerima kode reset password.'
                      : 'Masukkan kode dari email lalu buat password barumu.',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                if (_info != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.softTealBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _info!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.softTealIcon,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                if (_step == 0) ...[
                  TextField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _sendCode(),
                    decoration: const InputDecoration(
                      labelText: 'Email Akun',
                      hintText: 'nama@domain.com',
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                  ),
                ] else ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _emailCtrl.text.trim(),
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (!_otpVerified)
                          TextButton(
                            onPressed: _busy
                                ? null
                                : () => setState(() {
                                      _step = 0;
                                      _error = null;
                                      _info = null;
                                    }),
                            child: const Text('Ganti'),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _otpCtrl,
                    enabled: !_otpVerified,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(8),
                    ],
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: _otpVerified
                          ? 'Kode Verifikasi (Sudah Valid)'
                          : 'Kode Verifikasi (dari Email)',
                      hintText: 'Contoh: 123456',
                      prefixIcon: Icon(
                        _otpVerified
                            ? Icons.verified_outlined
                            : Icons.pin_outlined,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _newPassCtrl,
                    obscureText: _hideNew,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: 'Password Baru (min. 6 karakter)',
                      prefixIcon: const Icon(Icons.lock_reset_rounded),
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => _hideNew = !_hideNew),
                        icon: Icon(
                          _hideNew
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _confirmCtrl,
                    obscureText: _hideConfirm,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _resetPassword(),
                    decoration: InputDecoration(
                      labelText: 'Konfirmasi Password Baru',
                      prefixIcon:
                          const Icon(Icons.check_circle_outline_rounded),
                      suffixIcon: IconButton(
                        onPressed: () =>
                            setState(() => _hideConfirm = !_hideConfirm),
                        icon: Icon(
                          _hideConfirm
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                  ),
                  if (!_otpVerified)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed:
                            _busy ? null : () => _sendCode(isResend: true),
                        child: const Text('Kirim Ulang Kode'),
                      ),
                    ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.softRoseBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _error!,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.softRoseIcon,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  onPressed:
                      _busy ? null : (_step == 0 ? _sendCode : _resetPassword),
                  icon: _busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(
                          _step == 0
                              ? Icons.mark_email_read_outlined
                              : Icons.lock_open_rounded,
                          size: 18,
                        ),
                  label: Text(
                    _busy
                        ? 'Memproses...'
                        : (_step == 0
                            ? 'Kirim Kode Reset'
                            : 'Simpan Password Baru'),
                  ),
                ),
                if (_step == 0) ...[
                  const SizedBox(height: 8),
                  const Text(
                    'Jika tidak menerima email, hubungi Admin Akademik untuk bantuan reset manual.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
