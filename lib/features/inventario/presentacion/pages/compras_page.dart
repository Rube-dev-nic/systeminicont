import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:system_inicont/core/errors/manejo_errores.dart';
import 'package:system_inicont/core/theme/app_colors.dart';
import 'package:system_inicont/core/widgets/pop_scope_wrapper.dart';
import 'package:system_inicont/features/inventario/data/compra_comprobante_service.dart';
import 'package:system_inicont/features/inventario/data/compras_repository.dart';
import 'package:system_inicont/features/inventario/data/models/compra.dart';
import 'package:system_inicont/features/inventario/data/models/compra_detalle.dart';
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

  Future<void> _verDetalleCompra(Compra compra) async {
    final detallesFuture = ref
        .read(comprasRepositoryProvider)
        .listarDetallesCompra(compra.id)
        .timeout(
          const Duration(seconds: 20),
          onTimeout: () => throw TimeoutException(
            'La consulta de detalles tardó demasiado. Comprueba la conexión e inténtalo de nuevo.',
          ),
        );
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => FutureBuilder<List<CompraDetalle>>(
        future: detallesFuture,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return AlertDialog(
              title: const Text('No se pudo cargar el detalle'),
              content: SelectableText(mensajeDeError(snapshot.error!)),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cerrar'),
                ),
              ],
            );
          }
          if (!snapshot.hasData) {
            return AlertDialog(
              title: Text('Compra ${compra.folio}'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Proveedor: ${compra.proveedorNombre}'),
                  Text('Bodega: ${compra.bodegaNombre}'),
                  Text(
                    'Fecha: ${DateFormat('dd/MM/yyyy HH:mm').format(compra.fecha.toLocal())}',
                  ),
                  Text('Registró: ${compra.usuarioNombre}'),
                  Text('Pago: ${compra.metodoPagoNombre}'),
                  const SizedBox(height: 16),
                  const Center(child: CircularProgressIndicator()),
                  const SizedBox(height: 12),
                  Text(
                    'Total: C\$ ${compra.total.toStringAsFixed(2)}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ],
              ),
            );
          }

          final detalles = snapshot.data!;
          final size = MediaQuery.sizeOf(context);
          return Dialog(
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 24,
            ),
            child: SizedBox(
              width: size.width >= 600 ? 560 : size.width - 40,
              height: size.height * 0.82,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Compra ${compra.folio}',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Cerrar',
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Proveedor: ${compra.proveedorNombre}'),
                          Text('Bodega: ${compra.bodegaNombre}'),
                          Text(
                            'Fecha: ${DateFormat('dd/MM/yyyy HH:mm').format(compra.fecha.toLocal())}',
                          ),
                          Text('Registró: ${compra.usuarioNombre}'),
                          Text('Pago: ${compra.metodoPagoNombre}'),
                        ],
                      ),
                    ),
                    const Divider(height: 24),
                    Expanded(
                      child: detalles.isEmpty
                          ? const Center(
                              child: Text(
                                'Esta compra no tiene productos en el detalle.',
                                textAlign: TextAlign.center,
                              ),
                            )
                          : ListView.separated(
                              itemCount: detalles.length,
                              separatorBuilder: (context, index) =>
                                  const Divider(height: 1),
                              itemBuilder: (context, index) {
                                final detalle = detalles[index];
                                return ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(detalle.productoNombre),
                                  subtitle: Text(
                                    'SKU: ${detalle.sku} • '
                                    '${_cantidad(detalle.cantidad)} × '
                                    'C\$ ${detalle.costoUnitario.toStringAsFixed(2)}',
                                  ),
                                  trailing: Text(
                                    'C\$ ${detalle.subtotal.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                    const Divider(height: 24),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        'Total: C\$ ${compra.total.toStringAsFixed(2)}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: detalles.isEmpty
                            ? null
                            : () => _compartirComprobante(compra, detalles),
                        icon: const Icon(Icons.picture_as_pdf_outlined),
                        label: const Text('Compartir comprobante'),
                      ),
                    ),
                    SizedBox(
                      width: double.infinity,
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cerrar'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _compartirComprobante(
    Compra compra,
    List<CompraDetalle> detalles,
  ) async {
    try {
      await CompraComprobanteService().compartir(
        compra: compra,
        detalles: detalles,
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(mensajeDeError(error))));
      }
    }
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
                    onTap: () => _verDetalleCompra(compra),
                    leading: const CircleAvatar(
                      child: Icon(Icons.shopping_bag_outlined),
                    ),
                    title: Text(compra.proveedorNombre),
                    subtitle: Text(
                      '${compra.folio} • ${compra.bodegaNombre} • '
                      '${DateFormat('dd/MM/yyyy HH:mm').format(compra.fecha.toLocal())}\n'
                      'Pago: ${compra.metodoPagoNombre} • '
                      'Registró: ${compra.usuarioNombre}',
                    ),
                    isThreeLine: true,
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
                            } else if (accion == 'detalle') {
                              _verDetalleCompra(compra);
                            } else if (accion == 'eliminar') {
                              _anularCompra(compra);
                            }
                          },
                          itemBuilder: (context) => const [
                            PopupMenuItem(
                              value: 'detalle',
                              child: Text('Ver detalle y comprobante'),
                            ),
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

  String _cantidad(double value) {
    if (value == value.truncateToDouble()) return value.toStringAsFixed(0);
    return value
        .toStringAsFixed(3)
        .replaceAll(RegExp(r'0+$'), '')
        .replaceAll(RegExp(r'\.$'), '');
  }
}
