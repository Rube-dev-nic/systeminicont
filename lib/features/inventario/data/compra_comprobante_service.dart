import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:system_inicont/features/inventario/data/models/compra.dart';
import 'package:system_inicont/features/inventario/data/models/compra_detalle.dart';

class CompraComprobanteService {
  Future<void> compartir({
    required Compra compra,
    required List<CompraDetalle> detalles,
  }) async {
    final folio = compra.folio;
    final fileName = 'comprobante_$folio.pdf';
    final documento = pw.Document();
    documento.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (context) => pw.Container(
          padding: const pw.EdgeInsets.only(bottom: 12),
          decoration: const pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey400)),
          ),
          child: pw.Text(
            'COMPROBANTE INTERNO DE COMPRA',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
        ),
        footer: (context) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            'Página ${context.pageNumber} de ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
          ),
        ),
        build: (context) => [
          pw.SizedBox(height: 16),
          pw.Text('Folio: $folio'),
          pw.Text(
            'Fecha: ${DateFormat('dd/MM/yyyy HH:mm').format(compra.fecha.toLocal())}',
          ),
          pw.Text('Proveedor: ${compra.proveedorNombre}'),
          pw.Text('Bodega: ${compra.bodegaNombre}'),
          pw.Text('Registró: ${compra.usuarioNombre}'),
          pw.Text('Método de pago: ${_metodoPago(compra.metodoPago)}'),
          pw.SizedBox(height: 24),
          pw.TableHelper.fromTextArray(
            headers: const [
              'Producto / SKU',
              'Cantidad',
              'Costo unitario',
              'Subtotal',
            ],
            data: detalles
                .map(
                  (detalle) => [
                    '${detalle.productoNombre}\n${detalle.sku}',
                    _numero(detalle.cantidad),
                    'C\$ ${_dinero(detalle.costoUnitario)}',
                    'C\$ ${_dinero(detalle.subtotal)}',
                  ],
                )
                .toList(),
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
            ),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.teal700),
            cellStyle: const pw.TextStyle(fontSize: 9),
            cellPadding: const pw.EdgeInsets.all(6),
            border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
          ),
          pw.SizedBox(height: 20),
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Text(
              'Total: C\$ ${_dinero(compra.total)}',
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.SizedBox(height: 20),
          pw.Text(
            'Documento interno de control. No es una factura fiscal.',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
          ),
        ],
      ),
    );

    final bytes = await documento.save();
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(bytes, mimeType: 'application/pdf', name: fileName),
        ],
        fileNameOverrides: [fileName],
        subject: 'Comprobante de compra $folio',
        text: 'Comprobante interno de compra $folio',
      ),
    );
  }

  String _metodoPago(String? metodo) => switch (metodo) {
    'efectivo' => 'Efectivo',
    'transferencia' => 'Transferencia',
    _ => 'No registrado',
  };

  String _numero(double value) {
    if (value == value.truncateToDouble()) return value.toStringAsFixed(0);
    return value
        .toStringAsFixed(3)
        .replaceAll(RegExp(r'0+$'), '')
        .replaceAll(RegExp(r'\.$'), '');
  }

  String _dinero(double value) => value.toStringAsFixed(2);
}
