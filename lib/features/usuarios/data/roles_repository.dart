import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:system_inicont/core/supabase/supabase_client.dart';
import 'package:system_inicont/features/usuarios/data/models/permiso.dart';
import 'package:system_inicont/features/usuarios/data/models/rol.dart';

/// Repositorio para gestión de roles y permisos.
class RolesRepository {
  final SupabaseClient _db;
  RolesRepository(this._db);

  /// Obtiene todos los roles de la organización del usuario autenticado.
  Future<List<Rol>> listarRoles() async {
    final userId = _db.auth.currentUser?.id;
    if (userId == null) return [];

    final perfil = await _db
        .from('perfiles')
        .select('organizacion_id')
        .eq('id', userId)
        .maybeSingle();

    if (perfil == null) return [];
    final orgId = perfil['organizacion_id'];

    final response = await _db
        .from('roles')
        .select('id, nombre, descripcion')
        .eq('organizacion_id', orgId)
        .order('nombre');

    final List<dynamic> data = response;
    return data.map((row) => Rol.fromMap(row)).toList();
  }

  /// Crea un nuevo rol en la organización.
  Future<String> crearRol({required String nombre, String? descripcion}) async {
    final userId = _db.auth.currentUser?.id;
    if (userId == null) throw Exception('Usuario no autenticado');

    final perfil = await _db
        .from('perfiles')
        .select('organizacion_id')
        .eq('id', userId)
        .maybeSingle();

    if (perfil == null) throw Exception('No se encontró organización');
    final orgId = perfil['organizacion_id'];

    final response = await _db
        .from('roles')
        .insert({
          'organizacion_id': orgId,
          'nombre': nombre,
          'descripcion': descripcion,
        })
        .select('id')
        .single();

    return response['id'] ?? '';
  }

  /// Obtiene todos los permisos del catálogo global.
  Future<List<Permiso>> listarPermisos() async {
    final response = await _db
        .from('permisos')
        .select('id, modulo, accion')
        .order('modulo');

    final List<dynamic> data = response;
    return data.map((row) => Permiso.fromMap(row)).toList();
  }

  /// Obtiene los permisos asignados a un rol.
  Future<List<String>> listarPermisosDeRol(String rolId) async {
    final response = await _db
        .from('rol_permisos')
        .select('permiso_id, permisos (modulo, accion)')
        .eq('rol_id', rolId);

    final List<dynamic> data = response;
    return data
        .map((row) {
          final permiso = row['permisos'] as Map?;
          if (permiso == null) return null;
          return '${permiso['modulo']} - ${permiso['accion']}';
        })
        .whereType<String>()
        .toList();
  }

  /// Asigna permisos a un rol.
  Future<void> asignarPermisosARol({
    required String rolId,
    required List<String> permisoIds,
  }) async {
    // Eliminar permisos actuales del rol
    await _db.from('rol_permisos').delete().eq('rol_id', rolId);

    // Obtener organización del rol
    final rol = await _db
        .from('roles')
        .select('organizacion_id')
        .eq('id', rolId)
        .maybeSingle();

    if (rol == null) throw Exception('Rol no encontrado');
    final orgId = rol['organizacion_id'];

    // Insertar nuevos permisos
    for (final permisoId in permisoIds) {
      await _db.from('rol_permisos').insert({
        'organizacion_id': orgId,
        'rol_id': rolId,
        'permiso_id': permisoId,
      });
    }
  }

  /// Elimina un rol (solo si no tiene usuarios asignados).
  Future<void> eliminarRol(String rolId) async {
    // Verificar si hay usuarios con este rol
    final usuariosConRol = await _db
        .from('usuario_roles')
        .select('id')
        .eq('rol_id', rolId)
        .maybeSingle();

    if (usuariosConRol != null) {
      throw Exception('No se puede eliminar: hay usuarios con este rol');
    }

    // Eliminar permisos del rol
    await _db.from('rol_permisos').delete().eq('rol_id', rolId);

    // Eliminar rol
    await _db.from('roles').delete().eq('id', rolId);
  }
}

final rolesRepositoryProvider = Provider<RolesRepository>((ref) {
  return RolesRepository(ref.watch(supabaseProvider));
});
