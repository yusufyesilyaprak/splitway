import 'package:flutter/material.dart';

/// Yeni eklenen kartı büyüyerek ve belirerek gösterir. [enabled] false ise
/// veya telefonda animasyonlar kapalıysa kart doğrudan görünür.
class PopIn extends StatelessWidget {
  const PopIn({
    super.key,
    required this.enabled,
    required this.onEnd,
    required this.child,
  });

  final bool enabled;
  final VoidCallback onEnd;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!enabled || MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutBack,
      onEnd: onEnd,
      builder: (_, value, child) => Opacity(
        // easeOutBack 1'i biraz aşar, saydamlık aşamaz.
        opacity: value.clamp(0, 1),
        child: Transform.scale(scale: 0.8 + value * 0.2, child: child),
      ),
      child: child,
    );
  }
}
