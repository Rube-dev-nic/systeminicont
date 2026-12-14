import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:system_inicont/core/theme/app_colors.dart';
import 'package:system_inicont/core/widgets/pop_scope_wrapper.dart';
import 'package:system_inicont/features/productos/data/models/proveedor.dart';
import 'package:system_inicont/features/productos/presentacion/providers/proveedores_provider.dart';

class ProveedoresPage extends ConsumerStatefulWidget {
  const ProveedoresPage({super.key});

  @override
  ConsumerState<ProveedoresPage> createState() => _ProveedoresPageState();
}

class _ProveedoresPageState extends ConsumerState<ProveedoresPage> {
  @override
  void initState() {
    super.initState();
    ref.read(proveedoresProvider.notifier).cargar();
  }

  Future<void> _abrirFormulario({Proveedor? proveedor}) async {
    await context.push('/productos/proveedores/nuevo', extra: proveedor);
    if (mounted) ref.read(proveedoresProvider.notifier).cargar();
  }

  @override
  Widget build(BuildContext context) {
    final proveedores = ref.watch(proveedoresProvider);

    return PopScopeWrapper(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Proveedores'),
          leading: const BackButton(),
          actions: [
            IconButton(
              icon: const Icon(Icons.add_circle_outline),
              onPressed: _abrirFormulario,
              tooltip: 'Agregar proveedor',
            ),
          ],
        ),
        body: proveedores.isEmpty
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.local_shipping_outlined,
                      size: 64,
                      color: AppColors.textoSecundario,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'No hay proveedores registrados',
                      style: TextStyle(color: AppColors.textoSecundario),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: _abrirFormulario,
                      icon: const Icon(Icons.person_add),
                      label: const Text('Agregar primer proveedor'),
                    ),
                  ],
                ),
              )
            : ListView.builder(
                itemCount: proveedores.length,
                itemBuilder: (context, index) {
                  final p = proveedores[index];
                  return ListTile(
                    leading: CircleAvatar(
                      child: Text(
                        p.nombre.isNotEmpty ? p.nombre[0].toUpperCase() : '?',
                      ),
                    ),
                    title: Text(p.nombre),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (p.telefono != null && p.telefono!.isNotEmpty)
                          Text(
                            p.telefono!,
                            style: const TextStyle(fontSize: 12),
                          ),
                        if (p.correo != null && p.correo!.isNotEmpty)
                          Text(p.correo!, style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.edit),
                      onPressed: () => _abrirFormulario(proveedor: p),
                      tooltip: 'Editar',
                    ),
                  );
                },
              ),
      ),
    );
  }
}
