import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:system_inicont/core/supabase/supabase_client.dart';

/// Repositorio del sistema (lógica de base de datos)
class SistemaRepository {
  final SupabaseClient _db;
  SistemaRepository(this._db);

  /// Verifica si el negocio ya tiene sucursal configurada
  Future<bool> negocioConfigurado() async {
    final userId = _db.auth.currentUser?.id;
    if (userId == null) return false;

    final perfil = await _db
        .from('perfiles')
        .select('organizacion_id')
        .eq('id', userId)
        .maybeSingle();

    if (perfil == null) return false;

    final orgId = perfil['organizacion_id'];

    final filas = await _db
        .from('sucursales')
        .select('id')
        .eq('organizacion_id', orgId)
        .limit(1);

    return filas.isNotEmpty;
  }

  /// Crea sucursal, bodega y caja directamente desde Flutter.
  Future<void> crearNegocioInicial({
    required String sucursal,
    required String bodega,
    required String caja,
  }) async {
    final userId = _db.auth.currentUser?.id;
    if (userId == null) {
      throw Exception('Usuario no autenticado');
    }

    final perfil = await _db
        .from('perfiles')
        .select('organizacion_id')
        .eq('id', userId)
        .maybeSingle();

    if (perfil == null) {
      throw Exception('Perfil no encontrado');
    }

    final orgId = perfil['organizacion_id'];

    // 1. Sucursal
    final s = await _db
        .from('sucursales')
        .insert({'organizacion_id': orgId, 'nombre': sucursal.trim()})
        .select('id')
        .single();
    final sucursalId = s['id'];

    // 2. Bodega
    await _db
        .from('bodegas')
        .insert({
          'organizacion_id': orgId,
          'sucursal_id': sucursalId,
          'nombre': bodega.trim(),
        });

    // 3. Caja
    await _db
        .from('cajas')
        .insert({
          'organizacion_id': orgId,
          'sucursal_id': sucursalId,
          'nombre': caja.trim(),
        });
  }
}

/// Proveedor del repositorio
final sistemaRepositoryProvider =
    Provider<SistemaRepository>((ref) {
      return SistemaRepository(ref.watch(supabaseProvider));
    });

/// Provider simple para saber si ya está configurado (usado por PuertaNegocio)
final negocioConfiguradoProvider = FutureProvider<bool>((ref) async {
  final repo = ref.read(sistemaRepositoryProvider);
  return repo.negocioConfigurado();
});
