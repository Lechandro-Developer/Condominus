import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';
import 'package:projeto_condomin/shared/widgets/formatadores/text_formatters.dart';

import '../../services/users_service.dart';

class AdicionarMoradorPage extends StatefulWidget {
  const AdicionarMoradorPage({super.key});

  @override
  State<AdicionarMoradorPage> createState() => _AdicionarMoradorPageState();
}

class _AdicionarMoradorPageState extends State<AdicionarMoradorPage> {
  final _formKey = GlobalKey<FormState>();

  final _nomeController = TextEditingController();
  final _apartamentoController = TextEditingController();
  final _emailController = TextEditingController();
  final _blocoController = TextEditingController();
  final _telefoneController = TextEditingController();

  bool _salvando = false;

  Future<void> _salvarMorador() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _salvando = true);

    try {
      final emailEnviado = await UserService.criarUsuario(
        nome: AppTextFormatters.toTitleCase(_nomeController.text),
        email: _emailController.text.trim().toLowerCase(),
        apartamento: _apartamentoController.text.trim(),
        bloco: _blocoController.text.trim().isEmpty
            ? null
            : AppTextFormatters.toUpperCase(_blocoController.text),
        telefone: _telefoneController.text.replaceAll(RegExp(r'\D'), ''),
        role: 'morador',
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            emailEnviado
                ? 'Morador adicionado. Enviamos um e-mail para definir a senha.'
                : 'Morador adicionado, mas o e-mail não foi enviado. Peça para usar "Esqueci minha senha" no login.',
          ),
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Erro ao salvar morador')));
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _emailController.dispose();
    _apartamentoController.dispose();
    _blocoController.dispose();
    _telefoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F4F8),
      appBar: const AppBarPadrao(
        titulo: 'Adicionar Morador',
        titleWidget: Text('Adicionar Morador'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
             _input(
              controller: _nomeController,
              label: 'Nome do morador',
              icon: Icons.person,
              textCapitalization: TextCapitalization.words,
              inputFormatters: [AppTextFormatters.nomeTitleCase()],
            ),

            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: _input(
                      controller: _blocoController,
                      label: 'Bloco (opcional)',
                      icon: Icons.apartment,
                      textCapitalization: TextCapitalization.characters,
                      inputFormatters: [AppTextFormatters.upperCase()],
                      obrigatorio: false,
                    ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _input(
                    controller: _apartamentoController,
                    label: 'Apartamento',
                    icon: Icons.home,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            _input(
              controller: _telefoneController,
              label: 'Telefone (DDD + número)',
              icon: Icons.phone,
              keyboardType: TextInputType.phone,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(11),
                TelefoneInputFormatter(),
              ],
            ),

            const SizedBox(height: 16),

            _input(
              controller: _emailController,
              label: 'Email',
              icon: Icons.email,
              keyboardType: TextInputType.emailAddress,
              textCapitalization: TextCapitalization.none,
              inputFormatters: [AppTextFormatters.emailLowerCase()],
            ),

            const SizedBox(height: 32),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _salvando ? null : _salvarMorador,
        icon: _salvando
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.save),
        label: Text(_salvando ? 'Salvando...' : 'Salvar'),
      ),
    );
  }

  Widget _input({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    TextCapitalization textCapitalization = TextCapitalization.none,
    List<TextInputFormatter>? inputFormatters,
    bool obrigatorio = true,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      inputFormatters: inputFormatters,
      validator: obrigatorio
          ? (value) =>
              value == null || value.trim().isEmpty ? 'Campo obrigatório' : null
          : null,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
