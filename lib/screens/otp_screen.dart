import 'dart:async';
import 'package:enefty_icons/enefty_icons.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:property_operation_executive_app/widgets/auth_widget.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../providers/auth_provider.dart';

class OtpScreen extends StatefulWidget {
  const OtpScreen({super.key});

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final _otp = TextEditingController();
  Timer? _timer;
  int _seconds = 30;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _seconds = 30);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() => _seconds--);
      if (_seconds <= 0) t.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otp.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (_otp.text.length != 6) return;
    final navigator = Navigator.of(context);
    final ok = await context.read<AuthProvider>().verifyOtp(_otp.text);
    if (ok) {
      navigator.popUntil((r) => r.isFirst);
    } else if (mounted) {
      _otp.clear();
      setState(() {});
    }
  }

  Future<void> _resend() async {
    final ok = await context.read<AuthProvider>().resendOtp();
    if (ok && mounted) _startTimer();
  }

  // One invisible field drives six boxes, so paste and autofill work.
  Widget _boxes() => SizedBox(
        height: 60,
        child: Stack(children: [
          Row(children: [
            for (var i = 0; i < 6; i++)
              Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: i == _otp.text.length
                            ? AppColors.goldDark
                            : AppColors.border,
                        width: i == _otp.text.length ? 2 : 1),
                  ),
                  child: Text(i < _otp.text.length ? _otp.text[i] : '',
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.w800)),
                ),
              ),
          ]),
          Positioned.fill(
            child: Opacity(
              opacity: 0,
              child: TextField(
                controller: _otp,
                autofocus: true,
                expands: true,
                maxLines: null,
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                onChanged: (v) {
                  context.read<AuthProvider>().clearError();
                  setState(() {});
                  if (v.length == 6) _verify();
                },
              ),
            ),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return AuthShell(
      title: 'Verify\nOTP.',
      subtitle: 'Check WhatsApp for the code sent to ${auth.maskedTarget}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _boxes(),
          ErrorBanner(auth.error),
          GoldButton(
              label: 'Confirm', loading: auth.loading, onPressed: _verify),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            children: [
              TextButton.icon(
                onPressed: () {
                  auth.clearError();
                  Navigator.pop(context);
                },
                icon: const Icon(EneftyIcons.arrow_left_outline, size: 18),
                label: const Text('Back to login'),
              ),
              TextButton(
                onPressed: _seconds > 0 || auth.loading ? null : _resend,
                child: Text(_seconds > 0
                    ? 'Resend code in ${_seconds}s'
                    : 'Resend code'),
              ),
            ],
          ),
          if (kDebugMode && auth.debugOtp != null)
            Text('Debug OTP: ${auth.debugOtp}', textAlign: TextAlign.center),
        ],
      ),
    );
  }
}