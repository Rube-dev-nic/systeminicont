import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:system_inicont/core/supabase/supabase_client.dart';
import 'package:system_inicont/features/inventario/data/models/compra.dart';
import 'package:system_inicont/features/inventario/data/models/compra_detalle.dart';

class ComprasRepository {
  final SupabaseClient _db;
  ComprasRepository(this._db);

  Future<String> _organizacionId() async {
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

  Future<List<Compra>> listarCompras() async {
    final organizacionId = await _organizacionId();
    final rows = await _db
        .from('compras')
        .select(
          'id, proveedor_id, bodega_id, usuario_id, metodo_pago, total, fecha, '
          'proveedores(nombre), bodegas(nombre)',
        )
        .eq('organizacion_id', organizacionId)
        .order('fecha', ascending: false)
        .limit(100);

    final compraRows = rows as List<dynamic>;
    final nombresUsuarios = await _nombresUsuarios(
      organizacionId,
      compraRows
          .map((row) => (row as Map)['usuario_id']?.toString())
          .whereType<String>()
          .toSet()
          .toList(),
    );
    return compraRows.map((row) {
      final data = Map<String, dynamic>.from(row as Map);
      return Compra.fromMap(
        data,
        usuarioNombre: nombresUsuarios[data['usuario_id']?.toString()],
      );
    }).toList();
  }

  Future<Compra?> obtenerCompra(String id) async {
    final organizacionId = await _organizacionId();
    final row = await _db
        .from('compras')
        .select(
          'id, proveedor_id, bodega_id, usuario_id, metodo_pago, total, fecha, '
          'proveedores(nombre), bodegas(nombre)',
        )
        .eq('id', id)
        .eq('organizacion_id', organizacionId)
        .maybeSingle();
    if (row == null) return null;
    final data = Map<String, dynamic>.from(row);
    final nombresUsuarios = await _nombresUsuarios(organizacionId, [
      if (data['usuario_id'] != null) data['usuario_id'].toString(),
    ]);
    return Compra.fromMap(
      data,
      usuarioNombre: nombresUsuarios[data['usuario_id']?.toString()],
    );
  }

  Future<Map<String, String>> _nombresUsuarios(
    String organizacionId,
    List<String> usuarioIds,
  ) async {
    if (usuarioIds.isEmpty) return {};
    final rows = await _db
        .from('perfiles')
        .select('id, nombre')
        .eq('organizacion_id', organizacionId)
        .inFilter('id', usuarioIds);
    return {
      for (final row in rows as List<dynamic>)
        row['id'].toString(): row['nombre']?.toString() ?? 'Usuario',
    };
  }

  Future<List<CompraDetalle>> listarDetallesCompra(String compraId) async {
    final organizacionId = await _organizacionId();
    final rows = await _db
        .from('compra_detalle')
        .select(
          'variante_id, cantidad, costo_unitario, '
          'variantes(sku, productos(nombre))',
        )
        .eq('compra_id', compraId)
        .eq('organizacion_id', organizacionId);
    return (rows as List)
        .map(
          (row) => CompraDetalle.fromMap(Map<String, dynamic>.from(row as Map)),
        )
        .toList();
  }

  Future<List<VarianteCompra>> listarVariantes() async {
    final organizacionId = await _organizacionId();
    final rows = await _db
        .from('variantes')
        .select('id, sku, costo, productos(nombre)')
        .eq('organizacion_id', organizacionId)
        .eq('activo', true)
        .order('sku');
    return (rows as List)
        .map(
          (row) =>
              VarianteCompra.fromMap(Map<String, dynamic>.from(row as Map)),
        )
        .toList();
  }

  Future<void> registrarCompra({
    required String bodegaId,
    String? proveedorId,
    required List<CompraDetalle> detalles,
    required String metodoPago,
  }) async {
    if (detalles.isEmpty) {
      throw StateError('Agrega al menos un producto a la compra');
    }

    await _db.rpc(
      'registrar_compra_con_metodo',
      params: {
        'p_proveedor_id': proveedorId,
        'p_bodega_id': bodegaId,
        'p_detalles': detalles.map((detalle) => detalle.toRpcMap()).toList(),
        'p_metodo_pago': metodoPago,
      },
    );
  }

  Future<void> actualizarCompra({
    required String compraId,
    required String bodegaId,
    String? proveedorId,
    required List<CompraDetalle> detalles,
    required String metodoPago,
  }) async {
    if (detalles.isEmpty) {
      throw StateError('Agrega al menos un producto a la compra');
    }

    await _db.rpc(
      'actualizar_compra_con_metodo',
      params: {
        'p_compra_id': compraId,
        'p_proveedor_id': proveedorId,
        'p_bodega_id': bodegaId,
        'p_detalles': detalles.map((detalle) => detalle.toRpcMap()).toList(),
        'p_metodo_pago': metodoPago,
      },
    );
  }

  Future<void> anularCompra(String compraId) async {
    await _db.rpc('anular_compra', params: {'p_compra_id': compraId});
  }
}

final comprasRepositoryProvider = Provider<ComprasRepository>((ref) {
  return ComprasRepository(ref.watch(supabaseProvider));
});
