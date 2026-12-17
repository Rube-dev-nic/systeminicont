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
          'variantes(sku, stock_minimo, productos(nombre)), bodegas(nombre)',
        )
        .eq('organizacion_id', organizacionId)
        .order('variante_id')
        .order('bodega_id');
    return (rows as List)
        .map(
          (row) => ExistenciaInventario.fromMap(
            Map<String, dynamic>.from(row as Map),
          ),
        )
        .toList();
  }
}

final inventarioRepositoryProvider = Provider<InventarioRepository>((ref) {
  return InventarioRepository(ref.watch(supabaseProvider));
});
