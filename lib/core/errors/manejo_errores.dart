import 'package:supabase_flutter/supabase_flutter.dart';

/// Traduce errores de Supabase a mensajes para el usuario.
String mensajeDeError(Object error) {
  if (error is AuthException) return _traducirAuth(error.message);
  if (error is PostgrestException) {
    if (error.code == '42501') {
      return 'No tienes permiso para esta acción. Verifica que tu rol tenga permiso de configuración.';
    }
    return error.message;
  }
  if (error is Exception) {
    return error.toString();
  }
  return 'Ocurrió un error inesperado: $error';
}

String _traducirAuth(String mensaje) {
  final t = mensaje.toLowerCase();
  if (t.contains('invalid login credentials')) return 'Correo o contraseña incorrectos.';
  if (t.contains('already registered') || t.contains('already been registered')) {
    return 'Ese correo ya está registrado.';
  }
  if (t.contains('email not confirmed')) return 'Confirma tu correo antes de iniciar sesión.';
  if (t.contains('password should be at least')) return 'La contraseña es demasiado corta.';
  if (t.contains('rate limit')) return 'Demasiados intentos. Espera unos minutos.';
  if (t.contains('database error')) {
    return 'No se pudo crear la cuenta en la base de datos. Avísale al administrador.';
  }
  return mensaje;
}
