import 'package:flutter_riverpod/legacy.dart';
import 'package:system_inicont/features/productos/data/precios_repository.dart';
import 'package:system_inicont/features/productos/data/models/codigo_barras.dart';
import 'package:system_inicont/features/productos/data/models/lista_precio.dart';
import 'package:system_inicont/features/productos/data/models/variante.dart';

final preciosProvider =
    StateNotifierProvider<PreciosNotifier, Map<String, dynamic>>((ref) {
      return PreciosNotifier(ref.watch(preciosRepositoryProvider));
    });

class PreciosNotifier extends StateNotifier<Map<String, dynamic>> {
  final PreciosRepository _repo;
  PreciosNotifier(this._repo) : super({});

  List<Variante> _variantes = [];
  List<CodigoBarras> _codigosBarras = [];
  List<ListaPrecio> _listasPrecios = [];
  List<ItemListaPrecio> _itemsListaPrecio = [];

  // ========== VARIANTES ==========

  List<Variante> get variantes => _variantes;

  Future<void> cargarVariantes(String productoId) async {
    _variantes = await _repo.listarVariantes(productoId);
    state = {...state, 'variantes_producto_$productoId': _variantes};
  }

  Future<void> crearVariante(Variante variante) async {
    await _repo.crearVariante(variante);
  }

  Future<void> actualizarVariante(Variante variante) async {
    await _repo.actualizarVariante(variante);
  }

  Future<void> eliminarVariante(String id) async {
    await _repo.eliminarVariante(id);
  }

  // ========== CÓDIGOS DE BARRAS ==========

  List<CodigoBarras> get codigosBarras => _codigosBarras;

  Future<void> cargarCodigosBarras(String varianteId) async {
    _codigosBarras = await _repo.listarCodigosBarras(varianteId);
    state = {...state, 'codigos_variante_$varianteId': _codigosBarras};
  }

  Future<void> crearCodigoBarras(CodigoBarras codigo) async {
    await _repo.crearCodigoBarras(codigo);
    await cargarCodigosBarras(codigo.varianteId);
  }

  Future<void> eliminarCodigoBarras(String id, String varianteId) async {
    await _repo.eliminarCodigoBarras(id);
    await cargarCodigosBarras(varianteId);
  }

  // ========== LISTAS DE PRECIOS ==========

  List<ListaPrecio> get listasPrecios => _listasPrecios;

  Future<void> cargarListasPrecios() async {
    _listasPrecios = await _repo.listarListasPrecios();
    state = {...state, 'listas_precios': _listasPrecios};
  }

  Future<void> crearListaPrecio(ListaPrecio lista) async {
    await _repo.crearListaPrecio(lista);
    await cargarListasPrecios();
  }

  Future<void> actualizarListaPrecio(ListaPrecio lista) async {
    await _repo.actualizarListaPrecio(lista);
    await cargarListasPrecios();
  }

  Future<void> eliminarListaPrecio(String id) async {
    await _repo.eliminarListaPrecio(id);
    await cargarListasPrecios();
  }

  // ========== ITEMS DE LISTA DE PRECIOS ==========

  List<ItemListaPrecio> get itemsListaPrecio => _itemsListaPrecio;

  Future<void> cargarItemsListaPrecio(String listaId) async {
    _itemsListaPrecio = await _repo.listarItemsListaPrecio(listaId);
    state = {...state, 'items_lista_$listaId': _itemsListaPrecio};
  }

  Future<void> agregarItemListaPrecio(ItemListaPrecio item) async {
    await _repo.agregarItemListaPrecio(item);
    await cargarItemsListaPrecio(item.listaId);
  }

  Future<void> actualizarItemListaPrecio(ItemListaPrecio item) async {
    await _repo.actualizarItemListaPrecio(item);
    await cargarItemsListaPrecio(item.listaId);
  }

  Future<void> eliminarItemListaPrecio(
    String listaId,
    String varianteId,
  ) async {
    await _repo.eliminarItemListaPrecio(listaId, varianteId);
    await cargarItemsListaPrecio(listaId);
  }
}
