import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:system_inicont/core/errors/manejo_errores.dart';
import 'package:system_inicont/core/theme/app_colors.dart';
import 'package:system_inicont/core/widgets/pop_scope_wrapper.dart';
import 'package:system_inicont/features/inventario/data/models/movimiento_inventario.dart';
import 'package:system_inicont/features/inventario/presentacion/providers/kardex_provider.dart';

class KardexPage extends ConsumerStatefulWidget {
  const KardexPage({super.key});

  @override
  ConsumerState<KardexPage> createState() => _KardexPageState();
}

class _KardexPageState extends ConsumerState<KardexPage> {
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      await ref.read(kardexProvider.notifier).cargar();
    } catch (error) {
      if (mounted) setState(() => _error = mensajeDeError(error));
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final movimientos = ref.watch(kardexProvider);

    return PopScopeWrapper(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Kardex de inventario'),
          leading: const BackButton(),
          actions: [
            IconButton(
              onPressed: _cargar,
              tooltip: 'Actualizar kardex',
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: _cargando
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _cargar,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Reintentar'),
                      ),
                    ],
                  ),
                ),
              )
            : Column(
                children: [
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.verde.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.info_outline, color: AppColors.verde),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'El kardex registra cada movimiento. Las compras '
                            'suman (+), las ventas y salidas restan (-). '
                            '“Quedan” indica las unidades después de ese movimiento.',
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: movimientos.isEmpty
                        ? const Center(
                            child: Text(
                              'Todavía no hay movimientos de inventario',
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _cargar,
                            child: ListView.separated(
                              itemCount: movimientos.length,
                              separatorBuilder: (context, index) =>
                                  const Divider(height: 1),
                              itemBuilder: (context, index) {
                                final movimiento = movimientos[index];
                                final entrada = movimiento.cantidad > 0;
                                return ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor:
                                        (entrada
                                                ? AppColors.exito
                                                : AppColors.alerta)
                                            .withValues(alpha: 0.12),
                                    child: Icon(
                                      entrada
                                          ? Icons.arrow_downward
                                          : Icons.arrow_upward,
                                      color: entrada
                                          ? AppColors.exito
                                          : AppColors.alerta,
                                    ),
                                  ),
                                  title: Text(movimiento.productoNombre),
                                  subtitle: Text(
                                    '${_nombreTipo(movimiento)} • SKU ${movimiento.sku}\n'
                                    '${movimiento.bodegaNombre} • '
                                    '${DateFormat('dd/MM/yyyy HH:mm').format(movimiento.fecha.toLocal())}',
                                  ),
                                  isThreeLine: true,
                                  trailing: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        '${entrada ? '+' : ''}${_cantidad(movimiento.cantidad)}',
                                        style: TextStyle(
                                          color: entrada
                                              ? AppColors.exito
                                              : AppColors.alerta,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        'Quedan: ${movimiento.saldoResultante == null ? '-' : _cantidad(movimiento.saldoResultante!)}',
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                  ),
                ],
              ),
      ),
    );
  }

  String _nombreTipo(MovimientoInventario movimiento) {
    if (movimiento.referenciaTipo == 'anulacion_compra') {
      return 'Anulación de compra';
    }
    if (movimiento.referenciaTipo == 'reversion_edicion_compra') {
      return 'Reversa por edición de compra';
    }
    return switch (movimiento.tipo) {
      'compra' => 'Compra',
      'venta' => 'Venta',
      'devolucion' => 'Devolución',
      'ajuste' => 'Ajuste',
      'traslado_salida' => 'Traslado de salida',
      'traslado_entrada' => 'Traslado de entrada',
      _ => movimiento.tipo,
    };
  }

  String _cantidad(double value) {
    if (value == value.truncateToDouble()) return value.toStringAsFixed(0);
    return value
        .toStringAsFixed(3)
        .replaceAll(RegExp(r'0+$'), '')
        .replaceAll(RegExp(r'\.$'), '');
  }
}
