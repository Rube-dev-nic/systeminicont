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
    final correoResponse = await _db.functions.invoke(
      'crear-usuario',
      body: {'accion': 'obtener', 'usuarioId': usuarioId},
    );
    final correoData = correoResponse.data;
    final correo = correoData is Map ? correoData['correo'] : null;

    return Usuario(
      id: response['id'] ?? '',
      nombre: response['nombre'] ?? '',
      correo: correo is String ? correo : '',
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
    final response = await _db.functions.invoke(
      'crear-usuario',
      body: {
        'nombre': nombre,
        'correo': correo,
        'clave': clave,
        'rolId': rolId,
        'sucursalId': sucursalId,
        'telefono': telefono,
      },
    );

    final data = response.data;
    final userId = data is Map ? data['userId'] : null;
    if (response.status != 201 || userId is! String || userId.isEmpty) {
      throw StateError(
        'La función crear-usuario respondió, pero no confirmó la creación. '
        'Verifica que esté desplegado el código completo de la función.',
      );
    }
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
    required String correo,
    required String rolId,
    String? telefono,
    String? sucursalId,
  }) async {
    final response = await _db.functions.invoke(
      'crear-usuario',
      body: {
        'accion': 'actualizar',
        'usuarioId': usuarioId,
        'nombre': nombre,
        'correo': correo,
        'rolId': rolId,
        'telefono': telefono,
        'sucursalId': sucursalId,
      },
    );
    if (response.status != 200) {
      throw StateError('La función no confirmó la actualización del usuario');
    }
  }

  /// Activa o desactiva un usuario.
  Future<void> cambiarEstado(String usuarioId, bool activo) async {
    await _db.from('perfiles').update({'activo': activo}).eq('id', usuarioId);
  }

  /// Elimina un usuario (desactiva en lugar de borrar para mantener auditoría).
  Future<void> desactivarUsuario(String usuarioId) async {
    await cambiarEstado(usuarioId, false);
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
