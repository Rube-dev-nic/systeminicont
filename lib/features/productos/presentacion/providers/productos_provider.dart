import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:system_inicont/features/productos/data/productos_repository.dart';
import 'package:system_inicont/features/productos/data/models/producto.dart';

final productosProvider =
    StateNotifierProvider<ProductosNotifier, List<Producto>>((ref) {
      return ProductosNotifier(ref.watch(productosRepositoryProvider));
    });

final productoSeleccionadoProvider = StateProvider<Producto?>((ref) => null);

final productoDetalleProvider = FutureProvider.family<Producto?, String>((
  ref,
  id,
) {
  return ref.watch(productosRepositoryProvider).obtenerProducto(id);
});

class ProductosNotifier extends StateNotifier<List<Producto>> {
  final ProductosRepository _repo;
  ProductosNotifier(this._repo) : super([]);

  Future<void> cargar({String? categoriaId, bool soloActivos = true}) async {
    state = await _repo.listarProductos(
      categoriaId: categoriaId,
      soloActivos: soloActivos,
    );
  }

  Future<void> crear(Producto producto) async {
    await _repo.crearProducto(producto);
    await cargar();
  }

  Future<void> actualizar(Producto producto) async {
    await _repo.actualizarProducto(producto);
    await cargar();
  }

  Future<void> eliminar(String id) async {
    await _repo.eliminarProducto(id);
    await cargar();
  }

  Future<void> ajustarStock(String productoId, double nuevoStock) async {
    await _repo.ajustarStock(productoId, nuevoStock);
    await cargar();
  }

  Future<List<Producto>> stockBajo() async {
    return await _repo.listarStockBajo();
  }
}
