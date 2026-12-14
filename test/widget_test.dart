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
}
