import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:system_inicont/core/errors/manejo_errores.dart';
import 'package:system_inicont/core/widgets/pop_scope_wrapper.dart';
import 'package:system_inicont/features/auth/data/auth_repository.dart';
import 'package:system_inicont/features/productos/data/models/lista_precio.dart';
import 'package:system_inicont/features/productos/data/precios_repository.dart';
import 'package:system_inicont/features/ventas/data/models/articulo_venta.dart';
import 'package:system_inicont/features/ventas/data/ventas_repository.dart';

class PosPage extends ConsumerStatefulWidget {
  const PosPage({super.key});

  @override
  ConsumerState<PosPage> createState() => _PosPageState();
}

class _PosPageState extends ConsumerState<PosPage> {
  final _busquedaController = TextEditingController();
  final _efectivoController = TextEditingController();
  final _transferenciaController = TextEditingController();
  final Map<String, int> _carrito = {};
  List<ArticuloVenta> _catalogo = [];
  List<ListaPrecio> _listas = [];
  Map<String, ItemListaPrecio> _preciosLista = {};
  String? _listaId;
  String _metodoPago = 'efectivo';
  bool _cargando = true;
  bool _cargandoLista = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  @override
  void dispose() {
    _busquedaController.dispose();
    _efectivoController.dispose();
    _transferenciaController.dispose();
    super.dispose();
  }

  Future<void> _cargarDatos() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final resultados = await Future.wait([
        ref.read(ventasRepositoryProvider).listarCatalogo(),
        ref.read(preciosRepositoryProvider).listarListasPrecios(),
      ]);
      if (!mounted) return;
      setState(() {
        _catalogo = resultados[0] as List<ArticuloVenta>;
        _listas = resultados[1] as List<ListaPrecio>;
        final variantesDisponibles = _catalogo
            .map((articulo) => articulo.varianteId)
            .toSet();
        _carrito.removeWhere(
          (varianteId, _) => !variantesDisponibles.contains(varianteId),
        );
      });
    } catch (error) {
      if (mounted) setState(() => _error = mensajeDeError(error));
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _seleccionarLista(String? id) async {
    if (id == null || id.isEmpty) {
      setState(() {
        _listaId = null;
        _preciosLista = {};
      });
      return;
    }
    setState(() {
      _cargandoLista = true;
      _listaId = null;
      _preciosLista = {};
    });
    try {
      final items = await ref
          .read(preciosRepositoryProvider)
          .listarItemsListaPrecio(id);
      if (!mounted) return;
      setState(() {
        _listaId = id;
        _preciosLista = {for (final item in items) item.varianteId: item};
      });
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(mensajeDeError(error))));
      }
    } finally {
      if (mounted) setState(() => _cargandoLista = false);
    }
  }

  double _precio(ArticuloVenta articulo) =>
      _preciosLista[articulo.varianteId]?.precio ?? articulo.precioBase;

  String _textoPrecio(ArticuloVenta articulo) {
    final precioLista = _preciosLista[articulo.varianteId];
    return precioLista == null
        ? 'Precio base ${articulo.precioBase.toStringAsFixed(2)}'
        : 'Precio lista ${precioLista.precio.toStringAsFixed(2)}';
  }

  double get _total {
    var total = 0.0;
    for (final entry in _carrito.entries) {
      final index = _catalogo.indexWhere(
        (articulo) => articulo.varianteId == entry.key,
      );
      if (index >= 0) total += _precio(_catalogo[index]) * entry.value;
    }
    return total;
  }

  double get _efectivoRecibido => _monto(_efectivoController.text);

  double get _transferenciaRecibida => _monto(_transferenciaController.text);

  double _monto(String valor) {
    final monto = double.tryParse(valor.trim().replaceAll(',', '.'));
    return monto != null && monto.isFinite && monto >= 0 ? monto : 0;
  }

  void _agregarArticulo(ArticuloVenta articulo) {
    if (articulo.existencias <= 0) {
      _mostrarMensaje('No hay existencias disponibles de ${articulo.nombre}.');
      return;
    }
    final cantidadActual = _carrito[articulo.varianteId] ?? 0;
    if (cantidadActual + 1 > articulo.existencias) {
      _mostrarMensaje('No hay suficiente existencia para ${articulo.nombre}.');
      return;
    }
    setState(() {
      _carrito[articulo.varianteId] = cantidadActual + 1;
      _busquedaController.clear();
    });
  }

  void _cambiarCantidad(ArticuloVenta articulo, int cambio) {
    final cantidadActual = _carrito[articulo.varianteId] ?? 0;
    final nuevaCantidad = cantidadActual + cambio;
    if (nuevaCantidad <= 0) {
      setState(() => _carrito.remove(articulo.varianteId));
      return;
    }
    if (nuevaCantidad > articulo.existencias) {
      _mostrarMensaje('No hay suficiente existencia de ${articulo.nombre}.');
      return;
    }
    setState(() => _carrito[articulo.varianteId] = nuevaCantidad);
  }

  void _procesarCodigo(String codigo) {
    final buscado = codigo.trim().toLowerCase();
    if (buscado.isEmpty) return;
    final encontrados = _catalogo.where(
      (articulo) =>
          articulo.sku.toLowerCase() == buscado ||
          articulo.codigosBarras.any(
            (valor) => valor.trim().toLowerCase() == buscado,
          ),
    );
    if (encontrados.isEmpty) {
      _mostrarMensaje('No se encontró un producto con ese código.');
      return;
    }
    _agregarArticulo(encontrados.first);
  }

  Future<void> _abrirEscaner() async {
    final codigo = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        var codigoDetectado = false;
        return AlertDialog(
          title: const Text('Escanear código de barras'),
          content: SizedBox(
            width: 420,
            height: 360,
            child: MobileScanner(
              onDetect: (capture) {
                if (codigoDetectado || capture.barcodes.isEmpty) return;
                final valor = capture.barcodes.first.rawValue;
                if (valor == null || valor.isEmpty) return;
                codigoDetectado = true;
                Navigator.of(dialogContext).pop(valor);
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancelar'),
            ),
          ],
        );
      },
    );
    if (codigo == null || !mounted) return;
    _busquedaController.text = codigo;
    _procesarCodigo(codigo);
  }

  void _mostrarMensaje(String mensaje) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensaje)));
  }

  List<ArticuloVenta> get _resultadosBusqueda {
    final query = _busquedaController.text.trim().toLowerCase();
    if (query.isEmpty) return const [];
    return _catalogo
        .where(
          (articulo) =>
              articulo.nombre.toLowerCase().contains(query) ||
              articulo.sku.toLowerCase().contains(query) ||
              (articulo.talla?.toLowerCase().contains(query) ?? false) ||
              (articulo.color?.toLowerCase().contains(query) ?? false) ||
              articulo.codigosBarras.any(
                (codigo) => codigo.toLowerCase().contains(query),
              ),
        )
        .take(30)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return PopScopeWrapper(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Punto de venta'),
          actions: [
            IconButton(
              onPressed: _cargando ? null : _cargarDatos,
              tooltip: 'Actualizar catálogo',
              icon: const Icon(Icons.refresh),
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.menu),
              tooltip: 'Menú',
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'productos',
                  child: ListTile(
                    leading: Icon(Icons.inventory_2_outlined),
                    title: Text('Productos'),
                  ),
                ),
                PopupMenuItem(
                  value: 'categorias',
                  child: ListTile(
                    leading: Icon(Icons.category_outlined),
                    title: Text('Categorías'),
                  ),
                ),
                PopupMenuItem(
                  value: 'proveedores',
                  child: ListTile(
                    leading: Icon(Icons.local_shipping_outlined),
                    title: Text('Proveedores'),
                  ),
                ),
                PopupMenuItem(
                  value: 'inventario',
                  child: ListTile(
                    leading: Icon(Icons.inventory_outlined),
                    title: Text('Inventario'),
                  ),
                ),
                PopupMenuItem(
                  value: 'compras',
                  child: ListTile(
                    leading: Icon(Icons.shopping_cart_outlined),
                    title: Text('Compras'),
                  ),
                ),
                PopupMenuItem(
                  value: 'kardex',
                  child: ListTile(
                    leading: Icon(Icons.receipt_long_outlined),
                    title: Text('Kardex de inventario'),
                  ),
                ),
                PopupMenuItem(
                  value: 'usuarios',
                  child: ListTile(
                    leading: Icon(Icons.people),
                    title: Text('Usuarios del negocio'),
                  ),
                ),
                PopupMenuItem(
                  value: 'roles',
                  child: ListTile(
                    leading: Icon(Icons.work_outline),
                    title: Text('Roles y permisos'),
                  ),
                ),
                PopupMenuItem(
                  value: 'salir',
                  child: ListTile(
                    leading: Icon(Icons.logout),
                    title: Text('Cerrar sesión'),
                  ),
                ),
              ],
              onSelected: (value) async {
                if (value == 'salir') {
                  await ref.read(authRepositoryProvider).cerrarSesion();
                  if (context.mounted) context.go('/login');
                } else {
                  final rutas = {
                    'productos': '/productos',
                    'categorias': '/productos/categorias',
                    'proveedores': '/productos/proveedores',
                    'inventario': '/inventario',
                    'compras': '/inventario/compras',
                    'kardex': '/inventario/kardex',
                    'usuarios': '/usuarios',
                    'roles': '/usuarios/roles',
                  };
                  final ruta = rutas[value];
                  if (ruta != null && context.mounted) context.push(ruta);
                }
              },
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
                        onPressed: _cargarDatos,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Reintentar'),
                      ),
                    ],
                  ),
                ),
              )
            : _construirPuntoVenta(),
      ),
    );
  }

  Widget _construirPuntoVenta() {
    final articulosCarrito = _carrito.keys
        .map(
          (varianteId) => _catalogo.firstWhere(
            (articulo) => articulo.varianteId == varianteId,
          ),
        )
        .toList();
    final resultados = _resultadosBusqueda;
    final recibido = _metodoPago == 'efectivo'
        ? _efectivoRecibido
        : _transferenciaRecibida;
    final restante = (_total - recibido).clamp(0, double.infinity).toDouble();
    final vuelto = _metodoPago == 'efectivo'
        ? (_efectivoRecibido - _total).clamp(0, double.infinity).toDouble()
        : 0.0;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _busquedaController,
                  onChanged: (_) => setState(() {}),
                  onSubmitted: _procesarCodigo,
                  decoration: InputDecoration(
                    labelText: 'Buscar producto, SKU o escanear código',
                    hintText: 'El lector de código también puede escribir aquí',
                    prefixIcon: const Icon(Icons.search),
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      onPressed: _busquedaController.text.isEmpty
                          ? null
                          : () => setState(() {
                              _busquedaController.clear();
                            }),
                      tooltip: 'Limpiar búsqueda',
                      icon: const Icon(Icons.clear),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                onPressed: _abrirEscaner,
                tooltip: 'Abrir cámara para escanear',
                icon: const Icon(Icons.qr_code_scanner),
              ),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _listaId ?? '',
            decoration: InputDecoration(
              labelText: 'Lista de precios para esta venta',
              border: const OutlineInputBorder(),
              suffixIcon: _cargandoLista
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : null,
            ),
            items: [
              const DropdownMenuItem(
                value: '',
                child: Text('Precio base del producto'),
              ),
              ..._listas.map(
                (lista) => DropdownMenuItem(
                  value: lista.id,
                  child: Text(lista.nombre),
                ),
              ),
            ],
            onChanged: _cargandoLista ? null : (id) => _seleccionarLista(id),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: resultados.isNotEmpty
                ? _construirResultados(resultados)
                : _busquedaController.text.trim().isNotEmpty
                ? const Center(
                    child: Text(
                      'No se encontraron productos para esa búsqueda.',
                    ),
                  )
                : articulosCarrito.isEmpty
                ? const Center(
                    child: Text(
                      'Busca o escanea un producto para comenzar la venta.',
                    ),
                  )
                : _construirCarrito(articulosCarrito),
          ),
          const SizedBox(height: 12),
          _construirPago(restante, vuelto),
        ],
      ),
    );
  }

  Widget _construirResultados(List<ArticuloVenta> resultados) {
    return Card(
      child: ListView.separated(
        itemCount: resultados.length,
        separatorBuilder: (context, index) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final articulo = resultados[index];
          final sinStock = articulo.existencias <= 0;
          return ListTile(
            title: Text(articulo.nombre),
            subtitle: Text(
              '${articulo.sku} • ${articulo.talla ?? ''} ${articulo.color ?? ''}'
              ' • Stock ${articulo.existencias.toStringAsFixed(0)}'
              ' • ${_textoPrecio(articulo)}',
            ),
            trailing: IconButton(
              onPressed: sinStock ? null : () => _agregarArticulo(articulo),
              tooltip: 'Agregar al carrito',
              icon: const Icon(Icons.add_shopping_cart),
            ),
          );
        },
      ),
    );
  }

  Widget _construirCarrito(List<ArticuloVenta> articulos) {
    return Card(
      child: Column(
        children: [
          ListTile(
            title: const Text('Productos de la venta'),
            trailing: Text('${articulos.length}'),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.separated(
              itemCount: articulos.length,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final articulo = articulos[index];
                final cantidad = _carrito[articulo.varianteId]!;
                final precio = _precio(articulo);
                return ListTile(
                  title: Text(articulo.nombre),
                  subtitle: Text(
                    '${articulo.descripcion} • ${_textoPrecio(articulo)}'
                    ' (${precio.toStringAsFixed(2)} c/u)'
                    ' • Subtotal ${(precio * cantidad).toStringAsFixed(2)}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        onPressed: () => _cambiarCantidad(articulo, -1),
                        tooltip: 'Disminuir cantidad',
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      Text('$cantidad'),
                      IconButton(
                        onPressed: () => _cambiarCantidad(articulo, 1),
                        tooltip: 'Aumentar cantidad',
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _construirPago(double restante, double vuelto) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Subtotal: C\$ ${_total.toStringAsFixed(2)}'),
                Text(
                  'Total: C\$ ${_total.toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _metodoPago,
                    decoration: const InputDecoration(
                      labelText: 'Método de pago',
                      border: OutlineInputBorder(),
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
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _metodoPago = value);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _metodoPago == 'efectivo'
                        ? _efectivoController
                        : _transferenciaController,
                    onChanged: (_) => setState(() {}),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: _metodoPago == 'efectivo'
                          ? 'Efectivo recibido'
                          : 'Monto transferido',
                      prefixText: 'C\$ ',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _metodoPago == 'efectivo'
                  ? restante > 0
                        ? 'Falta recibir: C\$ ${restante.toStringAsFixed(2)}'
                        : 'Vuelto: C\$ ${vuelto.toStringAsFixed(2)}'
                  : restante > 0
                  ? 'Pendiente de transferir: C\$ ${restante.toStringAsFixed(2)}'
                  : 'Monto de transferencia cubierto',
              textAlign: TextAlign.end,
            ),
            const SizedBox(height: 4),
            Text(
              'No se registra la venta ni se descuenta inventario: falta abrir el turno de caja.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
