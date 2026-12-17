import 'package:flutter_riverpod/legacy.dart';
import 'package:system_inicont/features/inventario/data/kardex_repository.dart';
import 'package:system_inicont/features/inventario/data/models/movimiento_inventario.dart';

final kardexProvider =
    StateNotifierProvider<KardexNotifier, List<MovimientoInventario>>((ref) {
      return KardexNotifier(ref.watch(kardexRepositoryProvider));
    });

class KardexNotifier extends StateNotifier<List<MovimientoInventario>> {
  final KardexRepository _repository;
  KardexNotifier(this._repository) : super([]);

  Future<void> cargar() async {
    state = await _repository.listar();
  }
}
