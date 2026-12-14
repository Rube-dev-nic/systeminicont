import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:system_inicont/core/supabase/supabase_client.dart';
import 'package:system_inicont/features/productos/data/models/proveedor.dart';

class ProveedoresRepository {
  final SupabaseClient _db;
  ProveedoresRepository(this._db);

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

  Future<List<Proveedor>> listarProveedores() async {
    final organizacionId = await _organizacionId();
    final response = await _db
        .from('proveedores')
        .select('id, nombre, telefono, correo')
        .eq('organizacion_id', organizacionId)
        .order('nombre');
    final List<dynamic> data = response;
    return data.map((e) => Proveedor.fromMap(e)).toList();
  }

  Future<Proveedor?> obtenerProveedor(String id) async {
    final organizacionId = await _organizacionId();
    final response = await _db
        .from('proveedores')
        .select('id, nombre, telefono, correo')
        .eq('id', id)
        .eq('organizacion_id', organizacionId)
        .maybeSingle();
    if (response == null) return null;
    return Proveedor.fromMap(response);
  }

  Future<void> crearProveedor({
    required String nombre,
    String? telefono,
    String? correo,
  }) async {
    final organizacionId = await _organizacionId();
    await _db.from('proveedores').insert({
      'organizacion_id': organizacionId,
      'nombre': nombre.trim(),
      'telefono': _nullableText(telefono),
      'correo': _nullableText(correo),
    });
  }

  Future<void> actualizarProveedor({
    required String id,
    required String nombre,
    String? telefono,
    String? correo,
  }) async {
    final organizacionId = await _organizacionId();
    await _db
        .from('proveedores')
        .update({
          'nombre': nombre.trim(),
          'telefono': _nullableText(telefono),
          'correo': _nullableText(correo),
        })
        .eq('id', id)
        .eq('organizacion_id', organizacionId);
  }

  Future<void> eliminarProveedor(String id) async {
    final organizacionId = await _organizacionId();
    await _db
        .from('proveedores')
        .delete()
        .eq('id', id)
        .eq('organizacion_id', organizacionId);
  }

  String? _nullableText(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}

final proveedoresRepositoryProvider = Provider<ProveedoresRepository>((ref) {
  return ProveedoresRepository(ref.watch(supabaseProvider));
});
