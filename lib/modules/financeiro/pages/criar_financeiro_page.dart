import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:projeto_condomin/modules/financeiro/models/financeiro_model.dart';
import 'package:projeto_condomin/modules/financeiro/services/financeiro_service.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';
import 'package:projeto_condomin/shared/widgets/formatadores/text_formatters.dart';

class CriarFinanceiroPage extends StatefulWidget {
  final FinanceiroModel? item;

  const CriarFinanceiroPage({super.key, this.item});

  @override
  State<CriarFinanceiroPage> createState() => _CriarFinanceiroPageState();
}

class _CriarFinanceiroPageState extends State<CriarFinanceiroPage> {
  final _formKey = GlobalKey<FormState>();
  final _service = FinanceiroService();

  final _tituloCtrl = TextEditingController();
  final _valorCtrl = TextEditingController();
  final _descricaoCtrl = TextEditingController();
  final _observacoesCtrl = TextEditingController();

  bool _salvando = false;
  String _tipo = 'saida';
  String _categoria = FinanceiroService.categoriasSaida.first;
  String _status = 'pendente';
  DateTime _vencimento = DateTime.now();

  bool get editando => widget.item != null;

  @override
  void initState() {
    super.initState();

    final item = widget.item;
    if (item != null) {
      _tituloCtrl.text = item.titulo;
      _valorCtrl.text = item.valor.toStringAsFixed(2).replaceAll('.', ',');
      _descricaoCtrl.text = item.descricao ?? '';
      _observacoesCtrl.text = item.observacoes ?? '';
      _tipo = item.tipo;
      _categoria = item.categoria;
      _status = item.status;
      _vencimento = item.vencimento;
    }
  }

  @override
  void dispose() {
    _tituloCtrl.dispose();
    _valorCtrl.dispose();
    _descricaoCtrl.dispose();
    _observacoesCtrl.dispose();
    super.dispose();
  }

  List<String> get _categoriasAtuais {
    return _tipo == 'entrada'
        ? FinanceiroService.categoriasEntrada
        : FinanceiroService.categoriasSaida;
  }

  Future<void> _selecionarData() async {
    final data = await showDatePicker(
      context: context,
      initialDate: _vencimento,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (data != null) {
      setState(() => _vencimento = data);
    }
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;

    final valor = double.tryParse(
      _valorCtrl.text.trim().replaceAll('.', '').replaceAll(',', '.'),
    );

    if (valor == null || valor <= 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Informe um valor válido.')));
      return;
    }

    setState(() => _salvando = true);

    try {
      final titulo = AppTextFormatters.toTitleCase(_tituloCtrl.text);

      if (editando) {
        await _service.atualizarLancamento(
          id: widget.item!.id,
          titulo: titulo,
          tipo: _tipo,
          categoria: _categoria,
          valor: valor,
          vencimento: _vencimento,
          status: _status,
          descricao: _descricaoCtrl.text.trim(),
          observacoes: _observacoesCtrl.text.trim(),
        );
      } else {
        await _service.criarLancamento(
          titulo: titulo,
          tipo: _tipo,
          categoria: _categoria,
          valor: valor,
          vencimento: _vencimento,
          status: _status,
          descricao: _descricaoCtrl.text.trim(),
          observacoes: _observacoesCtrl.text.trim(),
        );
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro: $e')));
    } finally {
      setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dataTexto = DateFormat('dd/MM/yyyy').format(_vencimento);

    return Scaffold(
      backgroundColor: const Color(0xfff7f5fa),
      appBar: AppBarPadrao(
        titulo: editando ? 'Editar lançamento' : 'Novo lançamento',
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              /// HEADER CARD
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF6A5AE0), Color(0xFFA452BA)],
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.account_balance_wallet,
                      color: Colors.white,
                      size: 32,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        editando
                            ? 'Editar lançamento financeiro'
                            : 'Registrar nova movimentação',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              /// SEÇÃO 1
              _sectionTitle('Dados principais'),

              _input(
                child: DropdownButtonFormField(
                  initialValue: _tipo,
                  items: const [
                    DropdownMenuItem(value: 'entrada', child: Text('Entrada')),
                    DropdownMenuItem(value: 'saida', child: Text('Saída')),
                  ],
                  onChanged: (v) {
                    setState(() {
                      _tipo = v!;
                      _categoria = _categoriasAtuais.first;
                    });
                  },
                  decoration: const InputDecoration(labelText: 'Tipo'),
                ),
              ),

              _input(
                child: TextFormField(
                  controller: _tituloCtrl,
                  inputFormatters: [AppTextFormatters.nomeTitleCase()],
                  decoration: const InputDecoration(labelText: 'Título'),
                  validator: (v) =>
                      v == null || v.isEmpty ? 'Informe o título' : null,
                ),
              ),

              _input(
                child: DropdownButtonFormField(
                  initialValue: _categoria,
                  items: _categoriasAtuais
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (v) => setState(() => _categoria = v!),
                  decoration: const InputDecoration(labelText: 'Categoria'),
                ),
              ),

              _input(
                child: TextFormField(
                  controller: _valorCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(labelText: 'Valor'),
                  validator: (v) =>
                      v == null || v.isEmpty ? 'Informe o valor' : null,
                ),
              ),

              const SizedBox(height: 20),

              /// SEÇÃO 2
              _sectionTitle('Detalhes'),

              _input(
                child: DropdownButtonFormField(
                  initialValue: _status,
                  items: const [
                    DropdownMenuItem(
                      value: 'pendente',
                      child: Text('Pendente'),
                    ),
                    DropdownMenuItem(value: 'pago', child: Text('Pago')),
                    DropdownMenuItem(value: 'vencido', child: Text('Vencido')),
                  ],
                  onChanged: (v) => setState(() => _status = v!),
                  decoration: const InputDecoration(labelText: 'Status'),
                ),
              ),

              _input(
                child: InkWell(
                  onTap: _selecionarData,
                  child: InputDecorator(
                    decoration: const InputDecoration(labelText: 'Vencimento'),
                    child: Text(dataTexto),
                  ),
                ),
              ),

              _input(
                child: TextFormField(
                  controller: _descricaoCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Descrição'),
                ),
              ),

              _input(
                child: TextFormField(
                  controller: _observacoesCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Observações'),
                ),
              ),

              const SizedBox(height: 24),

              /// BOTÃO
              ElevatedButton.icon(
                onPressed: _salvando ? null : _salvar,
                icon: const Icon(Icons.save),
                label: Text(_salvando ? 'Salvando...' : 'Salvar'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6A5AE0),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// COMPONENTES

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
      ),
    );
  }

  Widget _input({required Widget child}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
      ),
      child: child,
    );
  }
}
