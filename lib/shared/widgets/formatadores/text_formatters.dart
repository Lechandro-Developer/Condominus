import 'package:flutter/services.dart';

class AppTextFormatters {
  AppTextFormatters._();

  /// Texto sempre em MAIÚSCULO.
  static TextInputFormatter upperCase() {
    return TextInputFormatter.withFunction((oldValue, newValue) {
      final text = newValue.text.toUpperCase();
      return _keepSelection(oldValue, newValue, text);
    });
  }

  /// Helper pra usar na hora de salvar.
  static String toUpperCase(String input) {
    return input.trim().toUpperCase();
  }

  /// Email sempre minúsculo (e mantém o cursor no lugar certo).
  static TextInputFormatter emailLowerCase() {
    return TextInputFormatter.withFunction((oldValue, newValue) {
      final text = newValue.text.toLowerCase();
      return _keepSelection(oldValue, newValue, text);
    });
  }

  static String primeiroNome(String nomeCompleto) {
    final nome = nomeCompleto.trim();
    if (nome.isEmpty) return '';
    return nome.split(RegExp(r'\s+')).first;
  }

  /// Nome em "Title Case" (cada palavra inicia com maiúscula).
  static TextInputFormatter nomeTitleCase() {
    return TextInputFormatter.withFunction((oldValue, newValue) {
      // 1) remove tudo que NÃO for letra ou espaço
      String text = newValue.text.replaceAll(RegExp(r'[^a-zA-ZÀ-ÿ\s]'), '');

      // 2) aplica inicial maiúscula em cada palavra
      final words = text.split(' ');

      final formatted = words
          .map((word) {
            if (word.isEmpty) return '';
            return word[0].toUpperCase() + word.substring(1);
          })
          .join(' ');

      return newValue.copyWith(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
        composing: TextRange.empty,
      );
    });
  }

  /// Helper pra usar também na hora de salvar.
  static String toTitleCase(String input) {
    final raw = input.trim();
    if (raw.isEmpty) return '';

    // Mantém espaços múltiplos como 1 espaço e aplica Title Case
    final parts = raw.split(RegExp(r'\s+'));
    final fixed = parts.map((w) {
      final lower = w.toLowerCase();
      if (lower.isEmpty) return '';
      return lower[0].toUpperCase() + lower.substring(1);
    }).toList();

    return fixed.join(' ');
  }

  static TextEditingValue _keepSelection(
    TextEditingValue oldValue,
    TextEditingValue newValue,
    String newText,
  ) {
    // Ajusta o cursor tentando manter a posição relativa do usuário.
    final oldText = newValue.text;
    final diff = newText.length - oldText.length;
    final base = newValue.selection.baseOffset;
    final extent = newValue.selection.extentOffset;

    int clamp(int v) => v.clamp(0, newText.length);

    final newSelection = TextSelection(
      baseOffset: clamp(base + diff),
      extentOffset: clamp(extent + diff),
    );

    return newValue.copyWith(text: newText, selection: newSelection);
  }
}

class TelefoneInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');

    if (digits.isEmpty) {
      return newValue.copyWith(text: '');
    }

    String formatted = '';

    if (digits.length <= 2) {
      formatted = '($digits';
    } else if (digits.length <= 6) {
      formatted = '(${digits.substring(0, 2)}) ${digits.substring(2)}';
    } else if (digits.length <= 10) {
      formatted =
          '(${digits.substring(0, 2)}) ${digits.substring(2, 6)}-${digits.substring(6)}';
    } else {
      formatted =
          '(${digits.substring(0, 2)}) ${digits.substring(2, 7)}-${digits.substring(7, 11)}';
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
  
}

