import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:system_inicont/core/router/guards.dart';
import 'package:system_inicont/core/router/rutas.dart';
import 'package:system_inicont/core/supabase/supabase_client.dart';
import 'package:system_inicont/features/auth/presentacion/pages/login_page.dart';
import 'package:system_inicont/features/auth/presentacion/pages/registro_page.dart';
import 'package:system_inicont/features/sistema/presentacion/pages/onboarding_page.dart';
import 'package:system_inicont/features/sistema/widgets/puerta_negocio.dart';
import 'package:system_inicont/features/usuarios/presentacion/pages/matriz_permisos_page.dart';
import 'package:system_inicont/features/usuarios/presentacion/pages/roles_page.dart';
import 'package:system_inicont/features/usuarios/presentacion/pages/usuario_form_page.dart';
import 'package:system_inicont/features/usuarios/presentacion/pages/usuarios_page.dart';
import 'package:system_inicont/features/ventas/presentacion/pages/pos_page.dart';
import 'package:system_inicont/features/productos/presentacion/pages/categorias_page.dart';
import 'package:system_inicont/features/productos/presentacion/pages/categoria_form_page.dart';
import 'package:system_inicont/features/productos/presentacion/pages/proveedores_page.dart';
import 'package:system_inicont/features/productos/presentacion/pages/proveedor_form_page.dart';
import 'package:system_inicont/features/productos/presentacion/pages/productos_page.dart';
import 'package:system_inicont/features/productos/presentacion/pages/producto_form_page.dart';
import 'package:system_inicont/features/productos/presentacion/pages/producto_detalle_page.dart';
import 'package:system_inicont/features/productos/presentacion/pages/listas_precios_page.dart';
import 'package:system_inicont/features/productos/presentacion/pages/lista_precio_form_page.dart';
import 'package:system_inicont/features/productos/presentacion/pages/lista_precio_detalle_page.dart';
import 'package:system_inicont/features/productos/presentacion/pages/etiquetas_codigo_barras_page.dart';
import 'package:system_inicont/features/productos/presentacion/pages/codigos_barras_page.dart';
import 'package:system_inicont/features/productos/presentacion/widgets/formulario_variantes.dart';
import 'package:system_inicont/features/productos/data/models/categoria.dart';
import 'package:system_inicont/features/productos/data/models/proveedor.dart';
import 'package:system_inicont/features/productos/data/models/lista_precio.dart';
import 'package:system_inicont/features/productos/data/models/variante.dart';
import 'package:system_inicont/features/inventario/presentacion/pages/compras_page.dart';
import 'package:system_inicont/features/inventario/presentacion/pages/compra_form_page.dart';
import 'package:system_inicont/features/inventario/presentacion/pages/inventario_page.dart';
import 'package:system_inicont/features/inventario/presentacion/pages/kardex_page.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final db = ref.watch(supabaseProvider);
  const rutasPublicas = {Rutas.login, Rutas.registro, Rutas.onboarding};

  return GoRouter(
    initialLocation: Rutas.pos,
    refreshListenable: RefrescarConAuth(db.auth.onAuthStateChange),
    redirect: (context, state) {
      final conSesion = db.auth.currentSession != null;
      final esPublica = rutasPublicas.contains(state.matchedLocation);

      if (!conSesion && !esPublica) return Rutas.login;
      if (conSesion && esPublica) return Rutas.pos;
      return null;
    },
    routes: [
      GoRoute(
        path: Rutas.login,
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: Rutas.registro,
        builder: (context, state) => const RegistroPage(),
      ),
      GoRoute(
        path: Rutas.onboarding,
        builder: (context, state) => const OnboardingPage(),
      ),
      GoRoute(
        path: Rutas.pos,
        builder: (context, state) => const PuertaNegocio(child: PosPage()),
      ),
      // Rutas de administración de usuarios y roles
      GoRoute(
        path: Rutas.usuarios,
        builder: (context, state) => const UsuariosPage(),
      ),
      GoRoute(
        path: '/usuarios/nuevo',
        builder: (context, state) => const UsuarioFormPage(),
      ),
      GoRoute(
        path: '/usuarios/:id/editar',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return UsuarioFormPage(usuarioId: id);
        },
      ),
      GoRoute(
        path: Rutas.roles,
        builder: (context, state) => const RolesPage(),
      ),
      GoRoute(
        path: '/usuarios/roles/:id/permisos',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          final nombre = state.uri.queryParameters['nombre'] ?? 'Rol';
          return MatrizPermisosPage(rolId: id, rolNombre: nombre);
        },
      ),
      // Rutas de Productos
      GoRoute(
        path: '/productos',
        builder: (context, state) => const ProductosPage(),
      ),
      GoRoute(
        path: '/productos/nuevo',
        builder: (context, state) => const ProductoFormPage(),
      ),
      // Las rutas estáticas deben preceder a /productos/:id para que el
      // router no trate "categorias" y "proveedores" como IDs de producto.
      GoRoute(
        path: '/productos/categorias',
        builder: (context, state) => const CategoriasPage(),
      ),
      GoRoute(
        path: '/productos/categorias/nuevo',
        builder: (context, state) {
          final categoria = state.extra as Categoria?;
          return CategoriaFormPage(categoria: categoria);
        },
      ),
      GoRoute(
        path: '/productos/proveedores',
        builder: (context, state) => const ProveedoresPage(),
      ),
      GoRoute(
        path: '/productos/proveedores/nuevo',
        builder: (context, state) {
          final proveedor = state.extra as Proveedor?;
          return ProveedorFormPage(proveedor: proveedor);
        },
      ),
      GoRoute(
        path: '/productos/lista-precios',
        builder: (context, state) => const ListasPreciosPage(),
      ),
      GoRoute(
        path: '/productos/lista-precios/nuevo',
        builder: (context, state) =>
            ListaPrecioFormPage(lista: state.extra as ListaPrecio?),
      ),
      GoRoute(
        path: '/productos/lista-precios/:id',
        builder: (context, state) => ListaPrecioDetallePage(
          listaId: state.pathParameters['id'] ?? '',
          lista: state.extra as ListaPrecio?,
        ),
      ),
      GoRoute(
        path: '/productos/codigos-barras',
        builder: (context, state) => const EtiquetasCodigoBarrasPage(),
      ),
      GoRoute(
        path: '/productos/variantes/:id/codigos-barras',
        builder: (context, state) =>
            CodigosBarrasPage(varianteId: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(
        path: '/productos/:productoId/variantes/nueva',
        builder: (context, state) => FormularioVariantesPage(
          productoId: state.pathParameters['productoId'] ?? '',
        ),
      ),
      GoRoute(
        path: '/productos/:productoId/variantes/:varianteId/editar',
        builder: (context, state) => FormularioVariantesPage(
          productoId: state.pathParameters['productoId'] ?? '',
          variante: state.extra as Variante?,
        ),
      ),
      GoRoute(
        path: '/productos/:id/editar',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return ProductoFormPage(productoId: id);
        },
      ),
      GoRoute(
        path: '/productos/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return ProductoDetallePage(productoId: id);
        },
      ),
      GoRoute(
        path: '/inventario/compras',
        builder: (context, state) => const ComprasPage(),
      ),
      GoRoute(
        path: '/inventario/compras/nueva',
        builder: (context, state) => const CompraFormPage(),
      ),
      GoRoute(
        path: '/inventario/compras/:id/editar',
        builder: (context, state) =>
            CompraFormPage(compraId: state.pathParameters['id']),
      ),
      GoRoute(
        path: '/inventario',
        builder: (context, state) => const InventarioPage(),
      ),
      GoRoute(
        path: '/inventario/kardex',
        builder: (context, state) => const KardexPage(),
      ),
    ],
  );
});
