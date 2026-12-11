import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:system_inicont/core/supabase/supabase_client.dart';
import 'package:system_inicont/features/usuarios/data/usuarios_repository.dart';

/// Proveedor del repositorio de usuarios
final usuariosRepositoryProvider = Provider<UsuariosRepository>((ref) {
  return UsuariosRepository(ref.watch(supabaseProvider));
});
