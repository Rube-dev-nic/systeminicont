import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:system_inicont/core/errors/manejo_errores.dart';
import 'package:system_inicont/core/theme/app_colors.dart';
import 'package:system_inicont/core/widgets/pop_scope_wrapper.dart';
import 'package:system_inicont/features/inventario/data/models/compra.dart';
import 'package:system_inicont/features/inventario/presentacion/providers/compras_provider.dart';

class ComprasPage extends ConsumerStatefulWidget {
  const ComprasPage({super.key});

  @override
  ConsumerState<ComprasPage> createState() => _ComprasPageState();
}

class _ComprasPageState extends ConsumerState<ComprasPage> {
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      await ref.read(comprasProvider.notifier).cargar();
    } catch (error) {
      if (mounted) setState(() => _error = mensajeDeError(error));
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _nuevaCompra() async {
    await context.push('/inventario/compras/nueva');
    if (mounted) await _cargar();
  }

  Future<void> _editarCompra(Compra compra) async {
    await context.push(
      '/inventario/compras/${Uri.encodeComponent(compra.id)}/editar',
    );
    if (mounted) await _cargar();
  }

  Future<void> _anularCompra(Compra compra) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar compra'),
        content: Text(
          'Se quitará "${compra.proveedorNombre}" de esta lista y se '
          'descontarán del stock las unidades compradas. El kardex conservará '
          'la compra y su movimiento de reversa. No se podrá eliminar si el '
          'stock actual en esa bodega es menor a la cantidad que se compró.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Eliminar compra'),
          ),
        ],
      ),
    );
    if (confirmar != true) return;

    try {
      await ref.read(comprasProvider.notifier).anular(compra.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Compra eliminada y stock revertido')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(mensajeDeError(error))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final compras = ref.watch(comprasProvider);

    return PopScopeWrapper(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Compras'),
          leading: const BackButton(),
          actions: [
            IconButton(
              onPressed: _cargar,
              tooltip: 'Actualizar compras',
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _nuevaCompra,
          icon: const Icon(Icons.add),
          label: const Text('Registrar compra'),
        ),
        body: _cargando
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _cargar,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Reintentar'),
                      ),
                    ],
                  ),
                ),
              )
            : compras.isEmpty
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.shopping_cart_outlined,
                      size: 64,
                      color: AppColors.textoSecundario,
                    ),
                    const SizedBox(height: 12),
                    const Text('Todavía no hay compras registradas'),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _nuevaCompra,
                      icon: const Icon(Icons.add),
                      label: const Text('Registrar primera compra'),
                    ),
                  ],
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.only(bottom: 88, top: 8),
                itemCount: compras.length,
                separatorBuilder: (context, index) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final compra = compras[index];
                  return ListTile(
                    leading: const CircleAvatar(
                      child: Icon(Icons.shopping_bag_outlined),
                    ),
                    title: Text(compra.proveedorNombre),
                    subtitle: Text(
                      '${compra.bodegaNombre} • '
                      '${DateFormat('dd/MM/yyyy HH:mm').format(compra.fecha.toLocal())}',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'C\$ ${compra.total.toStringAsFixed(2)}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        PopupMenuButton<String>(
                          tooltip: 'Opciones de compra',
                          onSelected: (accion) {
                            if (accion == 'editar') {
                              _editarCompra(compra);
                            } else if (accion == 'eliminar') {
                              _anularCompra(compra);
                            }
                          },
                          itemBuilder: (context) => const [
                            PopupMenuItem(
                              value: 'editar',
                              child: Text('Editar compra'),
                            ),
                            PopupMenuItem(
                              value: 'eliminar',
                              child: Text('Eliminar compra'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }
}
