// 📁 lib/tela_novo.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'database/db_financeiro.dart';
import 'database/db_configuracoes.dart';
import 'theme.dart';

class TelaNovo extends StatefulWidget {
  final VoidCallback onSalvar;

  const TelaNovo({super.key, required this.onSalvar});

  @override
  _TelaNovoState createState() => _TelaNovoState();
}

class _TelaNovoState extends State<TelaNovo> {
  final _formKey = GlobalKey<FormState>();
  final _descricaoController = TextEditingController();
  final _valorController = TextEditingController();

  String _tipoSelecionado = 'Entrada';
  String? _categoriaSelecionada;
  String? _formaPagamentoSelecionada;
  String? _bancoSelecionado;

  List<String> tipos = ['Entrada', 'Saída'];
  List<String> categorias = [];
  List<String> formasPagamento = [];
  List<String> bancos = [];

  final dbConfig = DBConfiguracoes();
  final dbFinanceiro = DBFinanceiro();

  @override
  void initState() {
    super.initState();
    _carregarDados();
  }

  @override
  void dispose() {
    _descricaoController.dispose();
    _valorController.dispose();
    super.dispose();
  }

  // 🔹 Carrega categorias, bancos e formas de pagamento
  Future<void> _carregarDados() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String usuario = prefs.getString('nome_usuario') ?? 'default';

    final listaCategorias = await dbConfig.getTodos('categorias');
    final listaFormas = await dbConfig.getTodos('formas_pagamento');
    final listaBancos = await dbConfig.getTodos('bancos');

    if (mounted) {
      setState(() {
        categorias = listaCategorias
            .where((c) => c['usuario'] == usuario || c['usuario'] == 'default')
            .map<String>((c) => c['nome'].toString())
            .toList();

        formasPagamento = listaFormas
            .where((f) => f['usuario'] == usuario || f['usuario'] == 'default')
            .map<String>((f) => f['nome'].toString())
            .toList();

        bancos = listaBancos
            .where((b) => b['usuario'] == usuario || b['usuario'] == 'default')
            .map<String>((b) => b['nome'].toString())
            .toList();
      });
    }
  }

  // 🔹 Valida e salva lançamento
  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;

    if (_categoriaSelecionada == null ||
        _formaPagamentoSelecionada == null ||
        _bancoSelecionado == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor, preencha todos os campos!'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    SharedPreferences prefs = await SharedPreferences.getInstance();
    String usuario = prefs.getString('nome_usuario') ?? 'default';
    double? valor = double.tryParse(_valorController.text.replaceAll(',', '.'));

    if (valor == null || valor <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Valor inválido ou zero!'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    // 🔸 Se for uma saída, verificar se há saldo suficiente
    if (_tipoSelecionado == 'Saída') {
      double saldoAtual = await dbFinanceiro.calcularTotalSaldos(usuario);
      if (saldoAtual < valor) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Saldo insuficiente! Seu saldo atual é de R\$ ${saldoAtual.toStringAsFixed(2)}.',
            ),
            backgroundColor: Colors.redAccent,
          ),
        );
        return;
      }
    }

    // 🔸 Inserção do lançamento no banco
    await dbFinanceiro.inserirLancamento({
      'descricao': _descricaoController.text.trim(),
      'valor': valor,
      'tipo': _tipoSelecionado,
      'categoria': _categoriaSelecionada!,
      'formaPagamento': _formaPagamentoSelecionada!,
      'banco': _bancoSelecionado!,
      'usuario': usuario,
      'data': DateTime.now().toIso8601String(),
    });

    widget.onSalvar();
    if (mounted) Navigator.pop(context);
  }

  // 🎨 Estilo do campo de texto
  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: AppTheme.lightText.withOpacity(0.7)),
      enabledBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: AppTheme.lightText.withOpacity(0.5)),
      ),
      focusedBorder: const UnderlineInputBorder(
        borderSide: BorderSide(color: AppTheme.primaryBlue),
      ),
      errorBorder: const UnderlineInputBorder(
        borderSide: BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: const UnderlineInputBorder(
        borderSide: BorderSide(color: Colors.red),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBackground,
      appBar: AppBar(
        title: const Text('Novo Lançamento',
            style: TextStyle(color: AppTheme.lightText)),
        backgroundColor: AppTheme.secondarySurface,
        iconTheme: const IconThemeData(color: AppTheme.lightText),
      ),
      body: categorias.isEmpty && bancos.isEmpty && formasPagamento.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Text(
                  'Cadastre categorias, formas de pagamento e bancos primeiro na aba Configuração.',
                  style: const TextStyle(
                    color: AppTheme.lightText,
                    fontSize: 16,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    _campoTexto(
                      controller: _descricaoController,
                      label: 'Descrição',
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Informe a descrição' : null,
                    ),
                    const SizedBox(height: 16),
                    _campoTexto(
                      controller: _valorController,
                      label: 'Valor (R\$)',
                      tipo: const TextInputType.numberWithOptions(decimal: true),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Informe o valor';
                        if (double.tryParse(v.replaceAll(',', '.')) == null) {
                          return 'Valor inválido';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    _dropDown(
                      label: 'Tipo',
                      valor: _tipoSelecionado,
                      itens: tipos,
                      onChanged: (v) => setState(() => _tipoSelecionado = v!),
                    ),
                    const SizedBox(height: 16),
                    _dropDown(
                      label: 'Categoria',
                      valor: _categoriaSelecionada,
                      itens: categorias,
                      validator: (v) =>
                          v == null ? 'Selecione a categoria' : null,
                      onChanged: (v) => setState(() => _categoriaSelecionada = v),
                    ),
                    const SizedBox(height: 16),
                    _dropDown(
                      label: 'Forma de Pagamento',
                      valor: _formaPagamentoSelecionada,
                      itens: formasPagamento,
                      validator: (v) =>
                          v == null ? 'Selecione a forma de pagamento' : null,
                      onChanged: (v) =>
                          setState(() => _formaPagamentoSelecionada = v),
                    ),
                    const SizedBox(height: 16),
                    _dropDown(
                      label: 'Banco',
                      valor: _bancoSelecionado,
                      itens: bancos,
                      validator: (v) => v == null ? 'Selecione o banco' : null,
                      onChanged: (v) => setState(() => _bancoSelecionado = v),
                    ),
                    const SizedBox(height: 30),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _salvar,
                        icon: const Icon(Icons.save_alt,
                            color: AppTheme.lightText),
                        label: const Text(
                          'Salvar Lançamento',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.lightText,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryBlue,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  // === Widgets reutilizáveis ===
  Widget _campoTexto({
    required TextEditingController controller,
    required String label,
    String? Function(String?)? validator,
    TextInputType tipo = TextInputType.text,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: tipo,
      style: const TextStyle(color: AppTheme.lightText),
      decoration: _inputDecoration(label),
      validator: validator,
    );
  }

  Widget _dropDown({
    required String label,
    required List<String> itens,
    String? valor,
    Function(String?)? onChanged,
    String? Function(String?)? validator,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: valor,
      validator: validator,
      dropdownColor: AppTheme.secondarySurface,
      style: const TextStyle(color: AppTheme.lightText),
      decoration: _inputDecoration(label),
      items: itens
          .map((item) => DropdownMenuItem(
                value: item,
                child: Text(item,
                    style: const TextStyle(color: AppTheme.lightText)),
              ))
          .toList(),
      onChanged: onChanged,
    );
  }
}
