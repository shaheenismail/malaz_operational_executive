import 'package:enefty_icons/enefty_icons.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:property_operation_executive_app/widgets/auth_widget.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../providers/auth_provider.dart';
import '../widgets/country_code_field.dart';
import 'otp_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phone = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  String _code = '+974';

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final ok = await context.read<AuthProvider>().sendOtp(_code, _phone.text);
    if (ok && mounted) {
      Navigator.of(context)
          .push(CupertinoPageRoute(builder: (_) => const OtpScreen()));
    }
  }

  /// Searchable list loaded from /countries/list.
  Future<void> _pickCode() async {
    final code = await pickCountryCode(context, _code);
    if (code != null && mounted) {
      setState(() => _code = code);
      context.read<AuthProvider>().clearError();
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final border = OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border));

    return AuthShell(
      title: 'Welcome\nback.',
      subtitle: 'Sign in to continue to MALAZ 360',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              autofillHints: const [AutofillHints.telephoneNumberNational],
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(12),
              ],
              onChanged: (_) => auth.clearError(),
              onFieldSubmitted: (_) => _submit(),
              validator: (v) =>
                  (v ?? '').length < 7 ? 'Enter a valid mobile number' : null,
              decoration: InputDecoration(
                hintText: 'Enter mobile number',
                filled: true,
                fillColor: Colors.white,
                border: border,
                enabledBorder: border,
                prefixIcon: TextButton.icon(
                  onPressed: _pickCode,
                  icon: const Icon(EneftyIcons.mobile_outline, size: 20),
                  label: Text(_code),
                  style: TextButton.styleFrom(foregroundColor: AppColors.ink),
                ),
              ),
            ),
            ErrorBanner(auth.error),
            GoldButton(
                label: 'Send OTP', loading: auth.loading, onPressed: _submit),
            const SizedBox(height: 12),
            const Text("We'll send a 6-digit code to your WhatsApp.",
                style: TextStyle(color: AppColors.muted)),
          ],
        ),
      ),
    );
  }
}