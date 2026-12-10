import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:system_inicont/core/supabase/supabase_client.dart';

class AuthRepository {
  final SupabaseClient _db;
  AuthRepository(this._db);

  Future<void> iniciarSesion(String correo, String clave) =>
      _db.auth.signInWithPassword(email: correo, password: clave);

  /// Crea la cuenta. El trigger de la base de datos crea automáticamente la
  /// organización, la licencia de prueba y los roles.
  /// Devuelve true si ya quedó con sesión iniciada; false si primero debe
  /// confirmar el correo.
  Future<bool> registrar({
    required String correo,
    required String clave,
    required String nombre,
    required String negocio,
  }) async {
    final respuesta = await _db.auth.signUp(
      email: correo,
      password: clave,
      data: {'nombre': nombre, 'organizacion': negocio},
    );
    return respuesta.session != null;
  }

  Future<void> recuperarClave(String correo) => _db.auth.resetPasswordForEmail(correo);

  Future<void> cerrarSesion() => _db.auth.signOut();
}

final authRepositoryProvider =
    Provider<AuthRepository>((ref) => AuthRepository(ref.watch(supabaseProvider)));
