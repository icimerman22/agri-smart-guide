import 'package:flutter/material.dart';
import '../../app/theme/app_theme.dart';

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = AppSpace.page,
    this.margin,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final content = Padding(padding: padding, child: child);
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: margin,
      child: onTap == null ? content : InkWell(onTap: onTap, child: content),
    );
  }
}
