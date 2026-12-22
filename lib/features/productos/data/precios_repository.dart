import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:system_inicont/core/supabase/supabase_client.dart';
import 'package:system_inicont/features/productos/data/models/codigo_barras.dart';
import 'package:system_inicont/features/productos/data/models/lista_precio.dart';
import 'package:system_inicont/features/productos/data/models/variante.dart';

class PreciosRepository {
  final SupabaseClient _db;
  PreciosRepository(this._db);

  /// Obtiene el organizacion_id del usuario autenticado
  Future<String> _obtenerOrgId() async {
    final userId = _db.auth.currentUser?.id;
    if (userId == null) throw StateError('Usuario no autenticado');
    final perfil = await _db
        .from('perfiles')
        .select('organizacion_id')
        .eq('id', userId)
        .maybeSingle();
    final organizacionId = perfil?['organizacion_id']?.toString();
    if (organizacionId == null || organizacionId.isEmpty) {
      throw StateError('No se encontró la organización del usuario');
    }
    return organizacionId;
  }

  // ========== VARIANTES ==========

  Future<List<Variante>> listarVariantes(String productoId) async {
    final orgId = await _obtenerOrgId();

    final response = await _db
        .from('variantes')
        .select('*')
        .eq('producto_id', productoId)
        .eq('organizacion_id', orgId)
        .eq('activo', true)
        .order('sku');

    final List<dynamic> data = response;
    return data.map((e) => Variante.fromMap(e)).toList();
  }

  Future<Variante?> obtenerVariante(String id) async {
    final orgId = await _obtenerOrgId();

    final response = await _db
        .from('variantes')
        .select('*')
        .eq('id', id)
        .eq('organizacion_id', orgId)
        .eq('activo', true)
        .maybeSingle();
    if (response == null) return null;
    return Variante.fromMap(response);
  }

  Future<void> crearVariante(Variante variante) async {
    final orgId = await _obtenerOrgId();
    final producto = await _db
        .from('productos')
        .select('id')
        .eq('id', variante.productoId)
        .eq('organizacion_id', orgId)
        .eq('activo', true)
        .maybeSingle();
    if (producto == null) {
      throw StateError('El producto no está activo en tu organización');
    }

    await _db.from('variantes').insert({
      'producto_id': variante.productoId,
      'sku': variante.sku.trim(),
      'talla': variante.talla?.trim(),
      'color': variante.color?.trim(),
      'costo': variante.costo,
      'precio': variante.precio,
      'stock_minimo': variante.stockMinimo,
      'activo': variante.activo,
      'organizacion_id': orgId,
    });
  }

  Future<void> actualizarVariante(Variante variante) async {
    final orgId = await _obtenerOrgId();
    await _db
        .from('variantes')
        .update({
          'sku': variante.sku.trim(),
          'talla': variante.talla?.trim(),
          'color': variante.color?.trim(),
          'costo': variante.costo,
          'precio': variante.precio,
          'stock_minimo': variante.stockMinimo,
          'activo': variante.activo,
        })
        .eq('id', variante.id)
        .eq('organizacion_id', orgId);
  }

  Future<void> eliminarVariante(String id) async {
    final orgId = await _obtenerOrgId();
    await _db
        .from('variantes')
        .update({'activo': false})
        .eq('id', id)
        .eq('organizacion_id', orgId);
  }

  // ========== CÓDIGOS DE BARRAS ==========

  Future<List<CodigoBarras>> listarCodigosBarras(String varianteId) async {
    final orgId = await _obtenerOrgId();

    final response = await _db
        .from('codigos_barras')
        .select('*')
        .eq('variante_id', varianteId)
        .eq('organizacion_id', orgId)
        .order('codigo');

    final List<dynamic> data = response;
    return data.map((e) => CodigoBarras.fromMap(e)).toList();
  }

  Future<void> crearCodigoBarras(CodigoBarras codigo) async {
    final orgId = await _obtenerOrgId();
    final valor = codigo.codigo.trim();
    if (valor.isEmpty) throw StateError('El código de barras es obligatorio');
    final variante = await _db
        .from('variantes')
        .select('id')
        .eq('id', codigo.varianteId)
        .eq('organizacion_id', orgId)
        .eq('activo', true)
        .maybeSingle();
    if (variante == null) {
      throw StateError('La variante no está activa en tu organización');
    }

    await _db.from('codigos_barras').insert({
      'variante_id': codigo.varianteId,
      'codigo': valor,
      'organizacion_id': orgId,
    });
  }

  Future<void> eliminarCodigoBarras(String id) async {
    final orgId = await _obtenerOrgId();
    await _db
        .from('codigos_barras')
        .delete()
        .eq('id', id)
        .eq('organizacion_id', orgId);
  }

  // ========== LISTAS DE PRECIOS ==========

  Future<List<ListaPrecio>> listarListasPrecios() async {
    final orgId = await _obtenerOrgId();

    final response = await _db
        .from('listas_precios')
        .select('*')
        .eq('organizacion_id', orgId)
        .order('nombre');

    final List<dynamic> data = response;
    return data.map((e) => ListaPrecio.fromMap(e)).toList();
  }

  Future<List<ItemListaPrecio>> listarItemsListaPrecio(String listaId) async {
    final orgId = await _obtenerOrgId();

    final response = await _db
        .from('lista_precio_items')
        .select(
          'lista_id,variante_id,precio,'
          'variantes!inner(sku,talla,color,activo,precio,productos!inner(nombre))',
        )
        .eq('lista_id', listaId)
        .eq('organizacion_id', orgId);

    final List<dynamic> data = response;
    return data.map((e) => ItemListaPrecio.fromMap(e)).toList();
  }

  Future<void> crearListaPrecio(ListaPrecio lista) async {
    final orgId = await _obtenerOrgId();
    final nombre = lista.nombre.trim();
    if (nombre.isEmpty) throw StateError('El nombre es obligatorio');
    await _db.from('listas_precios').insert({
      'nombre': nombre,
      'organizacion_id': orgId,
    });
  }

  Future<void> actualizarListaPrecio(ListaPrecio lista) async {
    final orgId = await _obtenerOrgId();
    final nombre = lista.nombre.trim();
    if (nombre.isEmpty) throw StateError('El nombre es obligatorio');
    await _db
        .from('listas_precios')
        .update({'nombre': nombre})
        .eq('id', lista.id)
        .eq('organizacion_id', orgId);
  }

  Future<void> eliminarListaPrecio(String id) async {
    final orgId = await _obtenerOrgId();
    await _db
        .from('listas_precios')
        .delete()
        .eq('id', id)
        .eq('organizacion_id', orgId);
  }

  Future<void> agregarItemListaPrecio(ItemListaPrecio item) async {
    final orgId = await _obtenerOrgId();
    if (!item.precio.isFinite || item.precio < 0) {
      throw StateError('El precio debe ser válido y no negativo');
    }
    final lista = await _db
        .from('listas_precios')
        .select('id')
        .eq('id', item.listaId)
        .eq('organizacion_id', orgId)
        .maybeSingle();
    if (lista == null) {
      throw StateError('La lista de precios no pertenece a tu organización');
    }
    final variante = await _db
        .from('variantes')
        .select('id')
        .eq('id', item.varianteId)
        .eq('organizacion_id', orgId)
        .eq('activo', true)
        .maybeSingle();
    if (variante == null) {
      throw StateError('La variante no está activa en tu organización');
    }
    await _db.from('lista_precio_items').insert({
      'lista_id': item.listaId,
      'variante_id': item.varianteId,
      'precio': item.precio,
      'organizacion_id': orgId,
    });
  }

  Future<void> actualizarItemListaPrecio(ItemListaPrecio item) async {
    final orgId = await _obtenerOrgId();
    if (!item.precio.isFinite || item.precio < 0) {
      throw StateError('El precio debe ser válido y no negativo');
    }

    final lista = await _db
        .from('listas_precios')
        .select('id')
        .eq('id', item.listaId)
        .eq('organizacion_id', orgId)
        .maybeSingle();
    if (lista == null) {
      throw StateError('La lista de precios no pertenece a tu organización');
    }
    final variante = await _db
        .from('variantes')
        .select('id')
        .eq('id', item.varianteId)
        .eq('organizacion_id', orgId)
        .maybeSingle();
    if (variante == null) {
      throw StateError('La variante no pertenece a tu organización');
    }

    final actualizados = await _db
        .from('lista_precio_items')
        .update({'precio': item.precio})
        .eq('lista_id', item.listaId)
        .eq('variante_id', item.varianteId)
        .eq('organizacion_id', orgId)
        .select('variante_id');
    if (actualizados.isEmpty) {
      throw StateError(
        'No se pudo actualizar el precio. Verifica los permisos de Productos.',
      );
    }
  }

  Future<void> eliminarItemListaPrecio(
    String listaId,
    String varianteId,
  ) async {
    final orgId = await _obtenerOrgId();
    final eliminados = await _db
        .from('lista_precio_items')
        .delete()
        .eq('lista_id', listaId)
        .eq('variante_id', varianteId)
        .eq('organizacion_id', orgId)
        .select('variante_id');
    if (eliminados.isEmpty) {
      throw StateError(
        'No se pudo quitar la variante. Verifica los permisos de Productos.',
      );
    }
  }
}

final preciosRepositoryProvider = Provider<PreciosRepository>((ref) {
  return PreciosRepository(ref.watch(supabaseProvider));
});
