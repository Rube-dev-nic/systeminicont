import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:system_inicont/core/supabase/supabase_client.dart';
import 'package:system_inicont/features/inventario/data/models/existencia_inventario.dart';

class InventarioRepository {
  final SupabaseClient _db;
  InventarioRepository(this._db);

  Future<List<ExistenciaInventario>> listarExistencias() async {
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

    final rows = await _db
        .from('stock')
        .select(
          'variante_id, bodega_id, cantidad, '
          'variantes(sku, activo, productos(nombre, activo, categoria_id, categorias(nombre))), '
          'bodegas(nombre)',
        )
        .eq('organizacion_id', organizacionId)
        .order('variante_id')
        .order('bodega_id');

    final movimientos = <String, _ResumenMovimientos>{};
    final stockRows = (rows as List<dynamic>).where((raw) {
      final row = Map<String, dynamic>.from(raw as Map);
      final variante = row['variantes'];
      final producto = variante is Map ? variante['productos'] : null;
      return variante is Map &&
          producto is Map &&
          variante['activo'] != false &&
          producto['activo'] != false;
    }).toList();
    if (stockRows.isNotEmpty) {
      final varianteIds = <String>{};
      final bodegaIds = <String>{};
      for (final raw in stockRows) {
        final row = Map<String, dynamic>.from(raw as Map);
        varianteIds.add(row['variante_id'].toString());
        bodegaIds.add(row['bodega_id'].toString());
      }

      const pageSize = 1000;
      var offset = 0;
      while (true) {
        final page = await _db
            .from('movimientos_inventario')
            .select('variante_id, bodega_id, cantidad, fecha')
            .eq('organizacion_id', organizacionId)
            .inFilter('variante_id', varianteIds.toList())
            .inFilter('bodega_id', bodegaIds.toList())
            .order('id')
            .range(offset, offset + pageSize - 1);

        for (final raw in page as List<dynamic>) {
          final row = Map<String, dynamic>.from(raw as Map);
          final key = _clave(
            row['variante_id'].toString(),
            row['bodega_id'].toString(),
          );
          final resumen = movimientos.putIfAbsent(key, _ResumenMovimientos.new);
          resumen.cantidad++;

          final cantidad = _numero(row['cantidad']);
          final fecha = DateTime.tryParse(row['fecha']?.toString() ?? '');
          if (cantidad > 0 &&
              fecha != null &&
              (resumen.ultimaEntrada == null ||
                  fecha.isAfter(resumen.ultimaEntrada!))) {
            resumen.ultimaEntrada = fecha;
          }
        }

        if (page.length < pageSize) break;
        offset += pageSize;
      }
    }

    return stockRows.map((raw) {
      final row = Map<String, dynamic>.from(raw as Map);
      final key = _clave(
        row['variante_id'].toString(),
        row['bodega_id'].toString(),
      );
      final resumen = movimientos[key];
      return ExistenciaInventario.fromMap(
        row,
        movimientos: resumen?.cantidad ?? 0,
        ultimaEntrada: resumen?.ultimaEntrada,
      );
    }).toList();
  }

  static String _clave(String varianteId, String bodegaId) =>
      '$varianteId::$bodegaId';

  static double _numero(dynamic valor) {
    if (valor is num) return valor.toDouble();
    return double.parse(valor.toString());
  }
}

class _ResumenMovimientos {
  int cantidad = 0;
  DateTime? ultimaEntrada;
}

final inventarioRepositoryProvider = Provider<InventarioRepository>((ref) {
  return InventarioRepository(ref.watch(supabaseProvider));
});
