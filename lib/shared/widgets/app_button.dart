import 'package:flutter/material.dart';

enum AppButtonVariant { primary, secondary }

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.loading = false,
  });

  final String text;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final iconWidget = loading
        ? const SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : icon == null
        ? null
        : Icon(icon);

    if (variant == AppButtonVariant.secondary) {
      return OutlinedButton.icon(
        onPressed: loading ? null : onPressed,
        icon: iconWidget,
        label: Text(text),
      );
    }

    return FilledButton.icon(
      onPressed: loading ? null : onPressed,
      icon: iconWidget,
      label: Text(text),
    );
  }
}
