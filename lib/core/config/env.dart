/// Variables de entorno.
///
/// Se pasan al ejecutar:  flutter run --dart-define-from-file=env.json
/// Los valores reales se definen en env.json (no subir este archivo a git).
class Env {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
}
