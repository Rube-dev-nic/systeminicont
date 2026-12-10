class Validadores {
  static String? requerido(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Este campo es obligatorio' : null;

  static String? correo(String? v) {
    if (v == null || !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim())) {
      return 'Escribe un correo válido';
    }
    return null;
  }

  static String? clave(String? v) {
    if (v == null || v.length < 8) return 'Mínimo 8 caracteres';
    return null;
  }
}
