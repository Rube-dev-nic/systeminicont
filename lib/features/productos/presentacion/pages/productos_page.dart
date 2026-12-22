import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:system_inicont/core/errors/manejo_errores.dart';
import 'package:system_inicont/core/theme/app_colors.dart';
import 'package:system_inicont/core/widgets/pop_scope_wrapper.dart';
import 'package:system_inicont/features/productos/data/models/categoria.dart';
import 'package:system_inicont/features/productos/data/models/producto.dart';
import 'package:system_inicont/features/productos/presentacion/providers/categorias_provider.dart';
import 'package:system_inicont/features/productos/presentacion/providers/productos_provider.dart';
import 'package:system_inicont/features/productos/presentacion/widgets/producto_imagen.dart';

class ProductosPage extends ConsumerStatefulWidget {
  const ProductosPage({super.key});

  @override
  ConsumerState<ProductosPage> createState() => _ProductosPageState();
}

class _ProductosPageState extends ConsumerState<ProductosPage> {
  final _busquedaController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  @override
  void dispose() {
    _busquedaController.dispose();
    super.dispose();
  }

  Future<void> _cargarDatos() async {
    await ref.read(categoriasProvider.notifier).cargar();
    await ref.read(productosProvider.notifier).cargar();
  }

  Future<void> _abrirFormulario({Producto? producto}) async {
    final ruta = producto == null
        ? '/productos/nuevo'
        : '/productos/${Uri.encodeComponent(producto.id)}/editar';
    await context.push(ruta);
    if (mounted) await ref.read(productosProvider.notifier).cargar();
  }

  Future<void> _abrirCatalogo(String ruta) async {
    await context.push(ruta);
    if (mounted) await _cargarDatos();
  }

  Future<void> _toggleActivo(Producto producto) async {
    try {
      await ref
          .read(productosProvider.notifier)
          .actualizar(producto.copyWith(activo: !producto.activo));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(mensajeDeError(e))));
      }
    }
  }

  Future<void> _eliminarProducto(Producto producto) async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar producto'),
        content: Text(
          '“${producto.nombre}” dejará de aparecer en la lista de productos '
          'activos. Su historial de inventario se conservará.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmado != true) return;

    try {
      await ref.read(productosProvider.notifier).eliminar(producto.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Producto eliminado de la lista activa'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(mensajeDeError(e))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final productos = ref.watch(productosProvider);
    final categorias = ref.watch(categoriasProvider);
    final termino = _busquedaController.text.trim().toLowerCase();
    final productosFiltrados = termino.isEmpty
        ? productos
        : productos.where((producto) {
            return producto.nombre.toLowerCase().contains(termino) ||
                (producto.sku ?? '').toLowerCase().contains(termino) ||
                (producto.codigoBarras ?? '').toLowerCase().contains(termino);
          }).toList();

    return PopScopeWrapper(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Productos'),
          leading: const BackButton(),
          actions: [
            PopupMenuButton<String>(
              tooltip: 'Administrar catálogo',
              onSelected: _abrirCatalogo,
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: '/productos/categorias',
                  child: Text('Categorías'),
                ),
                PopupMenuItem(
                  value: '/productos/proveedores',
                  child: Text('Proveedores'),
                ),
                PopupMenuItem(
                  value: '/productos/lista-precios',
                  child: Text('Listas de precios'),
                ),
                PopupMenuItem(
                  value: '/productos/codigos-barras',
                  child: Text('Códigos de barras'),
                ),
              ],
            ),
            IconButton(
              icon: const Icon(Icons.add_circle_outline),
              onPressed: _abrirFormulario,
              tooltip: 'Agregar producto',
            ),
          ],
        ),
        body: productos.isEmpty
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.inventory_outlined,
                      size: 64,
                      color: AppColors.textoSecundario,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'No hay productos registrados',
                      style: TextStyle(color: AppColors.textoSecundario),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: _abrirFormulario,
                      icon: const Icon(Icons.add_box_outlined),
                      label: const Text('Agregar producto'),
                    ),
                  ],
                ),
              )
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: TextField(
                      controller: _busquedaController,
                      textInputAction: TextInputAction.search,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Buscar por nombre, SKU o código de barras',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _busquedaController.text.isEmpty
                            ? null
                            : IconButton(
                                icon: const Icon(Icons.clear),
                                tooltip: 'Limpiar búsqueda',
                                onPressed: () {
                                  _busquedaController.clear();
                                  setState(() {});
                                },
                              ),
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  Expanded(
                    child: productosFiltrados.isEmpty
                        ? const Center(
                            child: Text('No se encontraron productos'),
                          )
                        : ListView.builder(
                            itemCount: productosFiltrados.length,
                            itemBuilder: (context, index) {
                              final p = productosFiltrados[index];
                              final categoriaNombre = categorias
                                  .firstWhere(
                                    (c) => c.id == p.categoriaId,
                                    orElse: () => Categoria(
                                      id: '',
                                      nombre: 'Sin categoría',
                                    ),
                                  )
                                  .nombre;
                              return ListTile(
                                onTap: () => context.push(
                                  '/productos/${Uri.encodeComponent(p.id)}',
                                ),
                                leading: p.imagenUrl == null
                                    ? CircleAvatar(
                                        child: Text(
                                          p.nombre.isNotEmpty
                                              ? p.nombre[0].toUpperCase()
                                              : '?',
                                        ),
                                      )
                                    : ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: ProductoImagen(
                                          url: p.imagenUrl,
                                          width: 52,
                                          height: 52,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                title: Text(p.nombre),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '$categoriaNombre  •  ${p.precioVenta.toStringAsFixed(2)}',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Existencias: ${p.stock.toStringAsFixed(0)} '
                                      '• ${p.estadoExistencias}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: p.estaAgotado
                                            ? AppColors.error
                                            : p.pocasDisponibles
                                            ? AppColors.alerta
                                            : AppColors.exito,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: Icon(
                                        p.activo
                                            ? Icons.check_circle
                                            : Icons.block,
                                        color: p.activo
                                            ? AppColors.exito
                                            : AppColors.alerta,
                                      ),
                                      onPressed: () => _toggleActivo(p),
                                      tooltip: p.activo
                                          ? 'Desactivar'
                                          : 'Activar',
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.edit),
                                      onPressed: () =>
                                          _abrirFormulario(producto: p),
                                      tooltip: 'Editar',
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline),
                                      onPressed: () => _eliminarProducto(p),
                                      tooltip: 'Eliminar producto',
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
      ),
    );
  }
}
