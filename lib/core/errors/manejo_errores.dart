import 'package:supabase_flutter/supabase_flutter.dart';

/// Traduce errores de Supabase a mensajes para el usuario.
String mensajeDeError(Object error) {
  if (error is AuthException) return error.message;
  if (error is PostgrestException) {
    if (error.code == '42501') {
      return 'No tienes permiso para esta acción, o tu licencia no permite escribir.';
    }
    return error.message;
  }
  return 'Ocurrió un error inesperado.';
}
