import 'package:enefty_icons/enefty_icons.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../core/app_theme.dart';

class AuthShell extends StatelessWidget {
  const AuthShell(
      {super.key,
      required this.title,
      required this.subtitle,
      required this.child});

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final wide = Responsive.isWide(context);
    final form = SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(Responsive.pagePadding(context)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!wide) ...[
                  const Align(
                      alignment: Alignment.centerLeft, child: BrandMark()),
                  const SizedBox(height: 32),
                ],
                const Text('Property Operation Executive',
                    style: TextStyle(color: AppColors.muted)),
                const SizedBox(height: 12),
                Text(title,
                    style: const TextStyle(
                        fontSize: 48,
                        height: 1,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1)),
                const SizedBox(height: 14),
                Text(subtitle,
                    style:
                        const TextStyle(fontSize: 16, color: AppColors.muted)),
                const SizedBox(height: 28),
                child,
              ],
            ),
          ),
        ),
      ),
    );

    return Scaffold(
      body: !wide
          ? form
          : Row(children: [
              Expanded(flex: 3, child: form),
              Expanded(
                flex: 2,
                child: Container(
                  decoration:
                      const BoxDecoration(gradient: AppColors.goldGradient),
                  padding: const EdgeInsets.all(40),
                  alignment: Alignment.topLeft,
                  child: const SafeArea(child: BrandMark()),
                ),
              ),
            ]),
    );
  }
}

class BrandMark extends StatelessWidget {
  const BrandMark({super.key});

  @override
  Widget build(BuildContext context) => const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(EneftyIcons.buildings_2_outline, size: 34),
          SizedBox(width: 10),
          Text('MALAZ 360',
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2)),
        ],
      );
}

class GoldButton extends StatelessWidget {
  const GoldButton(
      {super.key,
      required this.label,
      required this.loading,
      required this.onPressed});

  final String label;
  final bool loading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
            gradient: AppColors.goldGradient,
            borderRadius: BorderRadius.circular(12)),
        child: CupertinoButton(
          padding: const EdgeInsets.symmetric(vertical: 16),
          onPressed: loading ? null : onPressed,
          child: loading
              ? const CupertinoActivityIndicator(color: AppColors.ink)
              : Text(label,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700)),
        ),
      );
}

class ErrorBanner extends StatelessWidget {
  const ErrorBanner(this.message, {super.key});
  final String? message;

  @override
  Widget build(BuildContext context) {
    if (message == null) return const SizedBox(height: 16);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(children: [
        const Icon(EneftyIcons.warning_2_outline,
            color: AppColors.danger, size: 20),
        const SizedBox(width: 8),
        Expanded(
            child: Text(message!,
                style: const TextStyle(color: AppColors.danger))),
      ]),
    );
  }
}