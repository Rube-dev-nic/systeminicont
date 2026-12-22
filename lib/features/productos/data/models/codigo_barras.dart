class CodigoBarras {
  final String id;
  final String varianteId;
  final String codigo;

  CodigoBarras({
    required this.id,
    required this.varianteId,
    required this.codigo,
  });

  factory CodigoBarras.fromMap(Map<String, dynamic> data) {
    return CodigoBarras(
      id: data['id']?.toString() ?? '',
      varianteId: data['variante_id']?.toString() ?? '',
      codigo: data['codigo']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'variante_id': varianteId,
      'codigo': codigo,
    };
  }

  @override
  String toString() => codigo;
}
