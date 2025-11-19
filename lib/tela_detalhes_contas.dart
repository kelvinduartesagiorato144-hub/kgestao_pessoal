// lib/tela_detalhes_contas.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'database/db_financeiro.dart';
import 'database/db_configuracoes.dart';
import 'theme.dart';

class TelaDetalhesContas extends StatefulWidget {
  final int idConta;
  const TelaDetalhesContas({super.key, required this.idConta});

  @override
  State<TelaDetalhesContas> createState() => _TelaDetalhesContasState();
}

class _TelaDetalhesContasState extends State<TelaDetalhesContas> {
  final DBFinanceiro db = DBFinanceiro();
  final DBConfiguracoes dbConfig = DBConfiguracoes();

  Map<String, dynamic>? conta;
  List<Map<String, dynamic>> parcelas = [];
  bool _loading = true;

  // Formatadores
  final DateFormat _df = DateFormat('dd/MM/yyyy');
  final NumberFormat _nf =
      NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  // 🔹 Carrega os dados. showLoading=false evita que a tela pisque ao atualizar
  Future<void> _carregar({bool showLoading = true}) async {
    if (mounted && showLoading) setState(() => _loading = true);
    
    conta = await db.getContaPorId(widget.idConta);
    parcelas = await db.getParcelasPorConta(widget.idConta);
    
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _editarParcela(Map<String, dynamic> parcela) async {
    final valorCtrl = TextEditingController(
        text: (parcela['valor_parcela'] as num)
            .toDouble()
            .toStringAsFixed(2)
            .replaceAll('.', ','));
    DateTime dataVenc =
        DateTime.tryParse(parcela['data_vencimento']) ?? DateTime.now();

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: AppTheme.secondarySurface,
            title: const Text('Editar parcela',
                style: TextStyle(color: AppTheme.lightText)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: valorCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Valor da parcela',
                    labelStyle:
                        TextStyle(color: AppTheme.lightText.withOpacity(0.7)),
                    enabledBorder: UnderlineInputBorder(
                        borderSide: BorderSide(
                            color: AppTheme.lightText.withOpacity(0.5))),
                    focusedBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: AppTheme.primaryBlue)),
                  ),
                  style: const TextStyle(color: AppTheme.lightText),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Vencimento: ${_df.format(dataVenc)}',
                        style: const TextStyle(color: AppTheme.lightText)),
                    IconButton(
                      icon: Icon(Icons.date_range, color: AppTheme.primaryBlue),
                      onPressed: () async {
                        final pick = await showDatePicker(
                          context: ctx,
                          initialDate: dataVenc,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                          builder: (c, child) => Theme(
                            data: Theme.of(context).copyWith(
                              colorScheme: ColorScheme.dark(
                                primary: AppTheme.primaryBlue,
                                onPrimary: AppTheme.lightText,
                                surface: AppTheme.secondarySurface,
                                onSurface: AppTheme.lightText,
                              ),
                            ),
                            child: child ?? const SizedBox.shrink(),
                          ),
                        );
                        if (pick != null) {
                          setDialogState(() {
                            dataVenc = pick;
                          });
                        }
                      },
                    ),
                  ],
                )
              ],
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancelar',
                      style: TextStyle(color: AppTheme.lightText))),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryBlue),
                onPressed: () async {
                  final novoValor = double.tryParse(
                          valorCtrl.text.replaceAll(',', '.')) ??
                      0.0;
                  await db.atualizarParcela(
                      parcela['id'], novoValor, dataVenc.toIso8601String());
                  if (mounted) {
                    Navigator.pop(ctx);
                    await _carregar(showLoading: false);
                  }
                },
                child: const Text('Salvar'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _marcarComoPaga(Map<String, dynamic> parcela) async {
    final bancos = await dbConfig.listarNomes('bancos');
    final formas = await dbConfig.listarNomes('formas_pagamento');

    String? bancoSel;
    String? formaSel;

    if (!mounted) return;

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: AppTheme.secondarySurface,
          title: const Text('Confirmar pagamento',
              style: TextStyle(color: AppTheme.lightText)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Escolha o banco e forma de pagamento:',
                  style: TextStyle(color: AppTheme.lightText)),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                decoration: InputDecoration(
                  labelText: 'Banco',
                  labelStyle:
                      TextStyle(color: AppTheme.lightText.withOpacity(0.7)),
                  enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(
                          color: AppTheme.lightText.withOpacity(0.5))),
                  focusedBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: AppTheme.primaryBlue)),
                ),
                style: const TextStyle(color: AppTheme.lightText),
                dropdownColor: AppTheme.secondarySurface,
                items: bancos.map<DropdownMenuItem<String>>((b) {
                  return DropdownMenuItem(
                      value: b,
                      child: Text(b,
                          style: const TextStyle(color: AppTheme.lightText)));
                }).toList(),
                onChanged: (v) => bancoSel = v,
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                decoration: InputDecoration(
                  labelText: 'Forma de pagamento',
                  labelStyle:
                      TextStyle(color: AppTheme.lightText.withOpacity(0.7)),
                  enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(
                          color: AppTheme.lightText.withOpacity(0.5))),
                  focusedBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: AppTheme.primaryBlue)),
                ),
                style: const TextStyle(color: AppTheme.lightText),
                dropdownColor: AppTheme.secondarySurface,
                items: formas.map<DropdownMenuItem<String>>((f) {
                  return DropdownMenuItem(
                      value: f,
                      child: Text(f,
                          style: const TextStyle(color: AppTheme.lightText)));
                }).toList(),
                onChanged: (v) => formaSel = v,
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancelar',
                    style: TextStyle(color: AppTheme.lightText))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryBlue),
              onPressed: () {
                if (bancoSel != null && formaSel != null) {
                  Navigator.pop(ctx, true);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text('Selecione banco e forma de pagamento')));
                }
              },
              child: const Text('Confirmar'),
            ),
          ],
        );
      },
    );

    if (confirmar == true && bancoSel != null && formaSel != null) {
      await db.marcarParcelaComoPaga(
        parcela['id'],
        bancoSel!,
        formaSel!,
        (parcela['valor_parcela'] as num).toDouble(),
        conta?['descricao'] ?? '',
      );
      
      if (mounted) {
        // 🔹 Atualiza a lista. Como o status mudou para 'pago', 
        // a função _corStatus retornará VERDE e pintará a bolinha.
        await _carregar(showLoading: false);
        
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Parcela marcada como paga')));
      }
    }
  }

  // 🔹 Lógica das Cores: Verde se pago, Vermelho se vencida, Amarelo se pendente
  Color _corStatus(String status) {
    switch (status) {
      case 'pago':
        return Colors.green; // ✅ É aqui que garante a cor verde
      case 'pendente':
        final dataVenc = DateTime.tryParse(parcelas.firstWhere(
                    (p) => p['status'] == 'pendente')['data_vencimento']) ??
                DateTime.now().add(const Duration(days: 1));
        if (dataVenc.isBefore(DateTime.now())) return Colors.redAccent;
        return Colors.amber;
      default:
        return Colors.redAccent;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBackground,
      appBar: AppBar(
        title: Text(conta?['descricao'] ?? 'Detalhes da conta',
            style: const TextStyle(color: AppTheme.lightText)),
        backgroundColor: AppTheme.secondarySurface,
        iconTheme: const IconThemeData(color: AppTheme.lightText),
      ),
      body: _loading
          ? Center(
              child: CircularProgressIndicator(color: AppTheme.primaryBlue))
          : Padding(
              padding: const EdgeInsets.all(12),
              child: ListView.builder(
                itemCount: parcelas.length,
                itemBuilder: (ctx, i) {
                  final p = parcelas[i];
                  
                  // 🔹 Calcula a cor baseado no status atual
                  final statusCor = _corStatus(p['status']); 
                  
                  final valorParcela = (p['valor_parcela'] as num).toDouble();

                  String statusText =
                      p['status'] == 'pago' ? 'Pago' : 'Pendente';
                  
                  if (p['status'] == 'pendente') {
                    final dataVenc = DateTime.tryParse(p['data_vencimento']);
                    if (dataVenc != null &&
                        dataVenc.isBefore(DateTime.now())) {
                      statusText = 'Vencida';
                    }
                  }

                  return Card(
                    color: AppTheme.secondarySurface,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    child: ListTile(
                      // 🔹 AQUI ESTÁ A BOLINHA COM O NÚMERO
                      leading: CircleAvatar(
                        // Fundo usa a cor do status (Verde se pago)
                        backgroundColor: statusCor.withOpacity(0.2),
                        child: Text('${i + 1}',
                            style: TextStyle(
                                // Texto usa a cor do status (Verde se pago)
                                color: statusCor, 
                                fontWeight: FontWeight.bold)),
                      ),
                      title: Text(
                        _nf.format(valorParcela),
                        style: const TextStyle(
                            color: AppTheme.lightText,
                            fontWeight: FontWeight.bold),
                      ),
                      subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                'Vencimento: ${_df.format(DateTime.tryParse(p['data_vencimento']) ?? DateTime.now())}',
                                style: const TextStyle(
                                    color: AppTheme.lightText)),
                            Text('Status: $statusText',
                                style: TextStyle(
                                    color: statusCor, // Texto do status também fica verde
                                    fontWeight: FontWeight.w500)),
                          ]),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                              icon: Icon(Icons.edit,
                                  color: AppTheme.primaryBlue),
                              onPressed: () => _editarParcela(p)),
                          
                          if (p['status'] != 'pago')
                            IconButton(
                                icon: const Icon(Icons.check_circle,
                                    color: Colors.green),
                                onPressed: () => _marcarComoPaga(p)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}