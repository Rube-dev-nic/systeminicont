import 'package:flutter_riverpod/legacy.dart';
import 'package:system_inicont/features/inventario/data/inventario_repository.dart';
import 'package:system_inicont/features/inventario/data/models/existencia_inventario.dart';

final inventarioProvider =
    StateNotifierProvider<InventarioNotifier, List<ExistenciaInventario>>((
      ref,
    ) {
      return InventarioNotifier(ref.watch(inventarioRepositoryProvider));
    });

class InventarioNotifier extends StateNotifier<List<ExistenciaInventario>> {
  final InventarioRepository _repository;
  InventarioNotifier(this._repository) : super([]);

  Future<void> cargar() async {
    state = await _repository.listarExistencias();
  }
}
