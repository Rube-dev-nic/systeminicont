// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:system_inicont/app.dart';
import 'package:system_inicont/features/productos/data/models/lista_precio.dart';
import 'package:system_inicont/features/productos/data/models/producto.dart';
import 'package:system_inicont/features/productos/data/models/variante.dart';
import 'package:system_inicont/features/productos/data/precios_repository.dart';
import 'package:system_inicont/features/productos/data/productos_repository.dart';
import 'package:system_inicont/features/productos/presentacion/pages/lista_precio_detalle_page.dart';
import 'package:system_inicont/features/ventas/data/models/articulo_venta.dart';
import 'package:system_inicont/features/ventas/data/ventas_repository.dart';
import 'package:system_inicont/features/ventas/presentacion/pages/pos_page.dart';
import 'package:system_inicont/features/usuarios/data/models/usuario.dart';
import 'package:system_inicont/features/usuarios/data/usuarios_repository.dart';
import 'package:system_inicont/features/usuarios/presentacion/pages/usuarios_page.dart';

class _InMemoryPkceStorage implements GotrueAsyncStorage {
  final Map<String, String> _values = {};

  @override
  Future<String?> getItem({required String key}) async => _values[key];

  @override
  Future<void> setItem({required String key, required String value}) async {
    _values[key] = value;
  }

  @override
  Future<void> removeItem({required String key}) async {
    _values.remove(key);
  }
}

class _EmptyUsuariosRepository extends UsuariosRepository {
  _EmptyUsuariosRepository() : super(Supabase.instance.client);

  @override
  Future<List<Usuario>> listarUsuarios() async => [];
}

class _ListaPreciosRepositoryPrueba extends PreciosRepository {
  _ListaPreciosRepositoryPrueba() : super(Supabase.instance.client);

  final List<Variante> variantes = [
    Variante(
      id: 'variante-1',
      productoId: 'producto-1',
      sku: 'SKU-1',
      talla: 'M',
      precio: 100,
    ),
  ];
  final List<ItemListaPrecio> items = [];
  final List<ListaPrecio> listas = [];

  @override
  Future<List<ListaPrecio>> listarListasPrecios() async => listas;

  @override
  Future<List<Variante>> listarVariantes(String productoId) async => variantes;

  @override
  Future<List<ItemListaPrecio>> listarItemsListaPrecio(String listaId) async =>
      List.of(items);

  @override
  Future<void> agregarItemListaPrecio(ItemListaPrecio item) async {
    final variante = variantes.singleWhere(
      (variante) => variante.id == item.varianteId,
    );
    items.add(
      ItemListaPrecio(
        listaId: item.listaId,
        varianteId: item.varianteId,
        precio: item.precio,
        precioBase: variante.precio,
        sku: variante.sku,
        talla: variante.talla,
        productoNombre: 'Pantalón de prueba',
        varianteActiva: true,
      ),
    );
  }
}

class _VentasRepositoryPrueba extends VentasRepository {
  _VentasRepositoryPrueba() : super(Supabase.instance.client);

  @override
  Future<List<ArticuloVenta>> listarCatalogo() async => const [
    ArticuloVenta(
      productoId: 'producto-1',
      varianteId: 'variante-1',
      nombre: 'Pantalón de prueba',
      sku: 'SKU-1',
      talla: 'M',
      codigosBarras: ['123456'],
      precioBase: 100,
      existencias: 5,
    ),
  ];
}

class _ProductosRepositoryPrueba extends ProductosRepository {
  _ProductosRepositoryPrueba() : super(Supabase.instance.client);

  @override
  Future<List<Producto>> listarProductos({
    String? categoriaId,
    bool soloActivos = true,
  }) async => const [Producto(id: 'producto-1', nombre: 'Pantalón de prueba')];
}

void main() {
  setUpAll(() async {
    await Supabase.initialize(
      url: 'https://example.supabase.co',
      publishableKey: 'test-publishable-key',
      authOptions: FlutterAuthClientOptions(
        localStorage: EmptyLocalStorage(),
        persistSession: false,
        pkceAsyncStorage: _InMemoryPkceStorage(),
      ),
    );
  });

  testWidgets('InicontApp se puede construir', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: InicontApp()));
    await tester.pump();

    expect(find.byType(InicontApp), findsOneWidget);
  });

  testWidgets(
    'UsuariosPage muestra el estado vacío con MaterialLocalizations',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            usuariosRepositoryProvider.overrideWithValue(
              _EmptyUsuariosRepository(),
            ),
          ],
          child: const MaterialApp(home: UsuariosPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No hay usuarios registrados'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'agregar precio vincula variante y producto, y permite buscar por SKU',
    (WidgetTester tester) async {
      final preciosRepository = _ListaPreciosRepositoryPrueba();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            preciosRepositoryProvider.overrideWithValue(preciosRepository),
            productosRepositoryProvider.overrideWithValue(
              _ProductosRepositoryPrueba(),
            ),
          ],
          child: const MaterialApp(
            home: ListaPrecioDetallePage(
              listaId: 'lista-1',
              lista: ListaPrecio(id: 'lista-1', nombre: 'Mayorista'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Agregar variante y precio'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pantalón de prueba').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<String>).last);
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('SKU-1').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), '80');
      await tester.tap(find.text('Guardar precio'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(preciosRepository.items, hasLength(1));
      expect(find.textContaining('Precio base: 100.00'), findsOneWidget);
      expect(find.textContaining('Precio de lista: 80.00'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'SKU-1');
      await tester.pumpAndSettle();
      expect(find.text('Pantalón de prueba'), findsOneWidget);
      expect(find.textContaining('Precio de lista: 80.00'), findsOneWidget);
    },
  );

  testWidgets(
    'el POS busca artículos, aplica lista manual y calcula subtotal y pago',
    (WidgetTester tester) async {
      final preciosRepository = _ListaPreciosRepositoryPrueba()
        ..listas.add(const ListaPrecio(id: 'lista-1', nombre: 'Mayorista'))
        ..items.add(
          ItemListaPrecio(
            listaId: 'lista-1',
            varianteId: 'variante-1',
            precio: 80,
          ),
        );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            preciosRepositoryProvider.overrideWithValue(preciosRepository),
            ventasRepositoryProvider.overrideWithValue(
              _VentasRepositoryPrueba(),
            ),
          ],
          child: const MaterialApp(home: PosPage()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'SKU-1');
      await tester.pumpAndSettle();
      expect(find.text('Pantalón de prueba'), findsOneWidget);
      expect(find.textContaining('Precio base 100.00'), findsOneWidget);

      await tester.tap(find.byTooltip('Agregar al carrito'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mayorista').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Aumentar cantidad'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Precio lista 80.00'), findsOneWidget);
      expect(find.textContaining('Subtotal 160.00'), findsOneWidget);
      expect(find.text('Total: C\$ 160.00'), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, '123456');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.textContaining('Subtotal 240.00'), findsOneWidget);

      await tester.tap(find.byType(DropdownButtonFormField<String>).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Transferencia').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, '240');
      await tester.pumpAndSettle();

      expect(find.text('Monto de transferencia cubierto'), findsOneWidget);
      expect(
        find.textContaining('falta abrir el turno de caja'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
