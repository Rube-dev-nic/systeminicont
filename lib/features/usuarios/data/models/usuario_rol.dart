/// Relación entre un usuario y un rol.
class UsuarioRol {
  final String id;
  final String usuarioId;
  final String rolId;
  final String? sucursalId; // null = todas las sucursales

  UsuarioRol({
    required this.id,
    required this.usuarioId,
    required this.rolId,
    this.sucursalId,
  });

  factory UsuarioRol.fromMap(Map<String, dynamic> map) {
    return UsuarioRol(
      id: map['id'] ?? '',
      usuarioId: map['usuario_id'] ?? '',
      rolId: map['rol_id'] ?? '',
      sucursalId: map['sucursal_id'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'usuario_id': usuarioId,
      'rol_id': rolId,
      'sucursal_id': sucursalId,
    };
  }
}
