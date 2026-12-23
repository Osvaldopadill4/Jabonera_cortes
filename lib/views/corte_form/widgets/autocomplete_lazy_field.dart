import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../controllers/corte_form_controller.dart';

/// Input con autocompletado lazy: no carga sugerencias hasta que el usuario escribe.
class AutocompleteLazyField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final Future<List<String>> Function(String query) onSearch;
  final ValueChanged<String>? onChanged;
  final int maxLength;

  const AutocompleteLazyField({
    super.key,
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    required this.onSearch,
    this.onChanged,
    this.maxLength = CorteFormController.maxLongitudNombre,
  });

  @override
  State<AutocompleteLazyField> createState() => _AutocompleteLazyFieldState();
}

class _AutocompleteLazyFieldState extends State<AutocompleteLazyField> {
  final FocusNode _focusNode = FocusNode();
  List<String> _sugerencias = [];
  bool _mostrarLista = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      if (!_focusNode.hasFocus && mounted) {
        setState(() => _mostrarLista = false);
      }
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _alEscribir(String value) async {
    widget.onChanged?.call(value);
    final limpio = value.trim();
    if (limpio.isEmpty) {
      setState(() {
        _sugerencias = [];
        _mostrarLista = false;
      });
      return;
    }

    final resultados = await widget.onSearch(limpio);
    if (!mounted) return;
    setState(() {
      _sugerencias = resultados;
      _mostrarLista = resultados.isNotEmpty && _focusNode.hasFocus;
    });
  }

  void _seleccionar(String opcion) {
    widget.controller.text = opcion;
    widget.controller.selection = TextSelection.collapsed(offset: opcion.length);
    widget.onChanged?.call(opcion);
    setState(() {
      _sugerencias = [];
      _mostrarLista = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: widget.controller,
          focusNode: _focusNode,
          textCapitalization: TextCapitalization.words,
          inputFormatters: [LengthLimitingTextInputFormatter(widget.maxLength)],
          onChanged: _alEscribir,
          decoration: InputDecoration(
            labelText: widget.label,
            hintText: widget.hint,
            prefixIcon: Icon(widget.icon),
            suffixIcon: widget.controller.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () {
                      widget.controller.clear();
                      _alEscribir('');
                    },
                  )
                : null,
          ),
        ),
        if (_mostrarLista)
          Container(
            margin: const EdgeInsets.only(top: 6),
            constraints: const BoxConstraints(maxHeight: 180),
            decoration: BoxDecoration(
              color: theme.cardTheme.color,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.4)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 4),
              itemCount: _sugerencias.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final item = _sugerencias[index];
                return ListTile(
                  dense: true,
                  visualDensity: VisualDensity.compact,
                  leading: Icon(widget.icon, size: 18, color: theme.colorScheme.primary),
                  title: Text(item, style: const TextStyle(fontWeight: FontWeight.w500)),
                  onTap: () => _seleccionar(item),
                );
              },
            ),
          ),
      ],
    );
  }
}
