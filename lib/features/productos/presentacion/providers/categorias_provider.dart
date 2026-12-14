import 'package:flutter_riverpod/legacy.dart';
import 'package:system_inicont/features/productos/data/categorias_repository.dart';
import 'package:system_inicont/features/productos/data/models/categoria.dart';

final categoriasProvider =
    StateNotifierProvider<CategoriasNotifier, List<Categoria>>((ref) {
      return CategoriasNotifier(ref.watch(categoriasRepositoryProvider));
    });

class CategoriasNotifier extends StateNotifier<List<Categoria>> {
  final CategoriasRepository _repo;
  CategoriasNotifier(this._repo) : super([]);

  Future<void> cargar() async {
    state = await _repo.listarCategorias();
  }

  Future<void> crear(String nombre, {String? categoriaPadreId}) async {
    await _repo.crearCategoria(
      nombre: nombre,
      categoriaPadreId: categoriaPadreId,
    );
    await cargar();
  }

  Future<void> actualizar(
    String id,
    String nombre, {
    String? categoriaPadreId,
  }) async {
    await _repo.actualizarCategoria(
      id: id,
      nombre: nombre,
      categoriaPadreId: categoriaPadreId,
    );
    await cargar();
  }

  Future<void> eliminar(String id) async {
    await _repo.eliminarCategoria(id);
    await cargar();
  }
}
