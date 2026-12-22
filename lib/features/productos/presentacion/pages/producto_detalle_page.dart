import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:system_inicont/core/errors/manejo_errores.dart';
import 'package:system_inicont/core/theme/app_colors.dart';
import 'package:system_inicont/core/widgets/pop_scope_wrapper.dart';
import 'package:system_inicont/features/productos/presentacion/widgets/producto_imagen.dart';
import 'package:system_inicont/features/productos/presentacion/widgets/variantes_producto_section.dart';
import 'package:system_inicont/features/productos/presentacion/providers/productos_provider.dart';

class ProductoDetallePage extends ConsumerStatefulWidget {
  final String productoId;

  const ProductoDetallePage({super.key, required this.productoId});

  @override
  ConsumerState<ProductoDetallePage> createState() =>
      _ProductoDetallePageState();
}

class _ProductoDetallePageState extends ConsumerState<ProductoDetallePage> {
  @override
  Widget build(BuildContext context) {
    final productoAsync = ref.watch(productoDetalleProvider(widget.productoId));

    return productoAsync.when(
      data: (producto) {
        if (producto == null) {
          return _estado('No se encontró el producto');
        }

        return PopScopeWrapper(
          child: Scaffold(
            appBar: AppBar(
              title: Text(producto.nombre),
              leading: const BackButton(),
            ),
            body: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Center(
                  child: producto.imagenUrl == null
                      ? CircleAvatar(
                          radius: 50,
                          backgroundColor: AppColors.verde.withValues(
                            alpha: 0.1,
                          ),
                          child: Text(
                            producto.nombre.isNotEmpty
                                ? producto.nombre[0].toUpperCase()
                                : '?',
                            style: const TextStyle(
                              fontSize: 32,
                              color: AppColors.verde,
                            ),
                          ),
                        )
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: ProductoImagen(
                            url: producto.imagenUrl,
                            width: 260,
                            height: 220,
                            fit: BoxFit.contain,
                          ),
                        ),
                ),
                const SizedBox(height: 24),
                Center(
                  child: Text(
                    producto.nombre,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                if (producto.descripcion != null &&
                    producto.descripcion!.isNotEmpty)
                  Center(
                    child: Text(
                      producto.descripcion!,
                      style: const TextStyle(
                        fontSize: 16,
                        color: AppColors.textoSecundario,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                const SizedBox(height: 24),
                _dato(
                  'Código de barras',
                  producto.codigoBarras ?? 'Sin código',
                ),
                _dato(
                  'Precio de compra',
                  '\$${producto.precioCompra.toStringAsFixed(2)}',
                ),
                _dato(
                  'Precio de venta',
                  '\$${producto.precioVenta.toStringAsFixed(2)}',
                ),
                _dato(
                  'Stock actual',
                  '${producto.stock.toStringAsFixed(0)} unidades',
                ),
                _dato(
                  'Stock mínimo',
                  '${producto.stockMinimo.toStringAsFixed(0)} unidades',
                ),
                _dato(
                  'Estado',
                  producto.estadoExistencias,
                  color: producto.estaAgotado
                      ? AppColors.error
                      : producto.pocasDisponibles
                      ? AppColors.alerta
                      : AppColors.exito,
                ),
                _dato('Activo', producto.activo ? 'Sí' : 'No'),
                const SizedBox(height: 8),
                VariantesProductoSection(productoId: producto.id),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => context.push(
                          '/productos/${Uri.encodeComponent(producto.id)}/editar',
                        ),
                        icon: const Icon(Icons.edit),
                        label: const Text('Editar producto'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
      error: (error, _) => _estado(
        mensajeDeError(error),
        alReintentar: () =>
            ref.invalidate(productoDetalleProvider(widget.productoId)),
      ),
      loading: () => _estado(null, cargando: true),
    );
  }

  Widget _estado(
    String? mensaje, {
    bool cargando = false,
    VoidCallback? alReintentar,
  }) {
    return PopScopeWrapper(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Producto'),
          leading: const BackButton(),
        ),
        body: Center(
          child: cargando
              ? const CircularProgressIndicator()
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      mensaje ?? 'No se encontró el producto',
                      textAlign: TextAlign.center,
                    ),
                    if (alReintentar != null) ...[
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: alReintentar,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Reintentar'),
                      ),
                    ],
                  ],
                ),
        ),
      ),
    );
  }

  Widget _dato(String etiqueta, String valor, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: 140,
            child: Text(
              etiqueta,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textoSecundario,
              ),
            ),
          ),
          Expanded(
            child: Text(
              valor,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
