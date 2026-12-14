import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:system_inicont/core/errors/manejo_errores.dart';
import 'package:system_inicont/features/sistema/presentacion/pages/onboarding_page.dart';
import 'package:system_inicont/features/sistema/providers/sistema_provider.dart';

/// Deja pasar a [child] solo si el negocio ya está configurado.
/// Si no, muestra la pantalla de primer uso.
class PuertaNegocio extends ConsumerWidget {
  final Widget child;
  const PuertaNegocio({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncConfigurado = ref.watch(negocioConfiguradoProvider);

    return asyncConfigurado.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(mensajeDeError(e), textAlign: TextAlign.center),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => ref.invalidate(negocioConfiguradoProvider),
                  child: const Text('Reintentar'),
                ),
              ],
            ),
          ),
        ),
      ),
      data: (configurado) => configurado ? child : const OnboardingPage(),
    );
  }
}