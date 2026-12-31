import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:projeto_condomin/shared/widgets/formatadores/text_formatters.dart';

//email
class AppEmailField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? Function(String?)? validator;

  const AppEmailField({
    super.key,
    required this.controller,
    this.label = 'Email',
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.emailAddress,
      textCapitalization: TextCapitalization.none,
      inputFormatters: [AppTextFormatters.emailLowerCase()],
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.email_outlined),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}

//Apartamento
class AppApartamentoField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? Function(String?)? validator;

  const AppApartamentoField({
    super.key,
    required this.controller,
    this.label = 'Apartamento',
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.home_outlined),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}

//Bloco (opcional)
class AppBlocoField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? Function(String?)? validator;

  const AppBlocoField({
    super.key,
    required this.controller,
    this.label = 'Bloco (opcional)',
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      textCapitalization: TextCapitalization.characters,
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
        AppTextFormatters.upperCase(),
      ],
      validator: validator, // pode ser null
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.apartment_outlined),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
