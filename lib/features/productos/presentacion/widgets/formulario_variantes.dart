import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:system_inicont/core/errors/manejo_errores.dart';
import 'package:system_inicont/core/utils/validadores.dart';
import 'package:system_inicont/core/widgets/pop_scope_wrapper.dart';
import 'package:system_inicont/features/productos/data/models/variante.dart';
import 'package:system_inicont/features/productos/presentacion/providers/precios_provider.dart';

class FormularioVariantesPage extends ConsumerStatefulWidget {
  final String productoId;
  final Variante? variante;

  const FormularioVariantesPage({
    super.key,
    required this.productoId,
    this.variante,
  });

  @override
  ConsumerState<FormularioVariantesPage> createState() =>
      _FormularioVariantesPageState();
}

class _FormularioVariantesPageState
    extends ConsumerState<FormularioVariantesPage> {
  final _formKey = GlobalKey<FormState>();
  final _sku = TextEditingController();
  final _talla = TextEditingController();
  final _color = TextEditingController();
  final _costo = TextEditingController();
  final _precio = TextEditingController();
  final _stockMinimo = TextEditingController();
  bool _cargando = false;

  @override
  void initState() {
    super.initState();
    if (widget.variante != null) {
      _sku.text = widget.variante!.sku;
      _talla.text = widget.variante?.talla ?? '';
      _color.text = widget.variante?.color ?? '';
      _costo.text = widget.variante!.costo.toString();
      _precio.text = widget.variante!.precio.toString();
      _stockMinimo.text = widget.variante!.stockMinimo.toString();
    }
  }

  @override
  void dispose() {
    _sku.dispose();
    _talla.dispose();
    _color.dispose();
    _costo.dispose();
    _precio.dispose();
    _stockMinimo.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _cargando = true);
    try {
      final variante = Variante(
        id: widget.variante?.id ?? '',
        productoId: widget.productoId,
        sku: _sku.text.trim(),
        talla: _valorOpcional(_talla.text),
        color: _valorOpcional(_color.text),
        costo: double.tryParse(_costo.text) ?? 0,
        precio: double.tryParse(_precio.text) ?? 0,
        stockMinimo: double.tryParse(_stockMinimo.text) ?? 0,
      );

      final notifier = ref.read(preciosProvider.notifier);
      if (widget.variante == null) {
        await notifier.crearVariante(variante);
      } else {
        await notifier.actualizarVariante(variante);
      }
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(mensajeDeError(e))));
      }
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScopeWrapper(
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.variante == null ? 'Nueva variante' : 'Editar variante',
          ),
          leading: const BackButton(),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _sku,
                  decoration: const InputDecoration(labelText: 'SKU *'),
                  validator: Validadores.requerido,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _talla,
                        decoration: const InputDecoration(
                          labelText: 'Talla (opcional)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _color,
                        decoration: const InputDecoration(
                          labelText: 'Color (opcional)',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _costo,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(labelText: 'Costo *'),
                        validator: _validarNoNegativo,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _precio,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Precio *',
                        ),
                        validator: _validarNoNegativo,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _stockMinimo,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(labelText: 'Stock mínimo'),
                  validator: _validarNoNegativo,
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _cargando ? null : _guardar,
                  child: _cargando
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Guardar variante'),
                ),
                const SizedBox(height: 8),
                if (widget.variante != null)
                  TextButton(
                    onPressed: _cargando ? null : () => context.pop(),
                    child: const Text('Cancelar'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String? _validarNoNegativo(String? value) {
    final number = double.tryParse(value ?? '');
    if (number == null) return 'Ingresa un número válido';
    if (number < 0) return 'El valor no puede ser negativo';
    return null;
  }

  String? _valorOpcional(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
