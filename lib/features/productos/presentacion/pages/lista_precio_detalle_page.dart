import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:system_inicont/core/errors/manejo_errores.dart';
import 'package:system_inicont/core/theme/app_colors.dart';
import 'package:system_inicont/core/widgets/pop_scope_wrapper.dart';
import 'package:system_inicont/features/productos/data/models/lista_precio.dart';
import 'package:system_inicont/features/productos/data/models/producto.dart';
import 'package:system_inicont/features/productos/data/models/variante.dart';
import 'package:system_inicont/features/productos/data/precios_repository.dart';
import 'package:system_inicont/features/productos/presentacion/providers/precios_provider.dart';
import 'package:system_inicont/features/productos/presentacion/providers/productos_provider.dart';

class ListaPrecioDetallePage extends ConsumerStatefulWidget {
  final String listaId;
  final ListaPrecio? lista;

  const ListaPrecioDetallePage({super.key, required this.listaId, this.lista});

  @override
  ConsumerState<ListaPrecioDetallePage> createState() =>
      _ListaPrecioDetallePageState();
}

class _ListaPrecioDetallePageState
    extends ConsumerState<ListaPrecioDetallePage> {
  bool _cargando = true;
  String? _error;
  String _busqueda = '';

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
      await Future.wait([
        ref
            .read(preciosProvider.notifier)
            .cargarItemsListaPrecio(widget.listaId),
        ref.read(productosProvider.notifier).cargar(),
      ]);
    } catch (error) {
      if (mounted) setState(() => _error = mensajeDeError(error));
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _abrirFormularioItem({ItemListaPrecio? item}) async {
    final productos = ref.read(productosProvider);
    if (item == null && productos.isEmpty) {
      _mostrarMensaje('Agrega primero un producto activo con variantes.');
      return;
    }

    final itemsActuales =
        ref.read(preciosProvider)['items_lista_${widget.listaId}']
            as List<ItemListaPrecio>? ??
        const <ItemListaPrecio>[];
    final repositorio = ref.read(preciosRepositoryProvider);
    final itemEditado = await showDialog<ItemListaPrecio>(
      context: context,
      builder: (context) => _FormularioItemListaPrecioDialog(
        listaId: widget.listaId,
        productos: productos,
        itemsActuales: itemsActuales,
        item: item,
        descripcionVariante: item == null ? null : _descripcionVariante(item),
        cargarVariantes: repositorio.listarVariantes,
      ),
    );
    if (itemEditado == null) return;

    try {
      if (item == null) {
        await ref
            .read(preciosProvider.notifier)
            .agregarItemListaPrecio(itemEditado);
      } else {
        await ref
            .read(preciosProvider.notifier)
            .actualizarItemListaPrecio(itemEditado);
      }
    } catch (error) {
      if (mounted) _mostrarMensaje(mensajeDeError(error));
    }
  }

  bool _coincideConBusqueda(ItemListaPrecio item) {
    final query = _busqueda.trim().toLowerCase();
    if (query.isEmpty) return true;
    final contenido = [
      item.productoNombre,
      item.sku,
      item.talla,
      item.color,
    ].whereType<String>().join(' ').toLowerCase();
    return contenido.contains(query);
  }

  Future<void> _eliminarItem(ItemListaPrecio item) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Quitar variante'),
        content: Text(
          '¿Quitar ${_descripcionVariante(item)} de esta lista de precios?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Quitar'),
          ),
        ],
      ),
    );
    if (confirmar != true) return;
    try {
      await ref
          .read(preciosProvider.notifier)
          .eliminarItemListaPrecio(widget.listaId, item.varianteId);
    } catch (error) {
      if (mounted) _mostrarMensaje(mensajeDeError(error));
    }
  }

  String _descripcionVariante(ItemListaPrecio item) {
    final detalles = [
      item.productoNombre,
      if (item.sku?.isNotEmpty == true) 'SKU ${item.sku}',
      if (item.talla?.isNotEmpty == true) 'Talla ${item.talla}',
      if (item.color?.isNotEmpty == true) 'Color ${item.color}',
    ].whereType<String>().toList();
    return detalles.isEmpty
        ? 'Variante ${item.varianteId}'
        : detalles.join(' • ');
  }

  void _mostrarMensaje(String mensaje) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensaje)));
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(preciosProvider);
    final items =
        state['items_lista_${widget.listaId}'] as List<ItemListaPrecio>? ??
        const <ItemListaPrecio>[];
    final productos = ref.watch(productosProvider);
    final itemsFiltrados = items.where(_coincideConBusqueda).toList();

    return PopScopeWrapper(
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.lista?.nombre ?? 'Detalle de lista'),
          leading: const BackButton(),
          actions: [
            IconButton(
              onPressed: _cargando || productos.isEmpty
                  ? null
                  : () => _abrirFormularioItem(),
              tooltip: 'Agregar variante y precio',
              icon: const Icon(Icons.add_circle_outline),
            ),
          ],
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
            : RefreshIndicator(
                onRefresh: _cargar,
                child: items.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          SizedBox(
                            height: MediaQuery.sizeOf(context).height * 0.65,
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.price_change_outlined,
                                      size: 56,
                                      color: AppColors.textoSecundario,
                                    ),
                                    const SizedBox(height: 12),
                                    const Text(
                                      'Esta lista todavía no tiene variantes.',
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 12),
                                    FilledButton.icon(
                                      onPressed: productos.isEmpty
                                          ? null
                                          : () => _abrirFormularioItem(),
                                      icon: const Icon(Icons.add),
                                      label: const Text('Agregar variante'),
                                    ),
                                    if (productos.isEmpty)
                                      const Padding(
                                        padding: EdgeInsets.only(top: 8),
                                        child: Text(
                                          'Primero registra productos activos con variantes.',
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      )
                    : ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                            child: TextField(
                              onChanged: (value) =>
                                  setState(() => _busqueda = value),
                              decoration: InputDecoration(
                                labelText: 'Buscar producto o SKU',
                                prefixIcon: const Icon(Icons.search),
                                suffixIcon: _busqueda.isEmpty
                                    ? null
                                    : IconButton(
                                        tooltip: 'Limpiar búsqueda',
                                        onPressed: () =>
                                            setState(() => _busqueda = ''),
                                        icon: const Icon(Icons.clear),
                                      ),
                                border: const OutlineInputBorder(),
                              ),
                            ),
                          ),
                          if (itemsFiltrados.isEmpty)
                            Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                items.isEmpty
                                    ? 'Esta lista todavía no tiene variantes.'
                                    : 'No hay variantes que coincidan con la búsqueda.',
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ...itemsFiltrados.map(
                            (item) => ListTile(
                              title: Text(
                                item.productoNombre ?? item.sku ?? 'Variante',
                              ),
                              subtitle: Text(
                                [
                                  if (item.sku?.isNotEmpty == true &&
                                      item.productoNombre != null)
                                    'SKU ${item.sku}',
                                  if (item.talla?.isNotEmpty == true)
                                    'Talla ${item.talla}',
                                  if (item.color?.isNotEmpty == true)
                                    'Color ${item.color}',
                                  if (item.varianteActiva == false) 'Inactiva',
                                  if (item.precioBase != null)
                                    'Precio base: ${item.precioBase!.toStringAsFixed(2)}',
                                  'Precio de lista: ${item.precio.toStringAsFixed(2)}',
                                ].join(' • '),
                              ),
                              leading: const CircleAvatar(
                                child: Icon(Icons.sell_outlined),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: 'Editar precio',
                                    onPressed: () =>
                                        _abrirFormularioItem(item: item),
                                    icon: const Icon(Icons.edit_outlined),
                                  ),
                                  IconButton(
                                    tooltip: 'Quitar variante',
                                    color: AppColors.alerta,
                                    onPressed: () => _eliminarItem(item),
                                    icon: const Icon(Icons.delete_outline),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
      ),
    );
  }
}

class _FormularioItemListaPrecioDialog extends StatefulWidget {
  final String listaId;
  final List<Producto> productos;
  final List<ItemListaPrecio> itemsActuales;
  final ItemListaPrecio? item;
  final String? descripcionVariante;
  final Future<List<Variante>> Function(String productoId) cargarVariantes;

  const _FormularioItemListaPrecioDialog({
    required this.listaId,
    required this.productos,
    required this.itemsActuales,
    required this.item,
    required this.descripcionVariante,
    required this.cargarVariantes,
  });

  @override
  State<_FormularioItemListaPrecioDialog> createState() =>
      _FormularioItemListaPrecioDialogState();
}

class _FormularioItemListaPrecioDialogState
    extends State<_FormularioItemListaPrecioDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _precioController;
  String? _productoId;
  String? _varianteId;
  List<Variante> _variantes = [];
  bool _cargandoVariantes = false;
  String? _errorVariantes;
  bool _mostrarErrorVariante = false;

  @override
  void initState() {
    super.initState();
    _precioController = TextEditingController(
      text: widget.item?.precio.toStringAsFixed(2) ?? '',
    );
    _varianteId = widget.item?.varianteId;
  }

  Future<void> _seleccionarProducto(String? id) async {
    final productoId = id == null || id.isEmpty ? null : id;
    setState(() {
      _productoId = productoId;
      _varianteId = null;
      _variantes = [];
      _errorVariantes = null;
      _cargandoVariantes = productoId != null;
      _mostrarErrorVariante = false;
    });
    if (productoId == null) return;

    try {
      final variantes = await widget.cargarVariantes(productoId);
      if (mounted) setState(() => _variantes = variantes);
    } catch (error) {
      if (mounted) setState(() => _errorVariantes = mensajeDeError(error));
    } finally {
      if (mounted) setState(() => _cargandoVariantes = false);
    }
  }

  @override
  void dispose() {
    _precioController.dispose();
    super.dispose();
  }

  void _guardar() {
    if (!_formKey.currentState!.validate()) return;
    if (widget.item == null && _varianteId == null) {
      setState(() => _mostrarErrorVariante = true);
      return;
    }
    final precio = double.parse(
      _precioController.text.trim().replaceAll(',', '.'),
    );
    Navigator.of(context).pop(
      ItemListaPrecio(
        listaId: widget.listaId,
        varianteId: widget.item?.varianteId ?? _varianteId!,
        precio: precio,
      ),
    );
  }

  String? _validarPrecio(String? value) {
    final texto = value?.trim().replaceAll(',', '.') ?? '';
    final precio = double.tryParse(texto);
    if (texto.isEmpty || precio == null || !precio.isFinite) {
      return 'Escribe un precio válido';
    }
    if (precio < 0) return 'El precio no puede ser negativo';
    final partes = texto.split('.');
    if (partes.length > 1 && partes.last.length > 2) {
      return 'Usa como máximo dos decimales';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final variantesExcluidas = widget.itemsActuales
        .map((item) => item.varianteId)
        .toSet();
    final variantesDisponibles = _variantes
        .where((variante) => !variantesExcluidas.contains(variante.id))
        .toList();

    return AlertDialog(
      title: Text(
        widget.item == null ? 'Agregar producto a la lista' : 'Editar precio',
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.item == null) ...[
                DropdownButtonFormField<String>(
                  initialValue: _productoId ?? '',
                  decoration: const InputDecoration(
                    labelText: 'Producto',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: '',
                      child: Text('Selecciona un producto'),
                    ),
                    ...widget.productos.map(
                      (Producto producto) => DropdownMenuItem(
                        value: producto.id,
                        child: Text(
                          producto.nombre,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  validator: (value) => value == null || value.isEmpty
                      ? 'Selecciona un producto'
                      : null,
                  onChanged: _seleccionarProducto,
                ),
                if (_productoId != null && _cargandoVariantes)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                if (_productoId != null && _errorVariantes != null)
                  Column(
                    children: [
                      Text(
                        _errorVariantes!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.alerta),
                      ),
                      TextButton.icon(
                        onPressed: () => _seleccionarProducto(_productoId),
                        icon: const Icon(Icons.refresh),
                        label: const Text('Reintentar'),
                      ),
                    ],
                  ),
                if (_productoId != null &&
                    !_cargandoVariantes &&
                    _errorVariantes == null &&
                    variantesDisponibles.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    key: ValueKey(_productoId),
                    initialValue: _varianteId ?? '',
                    decoration: const InputDecoration(
                      labelText: 'Variante',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: '',
                        child: Text('Selecciona una variante'),
                      ),
                      ...variantesDisponibles.map(
                        (variante) => DropdownMenuItem(
                          value: variante.id,
                          child: Text(
                            '${variante.sku} • ${variante.nombreCompleto} • '
                            'Base ${variante.precio.toStringAsFixed(2)}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                    validator: (value) => value == null || value.isEmpty
                        ? 'Selecciona una variante'
                        : null,
                    onChanged: (id) => setState(() {
                      _varianteId = id == null || id.isEmpty ? null : id;
                      _mostrarErrorVariante = false;
                    }),
                  ),
                ],
                if (_productoId != null &&
                    !_cargandoVariantes &&
                    _errorVariantes == null &&
                    variantesDisponibles.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: Text(
                      'Este producto no tiene variantes disponibles para esta lista.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                if (_mostrarErrorVariante)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      'Selecciona una variante disponible antes de guardar.',
                      style: TextStyle(color: AppColors.alerta),
                    ),
                  ),
              ] else
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text(
                    widget.descripcionVariante ?? 'Variante seleccionada',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              TextFormField(
                controller: _precioController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'Precio de esta lista',
                  helperText: widget.item?.precioBase == null
                      ? null
                      : 'Precio base del producto: '
                            '${widget.item!.precioBase!.toStringAsFixed(2)}',
                  border: const OutlineInputBorder(),
                ),
                validator: _validarPrecio,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _guardar, child: const Text('Guardar precio')),
      ],
    );
  }
}
