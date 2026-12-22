import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:system_inicont/core/errors/manejo_errores.dart';
import 'package:system_inicont/core/theme/app_colors.dart';
import 'package:system_inicont/core/widgets/pop_scope_wrapper.dart';
import 'package:system_inicont/features/productos/data/models/producto.dart';
import 'package:system_inicont/features/productos/presentacion/providers/productos_provider.dart';
import 'package:system_inicont/features/productos/presentacion/widgets/selector_variante.dart';

class EtiquetasCodigoBarrasPage extends ConsumerStatefulWidget {
  const EtiquetasCodigoBarrasPage({super.key});

  @override
  ConsumerState<EtiquetasCodigoBarrasPage> createState() =>
      _EtiquetasCodigoBarrasPageState();
}

class _EtiquetasCodigoBarrasPageState
    extends ConsumerState<EtiquetasCodigoBarrasPage> {
  bool _cargando = true;
  String? _error;
  String? _productoIdSeleccionado;
  String? _varianteIdSeleccionada;

  @override
  void initState() {
    super.initState();
    _cargarProductos();
  }

  Future<void> _cargarProductos() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      await ref.read(productosProvider.notifier).cargar();
    } catch (error) {
      if (mounted) setState(() => _error = mensajeDeError(error));
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final productos = ref.watch(productosProvider);
    final productoSeleccionado =
        productos.any((producto) => producto.id == _productoIdSeleccionado)
        ? _productoIdSeleccionado ?? ''
        : '';

    return PopScopeWrapper(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Códigos de barras'),
          leading: const BackButton(),
          actions: [
            IconButton(
              onPressed: _cargando ? null : _cargarProductos,
              tooltip: 'Actualizar productos',
              icon: const Icon(Icons.refresh),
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
                        onPressed: _cargarProductos,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Reintentar'),
                      ),
                    ],
                  ),
                ),
              )
            : productos.isEmpty
            ? const Center(
                child: Text('No hay productos activos para asignar códigos.'),
              )
            : ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const Text(
                    'Selecciona el producto y la variante a la que deseas '
                    'asignar códigos de barras.',
                    style: TextStyle(color: AppColors.textoSecundario),
                  ),
                  const SizedBox(height: 20),
                  DropdownButtonFormField<String>(
                    key: ValueKey(productoSeleccionado),
                    initialValue: productoSeleccionado,
                    decoration: const InputDecoration(
                      labelText: 'Producto',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: '',
                        child: Text('Selecciona un producto'),
                      ),
                      ...productos.map(
                        (Producto producto) => DropdownMenuItem(
                          value: producto.id,
                          child: Text(producto.nombre),
                        ),
                      ),
                    ],
                    onChanged: (id) => setState(() {
                      _productoIdSeleccionado = id == null || id.isEmpty
                          ? null
                          : id;
                      _varianteIdSeleccionada = null;
                    }),
                  ),
                  if (productoSeleccionado.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    SelectorVariante(
                      key: ValueKey('variantes-$productoSeleccionado'),
                      productoId: productoSeleccionado,
                      varianteIdSeleccionada: _varianteIdSeleccionada,
                      onVarianteSeleccionada: (id) => setState(
                        () => _varianteIdSeleccionada = id == null || id.isEmpty
                            ? null
                            : id,
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _varianteIdSeleccionada == null
                          ? null
                          : () => context.push(
                              '/productos/variantes/'
                              '${Uri.encodeComponent(_varianteIdSeleccionada!)}'
                              '/codigos-barras',
                            ),
                      icon: const Icon(Icons.qr_code_2_outlined),
                      label: const Text('Gestionar códigos de barras'),
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}
