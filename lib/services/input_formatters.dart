import 'package:flutter/services.dart';

/// Restringe un campo decimal a un máximo de dígitos enteros y decimales,
/// rechazando entradas inválidas sin borrar el valor previo del usuario.
class DecimalLimitTextInputFormatter extends TextInputFormatter {
  final int maxIntegerDigits;
  final int maxDecimalDigits;
  late final RegExp _pattern;

  DecimalLimitTextInputFormatter({
    required this.maxIntegerDigits,
    this.maxDecimalDigits = 2,
  }) : assert(maxIntegerDigits > 0),
       assert(maxDecimalDigits >= 0) {
    _pattern = maxDecimalDigits == 0
        ? RegExp('^\\d{0,$maxIntegerDigits}\$')
        : RegExp('^\\d{0,$maxIntegerDigits}(\\.\\d{0,$maxDecimalDigits})?\$');
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty || _pattern.hasMatch(newValue.text)) {
      return newValue;
    }
    return oldValue;
  }
}
