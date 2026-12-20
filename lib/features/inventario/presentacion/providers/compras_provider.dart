import 'package:flutter_riverpod/legacy.dart';
import 'package:system_inicont/features/inventario/data/compras_repository.dart';
import 'package:system_inicont/features/inventario/data/models/compra.dart';
import 'package:system_inicont/features/inventario/data/models/compra_detalle.dart';

final comprasProvider = StateNotifierProvider<ComprasNotifier, List<Compra>>((
  ref,
) {
  return ComprasNotifier(ref.watch(comprasRepositoryProvider));
});

class ComprasNotifier extends StateNotifier<List<Compra>> {
  final ComprasRepository _repository;
  ComprasNotifier(this._repository) : super([]);

  Future<void> cargar() async {
    state = await _repository.listarCompras();
  }

  Future<void> registrar({
    required String bodegaId,
    String? proveedorId,
    required List<CompraDetalle> detalles,
    required String metodoPago,
  }) async {
    await _repository.registrarCompra(
      bodegaId: bodegaId,
      proveedorId: proveedorId,
      detalles: detalles,
      metodoPago: metodoPago,
    );
    await cargar();
  }

  Future<void> actualizar({
    required String compraId,
    required String bodegaId,
    String? proveedorId,
    required List<CompraDetalle> detalles,
    required String metodoPago,
  }) async {
    await _repository.actualizarCompra(
      compraId: compraId,
      bodegaId: bodegaId,
      proveedorId: proveedorId,
      detalles: detalles,
      metodoPago: metodoPago,
    );
    await cargar();
  }

  Future<void> anular(String compraId) async {
    await _repository.anularCompra(compraId);
    await cargar();
  }
}
