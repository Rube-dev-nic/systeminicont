import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:system_inicont/core/router/guards.dart';
import 'package:system_inicont/core/router/rutas.dart';
import 'package:system_inicont/core/supabase/supabase_client.dart';
import 'package:system_inicont/features/auth/presentacion/pages/login_page.dart';
import 'package:system_inicont/features/ventas/presentacion/pages/pos_page.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final db = ref.watch(supabaseProvider);

  return GoRouter(
    initialLocation: Rutas.pos,
    refreshListenable: RefrescarConAuth(db.auth.onAuthStateChange),
    redirect: (context, state) {
      final conSesion = db.auth.currentSession != null;
      final enLogin = state.matchedLocation == Rutas.login;
      if (!conSesion && !enLogin) return Rutas.login;
      if (conSesion && enLogin) return Rutas.pos;
      return null;
    },
    routes: [
      GoRoute(path: Rutas.login, builder: (context, state) => const LoginPage()),
      GoRoute(path: Rutas.pos, builder: (context, state) => const PosPage()),
    ],
  );
});
