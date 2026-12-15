import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:system_inicont/core/supabase/supabase_client.dart';
import 'package:system_inicont/features/productos/data/models/categoria.dart';

class CategoriasRepository {
  final SupabaseClient _db;
  CategoriasRepository(this._db);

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

  Future<List<Categoria>> listarCategorias() async {
    final organizacionId = await _organizacionId();
    final response = await _db
        .from('categorias')
        .select('id, nombre, categoria_padre_id')
        .eq('organizacion_id', organizacionId)
        .order('nombre');
    final List<dynamic> data = response;
    return data.map((e) => Categoria.fromMap(e)).toList();
  }

  Future<Categoria?> obtenerCategoria(String id) async {
    final organizacionId = await _organizacionId();
    final response = await _db
        .from('categorias')
        .select('id, nombre, categoria_padre_id')
        .eq('id', id)
        .eq('organizacion_id', organizacionId)
        .maybeSingle();
    if (response == null) return null;
    return Categoria.fromMap(response);
  }

  Future<void> crearCategoria({
    required String nombre,
    String? categoriaPadreId,
  }) async {
    final organizacionId = await _organizacionId();
    await _db.from('categorias').insert({
      'organizacion_id': organizacionId,
      'nombre': nombre.trim(),
      'categoria_padre_id': _nullableId(categoriaPadreId),
    });
  }

  Future<void> actualizarCategoria({
    required String id,
    required String nombre,
    String? categoriaPadreId,
  }) async {
    final organizacionId = await _organizacionId();
    await _db
        .from('categorias')
        .update({
          'nombre': nombre.trim(),
          'categoria_padre_id': _nullableId(categoriaPadreId),
        })
        .eq('id', id)
        .eq('organizacion_id', organizacionId);
  }

  Future<void> eliminarCategoria(String id) async {
    final organizacionId = await _organizacionId();
    await _db
        .from('categorias')
        .delete()
        .eq('id', id)
        .eq('organizacion_id', organizacionId);
  }

  String? _nullableId(String? value) {
    final id = value?.trim();
    return id == null || id.isEmpty ? null : id;
  }
}

final categoriasRepositoryProvider = Provider<CategoriasRepository>((ref) {
  return CategoriasRepository(ref.watch(supabaseProvider));
});
