import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:system_inicont/core/supabase/supabase_client.dart';
import 'package:system_inicont/features/ventas/data/models/articulo_venta.dart';

class VentasRepository {
  final SupabaseClient _db;
  VentasRepository(this._db);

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

  Future<List<ArticuloVenta>> listarCatalogo() async {
    final organizacionId = await _organizacionId();
    final filasProductos = await _db
        .from('productos')
        .select('id,nombre')
        .eq('organizacion_id', organizacionId)
        .eq('activo', true)
        .order('nombre');
    if (filasProductos.isEmpty) return [];

    final productos = {
      for (final fila in filasProductos)
        fila['id'].toString(): fila['nombre'].toString(),
    };
    final filasVariantes = await _db
        .from('variantes')
        .select('id,producto_id,sku,talla,color,precio')
        .eq('organizacion_id', organizacionId)
        .eq('activo', true)
        .inFilter('producto_id', productos.keys.toList())
        .order('sku');
    if (filasVariantes.isEmpty) return [];

    final varianteIds = filasVariantes
        .map((fila) => fila['id'].toString())
        .toList();
    final codigosPorVariante = <String, List<String>>{};
    final filasCodigos = await _db
        .from('codigos_barras')
        .select('variante_id,codigo')
        .eq('organizacion_id', organizacionId)
        .inFilter('variante_id', varianteIds)
        .order('codigo');
    for (final fila in filasCodigos) {
      codigosPorVariante
          .putIfAbsent(fila['variante_id'].toString(), () => [])
          .add(fila['codigo'].toString());
    }

    final existenciasPorVariante = <String, double>{};
    final filasStock = await _db
        .from('stock')
        .select('variante_id,cantidad')
        .eq('organizacion_id', organizacionId)
        .inFilter('variante_id', varianteIds);
    for (final fila in filasStock) {
      final varianteId = fila['variante_id'].toString();
      final cantidad = _numero(fila['cantidad']);
      existenciasPorVariante.update(
        varianteId,
        (actual) => actual + cantidad,
        ifAbsent: () => cantidad,
      );
    }

    return filasVariantes.map((fila) {
      final varianteId = fila['id'].toString();
      final productoId = fila['producto_id'].toString();
      return ArticuloVenta(
        productoId: productoId,
        varianteId: varianteId,
        nombre: productos[productoId] ?? 'Producto',
        sku: fila['sku'].toString(),
        talla: fila['talla']?.toString(),
        color: fila['color']?.toString(),
        codigosBarras: codigosPorVariante[varianteId] ?? const [],
        precioBase: _numero(fila['precio']),
        existencias: existenciasPorVariante[varianteId] ?? 0,
      );
    }).toList();
  }

  double _numero(dynamic valor) {
    if (valor is num) return valor.toDouble();
    return double.tryParse(valor?.toString() ?? '') ?? 0;
  }
}

final ventasRepositoryProvider = Provider<VentasRepository>((ref) {
  return VentasRepository(ref.watch(supabaseProvider));
});
