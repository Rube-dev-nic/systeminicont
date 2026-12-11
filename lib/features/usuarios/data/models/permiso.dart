/// Modelo de permiso por módulo y acción.
class Permiso {
  final String id;
  final String modulo;
  final String accion;

  Permiso({required this.id, required this.modulo, required this.accion});

  factory Permiso.fromMap(Map<String, dynamic> map) {
    return Permiso(
      id: map['id'] ?? '',
      modulo: map['modulo'] ?? '',
      accion: map['accion'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {'id': id, 'modulo': modulo, 'accion': accion};
  }

  @override
  String toString() => '$modulo - $accion';
}
