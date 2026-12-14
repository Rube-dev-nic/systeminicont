import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:system_inicont/app.dart';
import 'package:system_inicont/core/config/env.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Supabase.initialize(
      url: Env.supabaseUrl,
      anonKey: Env.supabaseAnonKey,
    );
  } catch (e) {
    // Si falla la inicialización de Supabase, lanzamos un error claro
    // para que no falle silenciosamente en producción.
    throw Exception('No se pudo inicializar Supabase: $e');
  }
  runApp(const ProviderScope(child: InicontApp()));
}
