import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:system_inicont/core/supabase/supabase_client.dart';

class AuthRepository {
  final SupabaseClient _db;
  AuthRepository(this._db);

  Future<void> iniciarSesion(String correo, String clave) =>
      _db.auth.signInWithPassword(email: correo, password: clave);

  Future<void> cerrarSesion() => _db.auth.signOut();
}

final authRepositoryProvider =
    Provider<AuthRepository>((ref) => AuthRepository(ref.watch(supabaseProvider)));
