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

class ProductosPage extends ConsumerStatefulWidget {
  const ProductosPage({super.key});

  @override
  ConsumerState<ProductosPage> createState() => _ProductosPageState();
}

class _ProductosPageState extends ConsumerState<ProductosPage> {
  String? _categoriaSeleccionada;

  @override
  void initState() {
    super.initState();
    _cargarDatos();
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

  @override
  Widget build(BuildContext context) {
    final productos = ref.watch(productosProvider);
    final categorias = ref.watch(categoriasProvider);

    final productosFiltrados = _categoriaSeleccionada == null
        ? productos
        : productos
              .where((p) => p.categoriaId == _categoriaSeleccionada)
              .toList();

    return PopScopeWrapper(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Productos'),
          leading: const BackButton(),
          actions: [
            IconButton(
              icon: const Icon(Icons.add_circle_outline),
              onPressed: _abrirFormulario,
              tooltip: 'Agregar producto',
            ),
          ],
        ),
        body: Column(
          children: [
            // Filtro por categoría
            if (categorias.isNotEmpty)
              SizedBox(
                height: 50,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: categorias.length,
                  itemBuilder: (context, index) {
                    final c = categorias[index];
                    final seleccionado = _categoriaSeleccionada == c.id;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: FilterChip(
                        label: Text(c.nombre),
                        selected: seleccionado,
                        onSelected: (seleccionar) {
                          setState(() {
                            _categoriaSeleccionada = seleccionar ? c.id : null;
                          });
                        },
                      ),
                    );
                  },
                ),
              ),
            Expanded(
              child: productosFiltrados.isEmpty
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
                          Text(
                            _categoriaSeleccionada == null
                                ? 'No hay productos registrados'
                                : 'No hay productos en esta categoría',
                            style: const TextStyle(
                              color: AppColors.textoSecundario,
                            ),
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
                  : ListView.builder(
                      itemCount: productosFiltrados.length,
                      itemBuilder: (context, index) {
                        final p = productosFiltrados[index];
                        final categoriaNombre = categorias
                            .firstWhere(
                              (c) => c.id == p.categoriaId,
                              orElse: () =>
                                  Categoria(id: '', nombre: 'Sin categoría'),
                            )
                            .nombre;
                        return ListTile(
                          onTap: () => context.push(
                            '/productos/${Uri.encodeComponent(p.id)}',
                          ),
                          leading: CircleAvatar(
                            child: Text(
                              p.nombre.isNotEmpty
                                  ? p.nombre[0].toUpperCase()
                                  : '?',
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
                                'Stock: ${p.stock.toStringAsFixed(0)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: p.stockBajo
                                      ? AppColors.alerta
                                      : AppColors.textoSecundario,
                                  fontWeight: p.stockBajo
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              ),
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: Icon(
                                  p.activo ? Icons.check_circle : Icons.block,
                                  color: p.activo
                                      ? AppColors.exito
                                      : AppColors.alerta,
                                ),
                                onPressed: () => _toggleActivo(p),
                                tooltip: p.activo ? 'Desactivar' : 'Activar',
                              ),
                              IconButton(
                                icon: const Icon(Icons.edit),
                                onPressed: () => _abrirFormulario(producto: p),
                                tooltip: 'Editar',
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
