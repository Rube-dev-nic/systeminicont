import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:system_inicont/features/auth/data/auth_repository.dart';

/// Pantalla provisional: confirma que el login funciona.
/// Aquí construiremos el punto de venta más adelante.
class PosPage extends ConsumerWidget {
  const PosPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Punto de venta'),
        actions: [
          TextButton(
            onPressed: () => ref.read(authRepositoryProvider).cerrarSesion(),
            child: const Text('Salir'),
          ),
        ],
      ),
      body: const Center(child: Text('Sesión iniciada. Aquí irá el punto de venta.')),
    );
  }
}
