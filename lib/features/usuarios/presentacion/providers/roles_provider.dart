import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:system_inicont/core/supabase/supabase_client.dart';
import 'package:system_inicont/features/usuarios/data/roles_repository.dart';

/// Proveedor del repositorio de roles
final rolesRepositoryProvider = Provider<RolesRepository>((ref) {
  return RolesRepository(ref.watch(supabaseProvider));
});
