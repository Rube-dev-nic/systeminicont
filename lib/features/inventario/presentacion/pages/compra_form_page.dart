import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:system_inicont/core/errors/manejo_errores.dart';
import 'package:system_inicont/core/theme/app_colors.dart';
import 'package:system_inicont/core/widgets/pop_scope_wrapper.dart';
import 'package:system_inicont/features/inventario/data/compras_repository.dart';
import 'package:system_inicont/features/inventario/data/models/compra_detalle.dart';
import 'package:system_inicont/features/inventario/presentacion/providers/compras_provider.dart';
import 'package:system_inicont/features/productos/data/models/bodega.dart';
import 'package:system_inicont/features/productos/data/models/proveedor.dart';
import 'package:system_inicont/features/productos/data/productos_repository.dart';
import 'package:system_inicont/features/productos/presentacion/providers/proveedores_provider.dart';

class CompraFormPage extends ConsumerStatefulWidget {
  final String? compraId;

  const CompraFormPage({super.key, this.compraId});

  @override
  ConsumerState<CompraFormPage> createState() => _CompraFormPageState();
}

class _CompraFormPageState extends ConsumerState<CompraFormPage> {
  final _formKey = GlobalKey<FormState>();
  List<Proveedor> _proveedores = [];
  List<Bodega> _bodegas = [];
  List<VarianteCompra> _variantes = [];
  final List<CompraDetalle> _detalles = [];
  String? _proveedorId;
  String? _bodegaId;
  String? _metodoPago;
  bool _preparando = true;
  bool _guardando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _preparar();
  }

  Future<void> _preparar() async {
    try {
      await ref.read(proveedoresProvider.notifier).cargar();
      final bodegas = await ref
          .read(productosRepositoryProvider)
          .listarBodegas();
      final variantes = await ref
          .read(comprasRepositoryProvider)
          .listarVariantes();
      var proveedorId = _proveedorId;
      var bodegaId = bodegas.isEmpty ? null : bodegas.first.id;
      var metodoPago = _metodoPago;
      var detalles = <CompraDetalle>[];
      if (widget.compraId != null) {
        final repository = ref.read(comprasRepositoryProvider);
        final compra = await repository.obtenerCompra(widget.compraId!);
        if (compra == null) throw StateError('No se encontró la compra');
        proveedorId = compra.proveedorId;
        bodegaId = compra.bodegaId;
        metodoPago = compra.metodoPago;
        detalles = await repository.listarDetallesCompra(widget.compraId!);
      }
      if (!mounted) return;
      setState(() {
        _proveedores = ref.read(proveedoresProvider);
        _bodegas = bodegas;
        _variantes = variantes;
        _proveedorId = proveedorId;
        _bodegaId = bodegaId;
        _metodoPago = metodoPago;
        _detalles
          ..clear()
          ..addAll(detalles);
        _preparando = false;
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = mensajeDeError(error);
          _preparando = false;
        });
      }
    }
  }

  Future<void> _agregarDetalle() async {
    final detalle = await showDialog<CompraDetalle>(
      context: context,
      builder: (context) => _DialogoDetalleCompra(variantes: _variantes),
    );
    if (detalle != null && mounted) {
      setState(() => _detalles.add(detalle));
    }
  }

  double get _total =>
      _detalles.fold(0, (total, detalle) => total + detalle.subtotal);

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    if (_bodegaId == null) {
      _mostrarError('Configura una bodega antes de registrar la compra');
      return;
    }
    if (_detalles.isEmpty) {
      _mostrarError('Agrega al menos un producto a la compra');
      return;
    }

    setState(() => _guardando = true);
    try {
      final notifier = ref.read(comprasProvider.notifier);
      if (widget.compraId == null) {
        await notifier.registrar(
          proveedorId: _proveedorId,
          bodegaId: _bodegaId!,
          detalles: _detalles,
          metodoPago: _metodoPago!,
        );
      } else {
        await notifier.actualizar(
          compraId: widget.compraId!,
          proveedorId: _proveedorId,
          bodegaId: _bodegaId!,
          detalles: _detalles,
          metodoPago: _metodoPago!,
        );
      }
      if (mounted) context.pop(true);
    } catch (error) {
      if (mounted) _mostrarError(mensajeDeError(error));
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  void _mostrarError(String mensaje) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensaje)));
  }

  @override
  Widget build(BuildContext context) {
    return PopScopeWrapper(
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.compraId == null ? 'Registrar compra' : 'Editar compra',
          ),
          leading: const BackButton(),
        ),
        body: _preparando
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
                        onPressed: () {
                          setState(() {
                            _preparando = true;
                            _error = null;
                          });
                          _preparar();
                        },
                        icon: const Icon(Icons.refresh),
                        label: const Text('Reintentar'),
                      ),
                    ],
                  ),
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DropdownButtonFormField<String?>(
                        initialValue: _proveedorId,
                        decoration: const InputDecoration(
                          labelText: 'Proveedor (opcional)',
                        ),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('Sin proveedor'),
                          ),
                          ..._proveedores.map(
                            (proveedor) => DropdownMenuItem<String?>(
                              value: proveedor.id,
                              child: Text(proveedor.nombre),
                            ),
                          ),
                        ],
                        onChanged: _guardando
                            ? null
                            : (value) => setState(() => _proveedorId = value),
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        initialValue: _metodoPago,
                        decoration: const InputDecoration(
                          labelText: 'Método de pago',
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'efectivo',
                            child: Text('Efectivo'),
                          ),
                          DropdownMenuItem(
                            value: 'transferencia',
                            child: Text('Transferencia'),
                          ),
                        ],
                        validator: (value) => value == null
                            ? 'Selecciona el método de pago'
                            : null,
                        onChanged: _guardando
                            ? null
                            : (value) => setState(() => _metodoPago = value),
                      ),
                      const SizedBox(height: 16),
                      if (_bodegas.isEmpty)
                        const Text(
                          'No hay bodegas configuradas. Configura una bodega '
                          'antes de registrar compras.',
                          style: TextStyle(color: AppColors.alerta),
                        )
                      else
                        DropdownButtonFormField<String>(
                          initialValue: _bodegaId,
                          decoration: const InputDecoration(
                            labelText: 'Bodega de entrada',
                          ),
                          items: _bodegas
                              .map(
                                (bodega) => DropdownMenuItem<String>(
                                  value: bodega.id,
                                  child: Text(bodega.nombre),
                                ),
                              )
                              .toList(),
                          validator: (value) =>
                              value == null ? 'Selecciona una bodega' : null,
                          onChanged: _guardando
                              ? null
                              : (value) => setState(() => _bodegaId = value),
                        ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Productos de la compra',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: _guardando || _variantes.isEmpty
                                ? null
                                : _agregarDetalle,
                            icon: const Icon(Icons.add),
                            label: const Text('Agregar'),
                          ),
                        ],
                      ),
                      if (_variantes.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Text(
                            'No hay variantes activas. Primero registra '
                            'productos con SKU.',
                          ),
                        ),
                      if (_detalles.isEmpty && _variantes.isNotEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Text(
                            'Agrega las variantes y cantidades que recibiste.',
                            style: TextStyle(color: AppColors.textoSecundario),
                          ),
                        ),
                      ..._detalles.asMap().entries.map((entry) {
                        final index = entry.key;
                        final detalle = entry.value;
                        return Card(
                          child: ListTile(
                            title: Text(detalle.productoNombre),
                            subtitle: Text(
                              'SKU: ${detalle.sku} • '
                              '${detalle.cantidad} × '
                              'C\$ ${detalle.costoUnitario.toStringAsFixed(2)}',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'C\$ ${detalle.subtotal.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Quitar producto',
                                  onPressed: _guardando
                                      ? null
                                      : () => setState(
                                          () => _detalles.removeAt(index),
                                        ),
                                  icon: const Icon(Icons.delete_outline),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                      const SizedBox(height: 16),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          'Total: C\$ ${_total.toStringAsFixed(2)}',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton.icon(
                        onPressed: _guardando ? null : _guardar,
                        icon: _guardando
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.save_outlined),
                        label: Text(
                          _guardando ? 'Guardando...' : 'Guardar compra',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

class _DialogoDetalleCompra extends StatefulWidget {
  final List<VarianteCompra> variantes;

  const _DialogoDetalleCompra({required this.variantes});

  @override
  State<_DialogoDetalleCompra> createState() => _DialogoDetalleCompraState();
}

class _DialogoDetalleCompraState extends State<_DialogoDetalleCompra> {
  final _formKey = GlobalKey<FormState>();
  final _cantidad = TextEditingController(text: '1');
  final _costo = TextEditingController();
  String? _varianteId;

  VarianteCompra? get _varianteSeleccionada {
    for (final variante in widget.variantes) {
      if (variante.id == _varianteId) return variante;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    if (widget.variantes.isNotEmpty) {
      _varianteId = widget.variantes.first.id;
      _costo.text = widget.variantes.first.costo.toString();
    }
  }

  @override
  void dispose() {
    _cantidad.dispose();
    _costo.dispose();
    super.dispose();
  }

  void _guardar() {
    if (!_formKey.currentState!.validate()) return;
    final variante = _varianteSeleccionada;
    if (variante == null) return;
    Navigator.of(context).pop(
      CompraDetalle(
        varianteId: variante.id,
        sku: variante.sku,
        productoNombre: variante.productoNombre,
        cantidad: double.parse(_cantidad.text),
        costoUnitario: double.parse(_costo.text),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Agregar producto'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: _varianteId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Producto / SKU'),
              items: widget.variantes
                  .map(
                    (variante) => DropdownMenuItem<String>(
                      value: variante.id,
                      child: Text(
                        '${variante.productoNombre} • ${variante.sku}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (id) {
                setState(() {
                  _varianteId = id;
                  final variante = _varianteSeleccionada;
                  if (variante != null) _costo.text = variante.costo.toString();
                });
              },
              validator: (value) =>
                  value == null ? 'Selecciona un producto' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _cantidad,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(labelText: 'Cantidad'),
              validator: (value) {
                final cantidad = double.tryParse(value ?? '');
                return cantidad == null || cantidad <= 0
                    ? 'Ingresa una cantidad mayor a cero'
                    : null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _costo,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Costo unitario',
                prefixText: 'C\$ ',
              ),
              validator: (value) {
                final costo = double.tryParse(value ?? '');
                return costo == null || costo < 0
                    ? 'Ingresa un costo válido'
                    : null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(onPressed: _guardar, child: const Text('Agregar')),
      ],
    );
  }
}
