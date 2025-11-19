// lib/tela_nova_conta.dart
import 'package:flutter/material.dart';
import 'package:flutter_masked_text2/flutter_masked_text2.dart';
import 'package:intl/intl.dart';
import 'database/db_financeiro.dart';
import 'theme.dart';

class TelaNovaConta extends StatefulWidget {
  final VoidCallback? onNavigateToContas;

  const TelaNovaConta({super.key, this.onNavigateToContas});

  @override
  State<TelaNovaConta> createState() => _TelaNovaContaState();
}

class _TelaNovaContaState extends State<TelaNovaConta> {
  final _formKey = GlobalKey<FormState>();
  final DBFinanceiro db = DBFinanceiro();

  final TextEditingController _descricaoController = TextEditingController();
  final MoneyMaskedTextController _valorTotalController =
      MoneyMaskedTextController(
    leftSymbol: 'R\$ ',
    decimalSeparator: ',',
    thousandSeparator: '.',
  );
  final TextEditingController _qtdParcelasController =
      TextEditingController(text: '1');
  final TextEditingController _dataController = TextEditingController();
  final TextEditingController _obsController = TextEditingController();

  DateTime _dataPrimeiroVencimento = DateTime.now();
  List<_ParcelaTemp> _parcelas = [];
  static const String usuarioPadrao = 'default';

  @override
  void initState() {
    super.initState();
    _dataController.text = _formatDate(_dataPrimeiroVencimento);
    // Adicionando listeners para regenerar as parcelas automaticamente
    _valorTotalController.addListener(_gerarParcelas);
    _qtdParcelasController.addListener(_gerarParcelas);
    _descricaoController.addListener(_gerarParcelas);
    _gerarParcelas();
  }

  @override
  void dispose() {
    // Removendo listeners para evitar memory leaks
    _valorTotalController.removeListener(_gerarParcelas);
    _qtdParcelasController.removeListener(_gerarParcelas);
    _descricaoController.removeListener(_gerarParcelas);
    _descricaoController.dispose();
    _valorTotalController.dispose();
    _qtdParcelasController.dispose();
    _dataController.dispose();
    _obsController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime d) => DateFormat('dd/MM/yyyy').format(d);
  String _formatDateForDB(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

  DateTime _addMonths(DateTime date, int monthsToAdd) {
    int year = date.year + ((date.month - 1 + monthsToAdd) ~/ 12);
    int month = ((date.month - 1 + monthsToAdd) % 12) + 1;
    int day = date.day;
    final lastDayOfMonth = DateTime(year, month + 1, 0).day;
    if (day > lastDayOfMonth) day = lastDayOfMonth;
    return DateTime(year, month, day);
  }

  void _gerarParcelas() {
    if (!mounted) return;

    final total = _valorTotalController.numberValue;
    final qtd = int.tryParse(_qtdParcelasController.text) ?? 1;

    if (qtd <= 0 || total <= 0) {
      setState(() => _parcelas = []);
      return;
    }

    final totalCents = (total * 100).round();
    final baseCents = totalCents ~/ qtd;
    final remainder = totalCents - (baseCents * qtd);

    List<_ParcelaTemp> novas = [];
    for (int i = 0; i < qtd; i++) {
      int cents = baseCents + (i == 0 ? remainder : 0);
      double valor = cents / 100.0;
      DateTime venc = _addMonths(_dataPrimeiroVencimento, i);
      novas.add(_ParcelaTemp(
        numero: i + 1,
        valor: valor,
        dataVencimento: venc,
        descricao: _descricaoController.text.trim(),
      ));
    }

    setState(() => _parcelas = novas);
  }

  Future<void> _selecionarDataPrimeiroVencimento(BuildContext ctx) async {
    final pick = await showDatePicker(
      context: ctx,
      initialDate: _dataPrimeiroVencimento,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      locale: const Locale('pt', 'BR'),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: ColorScheme.light(
            primary: AppTheme.primaryBlue,
            onPrimary: Colors.white,
            surface: AppTheme.secondarySurface,
            onSurface: AppTheme.lightText,
          ),
        ),
        child: child ?? const SizedBox.shrink(),
      ),
    );
    if (pick != null) {
      setState(() {
        _dataPrimeiroVencimento = pick;
        _dataController.text = _formatDate(pick);
      });
      _gerarParcelas();
    }
  }

  void _onDataDigitada(String value) {
    try {
      final partes = value.split('/');
      if (partes.length == 3 && partes.every((p) => int.tryParse(p) != null)) {
        final dia = int.parse(partes[0]);
        final mes = int.parse(partes[1]);
        final ano = int.parse(partes[2]);
        final novaData = DateTime(ano, mes, dia);

        if (novaData.year > 1900 && novaData.year < 2100) {
          setState(() {
            _dataPrimeiroVencimento = novaData;
          });
          _gerarParcelas();
        }
      }
    } catch (_) {
      // Ignora erros de parse
    }
  }

  Future<void> _salvarConta() async {
    if (!mounted) return;

    if (!_formKey.currentState!.validate()) return;
    if (_parcelas.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gere pelo menos 1 parcela.')),
      );
      return;
    }

    // CORREÇÃO APLICADA AQUI: Nomes das chaves ajustados para snake_case (conforme db_financeiro.dart)
    final conta = {
      'descricao': _descricaoController.text.trim(),
      'valor_total': _valorTotalController.numberValue, // Era 'valorTotal'
      'qtd_parcelas': int.tryParse(_qtdParcelasController.text) ?? 1, // Era 'qtdParcelas'
      'data_primeiro_vencimento': _formatDateForDB(_dataPrimeiroVencimento), // Era 'dataPrimeiroVencimento'
      'obs': _obsController.text.trim(),
      'usuario': usuarioPadrao,
      'status': 'ativa', // Opcional, pois já tem default no banco, mas bom garantir
    };

    // CORREÇÃO APLICADA AQUI: Nomes das chaves ajustados para snake_case (conforme db_financeiro.dart)
    final parcelas = _parcelas
        .map((p) => {
              'numero_parcela': p.numero, // Era 'numero'
              'valor_parcela': p.valor,   // Era 'valor'
              'data_vencimento': _formatDateForDB(p.dataVencimento), // Era 'dataVencimento'
              'descricao': p.descricao,
              'status': 'pendente',
            })
        .toList();

    try {
      await db.inserirConta(conta, parcelas);
      if (!mounted) return;
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Conta e parcelas salvas com sucesso!')),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao salvar: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBackground,
      appBar: AppBar(
        title: const Text('Nova Conta'),
        backgroundColor: AppTheme.secondarySurface,
        iconTheme: const IconThemeData(color: AppTheme.lightText),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _descricaoController,
                style: const TextStyle(color: AppTheme.lightText),
                decoration: const InputDecoration(labelText: 'Descrição'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Informe a descrição' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _valorTotalController,
                style: const TextStyle(color: AppTheme.lightText),
                decoration: const InputDecoration(labelText: 'Valor Total (R\$)'),
                keyboardType: TextInputType.number,
                validator: (v) {
                  if (_valorTotalController.numberValue <= 0) {
                    return 'Informe um valor maior que zero';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: _qtdParcelasController,
                      style: const TextStyle(color: AppTheme.lightText),
                      decoration:
                          const InputDecoration(labelText: 'Qtd Parcelas'),
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        final n = int.tryParse(v ?? '');
                        if (n == null || n <= 0) return 'Qtd inválida';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 3,
                    child: TextFormField(
                      controller: _dataController,
                      decoration: InputDecoration(
                        labelText: 'Data 1ª Parcela',
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.calendar_today,
                              color: AppTheme.primaryBlue),
                          onPressed: () =>
                              _selecionarDataPrimeiroVencimento(context),
                        ),
                      ),
                      style: const TextStyle(color: AppTheme.lightText),
                      keyboardType: TextInputType.datetime,
                      onChanged: _onDataDigitada,
                      validator: (v) =>
                          (v == null || v.isEmpty) ? 'Informe a data' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _obsController,
                style: const TextStyle(color: AppTheme.lightText),
                decoration:
                    const InputDecoration(labelText: 'OBS (opcional)'),
                maxLines: 2,
              ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerLeft,
                child: Text('Parcelas geradas',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: AppTheme.lightText)),
              ),
              const SizedBox(height: 8),
              _parcelas.isEmpty
                  ? const Text('Nenhuma parcela',
                      style: TextStyle(color: AppTheme.lightText))
                  : ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _parcelas.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 6),
                      itemBuilder: (ctx, i) {
                        final p = _parcelas[i];
                        return Card(
                          color: AppTheme.secondarySurface,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                          child: ListTile(
                            title: Text(
                              'Parcela ${p.numero} - R\$ ${p.valor.toStringAsFixed(2).replaceAll('.', ',')}',
                              style: const TextStyle(
                                  color: AppTheme.lightText,
                                  fontWeight: FontWeight.bold),
                            ),
                            subtitle: Text(
                              'Vence: ${_formatDate(p.dataVencimento)}',
                              style:
                                  const TextStyle(color: AppTheme.lightText),
                            ),
                          ),
                        );
                      },
                    ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.save),
                  label: const Text('Salvar Conta',
                      style: TextStyle(fontSize: 16)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryBlue,
                    foregroundColor: AppTheme.lightText,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    elevation: 4,
                  ),
                  onPressed: _salvarConta,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.manage_accounts),
                  label: const Text('Gerenciar Contas',
                      style: TextStyle(fontSize: 16)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.secondarySurface,
                    foregroundColor: AppTheme.lightText,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    elevation: 2,
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                    widget.onNavigateToContas?.call();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ParcelaTemp {
  final int numero;
  final double valor;
  final DateTime dataVencimento;
  final String? descricao;

  _ParcelaTemp({
    required this.numero,
    required this.valor,
    required this.dataVencimento,
    this.descricao,
  });

  _ParcelaTemp copyWith({
    int? numero,
    double? valor,
    DateTime? dataVencimento,
    String? descricao,
  }) {
    return _ParcelaTemp(
      numero: numero ?? this.numero,
      valor: valor ?? this.valor,
      dataVencimento: dataVencimento ?? this.dataVencimento,
      descricao: descricao ?? this.descricao,
    );
  }
}