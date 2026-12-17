import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:system_inicont/core/supabase/supabase_client.dart';
import 'package:system_inicont/features/inventario/data/models/movimiento_inventario.dart';

class KardexRepository {
  final SupabaseClient _db;
  KardexRepository(this._db);

  Future<List<MovimientoInventario>> listar({int limite = 200}) async {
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
        .from('movimientos_inventario')
        .select(
          'id, variante_id, bodega_id, tipo, cantidad, saldo_resultante, '
          'costo_unitario, referencia_tipo, fecha, '
          'variantes(sku, productos(nombre)), bodegas(nombre)',
        )
        .eq('organizacion_id', organizacionId)
        .order('fecha', ascending: false)
        .order('id', ascending: false)
        .limit(limite);
    return (rows as List)
        .map(
          (row) => MovimientoInventario.fromMap(
            Map<String, dynamic>.from(row as Map),
          ),
        )
        .toList();
  }
}

final kardexRepositoryProvider = Provider<KardexRepository>((ref) {
  return KardexRepository(ref.watch(supabaseProvider));
});
