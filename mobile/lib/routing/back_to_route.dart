import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Menahan tombol back perangkat di dalam aplikasi.
///
/// Back pada layar ini membuka [fallback]; tanpa [fallback] back tidak
/// melakukan apa pun. Aplikasi hanya ditutup lewat tombol home perangkat.
class BackToRoute extends StatelessWidget {
  const BackToRoute({required this.child, this.fallback, super.key});

  final String? fallback;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop || fallback == null) return;
        context.go(fallback!);
      },
      child: child,
    );
  }
}
