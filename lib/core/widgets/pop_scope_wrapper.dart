import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

/// Wrapper que maneja el botón físico de atrás (Android)
/// para navegar a la ruta anterior en lugar de cerrar la app.
class PopScopeWrapper extends StatelessWidget {
  final Widget child;
  final bool canPop;

  const PopScopeWrapper({super.key, required this.child, this.canPop = true});

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && context.canPop()) {
          context.pop();
        }
      },
      child: child,
    );
  }
}
