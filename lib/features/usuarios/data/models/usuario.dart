/// Modelo de usuario (perfil) dentro de una organización.
class Usuario {
  final String id;
  final String nombre;
  final String correo;
  final String? telefono;
  final String rolNombre;
  final bool activo;
  final DateTime creadoEn;

  Usuario({
    required this.id,
    required this.nombre,
    required this.correo,
    this.telefono,
    required this.rolNombre,
    required this.activo,
    required this.creadoEn,
  });

  factory Usuario.fromMap(Map<String, dynamic> map) {
    return Usuario(
      id: map['id'] ?? '',
      nombre: map['nombre'] ?? '',
      correo: map['correo'] ?? '',
      telefono: map['telefono'],
      rolNombre: map['rol_nombre'] ?? 'Sin rol',
      activo: map['activo'] ?? true,
      creadoEn: map['creado_en'] != null
          ? DateTime.parse(map['creado_en'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nombre': nombre,
      'correo': correo,
      'telefono': telefono,
      'rol_nombre': rolNombre,
      'activo': activo,
      'creado_en': creadoEn.toIso8601String(),
    };
  }
}
