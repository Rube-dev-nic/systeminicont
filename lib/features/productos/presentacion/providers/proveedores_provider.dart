import 'package:flutter_riverpod/legacy.dart';
import 'package:system_inicont/features/productos/data/proveedores_repository.dart';
import 'package:system_inicont/features/productos/data/models/proveedor.dart';

final proveedoresProvider =
    StateNotifierProvider<ProveedoresNotifier, List<Proveedor>>((ref) {
      return ProveedoresNotifier(ref.watch(proveedoresRepositoryProvider));
    });

class ProveedoresNotifier extends StateNotifier<List<Proveedor>> {
  final ProveedoresRepository _repo;
  ProveedoresNotifier(this._repo) : super([]);

  Future<void> cargar() async {
    state = await _repo.listarProveedores();
  }

  Future<void> crear(String nombre, {String? telefono, String? correo}) async {
    await _repo.crearProveedor(
      nombre: nombre,
      telefono: telefono,
      correo: correo,
    );
    await cargar();
  }

  Future<void> actualizar(
    String id,
    String nombre, {
    String? telefono,
    String? correo,
  }) async {
    await _repo.actualizarProveedor(
      id: id,
      nombre: nombre,
      telefono: telefono,
      correo: correo,
    );
    await cargar();
  }

  Future<void> eliminar(String id) async {
    await _repo.eliminarProveedor(id);
    await cargar();
  }
}
