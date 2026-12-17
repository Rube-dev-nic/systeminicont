import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:system_inicont/core/widgets/pop_scope_wrapper.dart';
import 'package:system_inicont/features/auth/data/auth_repository.dart';

/// Pantalla de Punto de Venta con menú de navegación.
class PosPage extends ConsumerWidget {
  const PosPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopScopeWrapper(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Punto de venta'),
          actions: [
            PopupMenuButton<String>(
              icon: const Icon(Icons.menu),
              tooltip: 'Menú',
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'productos',
                  child: Row(
                    children: [
                      Icon(Icons.inventory_2_outlined),
                      SizedBox(width: 8),
                      Text('Productos'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'categorias',
                  child: Row(
                    children: [
                      Icon(Icons.category_outlined),
                      SizedBox(width: 8),
                      Text('Categorías'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'proveedores',
                  child: Row(
                    children: [
                      Icon(Icons.local_shipping_outlined),
                      SizedBox(width: 8),
                      Text('Proveedores'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'inventario',
                  child: Row(
                    children: [
                      Icon(Icons.inventory_outlined),
                      SizedBox(width: 8),
                      Text('Existencias actuales'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'compras',
                  child: Row(
                    children: [
                      Icon(Icons.shopping_cart_outlined),
                      SizedBox(width: 8),
                      Text('Compras'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'kardex',
                  child: Row(
                    children: [
                      Icon(Icons.receipt_long_outlined),
                      SizedBox(width: 8),
                      Text('Kardex de inventario'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'usuarios',
                  child: Row(
                    children: [
                      Icon(Icons.people),
                      SizedBox(width: 8),
                      Text('Usuarios del negocio'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'roles',
                  child: Row(
                    children: [
                      Icon(Icons.work_outline),
                      SizedBox(width: 8),
                      Text('Roles y permisos'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'salir',
                  child: Row(
                    children: [
                      Icon(Icons.logout),
                      SizedBox(width: 8),
                      Text('Cerrar sesión'),
                    ],
                  ),
                ),
              ],
              onSelected: (value) async {
                if (value == 'salir') {
                  await ref.read(authRepositoryProvider).cerrarSesion();
                  if (context.mounted) context.go('/login');
                } else if (value == 'usuarios') {
                  if (context.mounted) context.push('/usuarios');
                } else if (value == 'roles') {
                  if (context.mounted) context.push('/usuarios/roles');
                } else if (value == 'productos') {
                  if (context.mounted) context.push('/productos');
                } else if (value == 'categorias') {
                  if (context.mounted) context.push('/productos/categorias');
                } else if (value == 'proveedores') {
                  if (context.mounted) context.push('/productos/proveedores');
                } else if (value == 'inventario') {
                  if (context.mounted) context.push('/inventario');
                } else if (value == 'compras') {
                  if (context.mounted) context.push('/inventario/compras');
                } else if (value == 'kardex') {
                  if (context.mounted) context.push('/inventario/kardex');
                }
              },
            ),
          ],
        ),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.point_of_sale, size: 80, color: Colors.grey),
              SizedBox(height: 16),
              Text('Punto de venta'),
              SizedBox(height: 8),
              Text(
                'Aquí se construirá el punto de venta',
                style: TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
