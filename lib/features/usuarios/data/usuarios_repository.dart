import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:system_inicont/core/supabase/supabase_client.dart';
import 'package:system_inicont/features/usuarios/data/models/usuario.dart';

/// Repositorio para gestión de usuarios dentro de una organización.
class UsuariosRepository {
  final SupabaseClient _db;
  UsuariosRepository(this._db);

  /// Obtiene todos los usuarios de la organización del usuario autenticado.
  Future<List<Usuario>> listarUsuarios() async {
    final userId = _db.auth.currentUser?.id;
    if (userId == null) return [];

    // Obtener organización del usuario actual
    final perfil = await _db
        .from('perfiles')
        .select('organizacion_id')
        .eq('id', userId)
        .maybeSingle();

    if (perfil == null) return [];
    final orgId = perfil['organizacion_id'];

    // Obtener perfiles de la organización con su rol
    final response = await _db
        .from('perfiles')
        .select('''
          id,
          nombre,
          telefono,
          activo,
          creado_en,
          usuario_roles (
            id,
            rol_id,
            roles (nombre)
          )
        ''')
        .eq('organizacion_id', orgId)
        .order('nombre');

    final List<dynamic> data = response;
    return data.map((row) {
      final rolNombre = _obtenerRolNombre(row['usuario_roles']);

      return Usuario(
        id: row['id'] ?? '',
        nombre: row['nombre'] ?? '',
        correo: '', // auth.users no se expone directamente aquí, usamos nombre
        telefono: row['telefono'],
        rolNombre: rolNombre,
        activo: row['activo'] ?? true,
        creadoEn: _parsearFecha(row['creado_en']),
      );
    }).toList();
  }

  /// Obtiene los detalles de un usuario específico.
  Future<Usuario?> obtenerUsuario(String usuarioId) async {
    final response = await _db
        .from('perfiles')
        .select('''
          id,
          nombre,
          telefono,
          activo,
          creado_en,
          organizacion_id,
          usuario_roles (
            id,
            rol_id,
            roles (nombre)
          )
        ''')
        .eq('id', usuarioId)
        .maybeSingle();

    if (response == null) return null;

    final rolNombre = _obtenerRolNombre(response['usuario_roles']);

    return Usuario(
      id: response['id'] ?? '',
      nombre: response['nombre'] ?? '',
      correo: '',
      telefono: response['telefono'],
      rolNombre: rolNombre,
      activo: response['activo'] ?? true,
      creadoEn: _parsearFecha(response['creado_en']),
    );
  }

  /// Crea un nuevo usuario en la organización y le asigna un rol.
  Future<void> crearUsuario({
    required String nombre,
    required String correo,
    required String clave,
    required String rolId,
    String? sucursalId,
    String? telefono,
  }) async {
    final userId = _db.auth.currentUser?.id;
    if (userId == null) throw Exception('Usuario no autenticado');
    final sesionAdmin = _db.auth.currentSession;
    if (sesionAdmin == null) throw Exception('Sesión administrativa no válida');

    // Obtener organización del admin
    final perfil = await _db
        .from('perfiles')
        .select('organizacion_id')
        .eq('id', userId)
        .maybeSingle();

    if (perfil == null) throw Exception('No se encontró organización');
    final orgId = perfil['organizacion_id'];
    if (orgId == null) throw Exception('Organización no válida');

    // Crear el usuario en Auth sin dejar que cambie la sesión administrativa.
    AuthResponse authResponse;
    try {
      authResponse = await _db.auth.signUp(
        email: correo,
        password: clave,
        data: {'nombre': nombre},
      );
    } finally {
      await _restaurarSesionAdmin(sesionAdmin);
    }

    if (authResponse.user == null) {
      throw Exception('No se pudo crear el usuario en Supabase Auth');
    }

    final nuevoUsuarioId = authResponse.user!.id;

    // 2. Crear perfil en tabla perfiles
    await _db.from('perfiles').insert({
      'id': nuevoUsuarioId,
      'organizacion_id': orgId,
      'nombre': nombre,
      'telefono': telefono,
      'activo': true,
    });

    // 3. Asignar rol al usuario
    await _db.from('usuario_roles').insert({
      'usuario_id': nuevoUsuarioId,
      'rol_id': rolId,
      'sucursal_id': sucursalId,
      'organizacion_id': orgId,
    });
  }

  /// Cambia el rol de un usuario.
  Future<void> cambiarRol(
    String usuarioId,
    String rolId, {
    String? sucursalId,
  }) async {
    // Eliminar roles actuales del usuario
    await _db.from('usuario_roles').delete().eq('usuario_id', usuarioId);

    // Asignar nuevo rol
    final perfil = await _db
        .from('perfiles')
        .select('organizacion_id')
        .eq('id', usuarioId)
        .maybeSingle();

    if (perfil == null) throw Exception('Usuario no encontrado');
    final orgId = perfil['organizacion_id'];

    await _db.from('usuario_roles').insert({
      'usuario_id': usuarioId,
      'rol_id': rolId,
      'sucursal_id': sucursalId,
      'organizacion_id': orgId,
    });
  }

  /// Actualiza los datos básicos y el rol de un usuario existente.
  Future<void> actualizarUsuario({
    required String usuarioId,
    required String nombre,
    required String rolId,
    String? telefono,
    String? sucursalId,
  }) async {
    await _db
        .from('perfiles')
        .update({'nombre': nombre, 'telefono': telefono})
        .eq('id', usuarioId);

    await cambiarRol(usuarioId, rolId, sucursalId: sucursalId);
  }

  /// Activa o desactiva un usuario.
  Future<void> cambiarEstado(String usuarioId, bool activo) async {
    await _db.from('perfiles').update({'activo': activo}).eq('id', usuarioId);
  }

  /// Elimina un usuario (desactiva en lugar de borrar para mantener auditoría).
  Future<void> desactivarUsuario(String usuarioId) async {
    await cambiarEstado(usuarioId, false);
  }

  Future<void> _restaurarSesionAdmin(Session sesionAdmin) async {
    if (_db.auth.currentSession?.accessToken == sesionAdmin.accessToken) return;
    await _db.auth.setSession(
      sesionAdmin.refreshToken ?? '',
      accessToken: sesionAdmin.accessToken,
    );
  }

  String _obtenerRolNombre(dynamic usuarioRoles) {
    if (usuarioRoles is! List || usuarioRoles.isEmpty) return 'Sin rol';

    final usuarioRol = usuarioRoles.first;
    if (usuarioRol is! Map) return 'Sin rol';

    final rol = usuarioRol['roles'];
    if (rol is Map && rol['nombre'] != null) {
      return rol['nombre'].toString();
    }
    return 'Sin rol';
  }

  DateTime _parsearFecha(dynamic valor) {
    if (valor is String) {
      return DateTime.tryParse(valor) ?? DateTime.now();
    }
    return DateTime.now();
  }
}

final usuariosRepositoryProvider = Provider<UsuariosRepository>((ref) {
  return UsuariosRepository(ref.watch(supabaseProvider));
});
