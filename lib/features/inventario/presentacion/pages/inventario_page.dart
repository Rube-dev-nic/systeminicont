import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:system_inicont/core/errors/manejo_errores.dart';
import 'package:system_inicont/core/theme/app_colors.dart';
import 'package:system_inicont/core/widgets/pop_scope_wrapper.dart';
import 'package:system_inicont/features/inventario/presentacion/providers/inventario_provider.dart';

class InventarioPage extends ConsumerStatefulWidget {
  const InventarioPage({super.key});

  @override
  ConsumerState<InventarioPage> createState() => _InventarioPageState();
}

class _InventarioPageState extends ConsumerState<InventarioPage> {
  bool _cargando = true;
  String? _error;
  String _busqueda = '';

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
      await ref.read(inventarioProvider.notifier).cargar();
    } catch (error) {
      if (mounted) setState(() => _error = mensajeDeError(error));
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  String _cantidad(double value) {
    if (value == value.truncateToDouble()) return value.toStringAsFixed(0);
    return value
        .toStringAsFixed(3)
        .replaceAll(RegExp(r'0+$'), '')
        .replaceAll(RegExp(r'\.$'), '');
  }

  @override
  Widget build(BuildContext context) {
    final existencias = ref.watch(inventarioProvider);
    final query = _busqueda.trim().toLowerCase();
    final filtradas = existencias.where((existencia) {
      return query.isEmpty ||
          existencia.productoNombre.toLowerCase().contains(query) ||
          existencia.sku.toLowerCase().contains(query) ||
          existencia.bodegaNombre.toLowerCase().contains(query);
    }).toList();

    return PopScopeWrapper(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Existencias actuales'),
          leading: const BackButton(),
          actions: [
            IconButton(
              onPressed: _cargar,
              tooltip: 'Actualizar existencias',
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
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Unidades disponibles actualmente en cada bodega.',
                        style: TextStyle(color: AppColors.textoSecundario),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: TextField(
                      onChanged: (value) => setState(() => _busqueda = value),
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.search),
                        hintText: 'Buscar producto, SKU o bodega',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  Expanded(
                    child: filtradas.isEmpty
                        ? Center(
                            child: Text(
                              existencias.isEmpty
                                  ? 'Todavía no hay existencias registradas'
                                  : 'No se encontraron existencias',
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _cargar,
                            child: ListView.separated(
                              itemCount: filtradas.length,
                              separatorBuilder: (context, index) =>
                                  const Divider(height: 1),
                              itemBuilder: (context, index) {
                                final existencia = filtradas[index];
                                return ListTile(
                                  leading: Icon(
                                    Icons.inventory_2_outlined,
                                    color: existencia.stockBajo
                                        ? AppColors.alerta
                                        : AppColors.verde,
                                  ),
                                  title: Text(existencia.productoNombre),
                                  subtitle: Text(
                                    'SKU: ${existencia.sku} • '
                                    '${existencia.bodegaNombre}'
                                    '${existencia.stockMinimo > 0 ? ' • Mínimo: ${_cantidad(existencia.stockMinimo)}' : ''}',
                                  ),
                                  trailing: Text(
                                    _cantidad(existencia.cantidad),
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: existencia.stockBajo
                                          ? AppColors.alerta
                                          : AppColors.exito,
                                    ),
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
}
