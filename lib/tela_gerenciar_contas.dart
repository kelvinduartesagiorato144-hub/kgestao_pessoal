// lib/tela_gerenciar_contas.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'database/db_financeiro.dart'; // Assumindo que este arquivo existe
import 'tela_detalhes_contas.dart'; // Assumindo que este arquivo existe
import 'tela_nova_conta.dart'; // Assumindo que este arquivo existe
import 'theme.dart';

class TelaGerenciarContas extends StatefulWidget {
  const TelaGerenciarContas({super.key});

  @override
  State<TelaGerenciarContas> createState() => _TelaGerenciarContasState();
}

class _TelaGerenciarContasState extends State<TelaGerenciarContas> {
  final DBFinanceiro db = DBFinanceiro();
  List<Map<String, dynamic>> _contas = [];
  bool _loading = true;
  DateTime? _filterFrom;
  DateTime? _filterTo;
  double totalVencida = 0.0;
  double totalAPagar = 0.0;
  
  // Formatadores
  final DateFormat _df = DateFormat('dd/MM/yyyy');
  final NumberFormat _nf = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar({bool showLoading = true}) async {
    if (showLoading) setState(() => _loading = true);
    // Assumindo 'default' ou pegando o usuário da sessão, se necessário.
    const usuario = 'default'; 

    final mapas = await db.calcularTotaisContas(usuario);
    if (mounted) {
      setState(() {
        totalVencida = mapas['vencidas'] ?? 0.0;
        totalAPagar = mapas['a_pagar'] ?? 0.0;
      });
    }

    final contas = await db.getContas(usuario);

    List<Map<String, dynamic>> filtradas = contas.where((c) {
      if (_filterFrom == null && _filterTo == null) return true;
      DateTime? d = DateTime.tryParse(c['data_primeiro_vencimento']);
      if (d == null) return false;
      
      // Ajuste: Para data inicial (FROM), consideramos o início do dia.
      if (_filterFrom != null && d.isBefore(_filterFrom!)) return false;
      
      // Ajuste: Para data final (TO), consideramos o final do dia.
      if (_filterTo != null) {
          final filterToEOD = _filterTo!.add(const Duration(days: 1)); // Próximo dia
          if (d.isAfter(filterToEOD)) return false;
      }
      return true;
    }).toList();

    if (mounted) {
      setState(() {
        _contas = filtradas;
        _loading = false;
      });
    }
  }

  Future<void> _abrirFiltroData(BuildContext ctx, {required bool isFrom}) async {
    final initial = isFrom ? (_filterFrom ?? DateTime.now()) : (_filterTo ?? DateTime.now());
    final pick = await showDatePicker(
      context: ctx,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      // Aplicando o novo esquema de cores no DatePicker
      builder: (c, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: ColorScheme.dark(
            primary: AppTheme.primaryBlue, // Cor principal do tema
            onPrimary: AppTheme.lightText, // Cor do texto no botão principal
            surface: AppTheme.secondarySurface, // Cor do fundo do picker
            onSurface: AppTheme.lightText, // Cor do texto/números no picker
          ),
          textTheme: Theme.of(context).textTheme.copyWith(
              bodyLarge: TextStyle(color: AppTheme.lightText),
              bodyMedium: TextStyle(color: AppTheme.lightText)
          ), dialogTheme: DialogThemeData(backgroundColor: AppTheme.secondarySurface),
        ),
        child: child ?? const SizedBox.shrink(),
      ),
    );

    if (pick != null) {
      // Garantindo que a hora seja 00:00:00 para o filtro FROM e 23:59:59 para TO (logicamente tratado no _carregar)
      final newDate = DateTime(pick.year, pick.month, pick.day);
      
      if (mounted) {
        setState(() {
          if (isFrom) {
            _filterFrom = newDate;
          } else {
            _filterTo = newDate;
          }
        });
        await _carregar();
      }
    }
  }

  Future<void> _limparFiltro() async {
    if (mounted) {
      setState(() {
        _filterFrom = null;
        _filterTo = null;
      });
      await _carregar();
    }
  }

  // Corrigindo uso das constantes de cor
  Color _corConta(Map<String, dynamic> conta, List<Map<String, dynamic>> parcelas) {
    final totalParcelas = parcelas.length;
    final pagas = parcelas.where((p) => p['status'] == 'pago').length;
    final pendentes = parcelas.where((p) => p['status'] == 'pendente').toList();
    final existeVencida = pendentes.any((p) {
      final dt = DateTime.tryParse(p['data_vencimento']);
      if (dt == null) return false;
      return dt.isBefore(DateTime.now());
    });

    if (pagas == totalParcelas && totalParcelas > 0) return Colors.green; // Totalmente paga
    if (existeVencida) return Colors.redAccent; // Vencida
    if (pendentes.isNotEmpty) return Colors.amber; // A pagar
    return AppTheme.lightText; // Cor neutra se não houver parcelas
  }

  Future<Map<String, dynamic>> _infoResumoConta(Map<String, dynamic> conta) async {
    final parcelas = await db.getParcelasPorConta(conta['id'] as int);
    double pendente = 0.0;
    DateTime? next;
    for (var p in parcelas) {
      if (p['status'] == 'pendente') {
        final v = p['valor_parcela'];
        pendente += (v is num) ? v.toDouble() : double.tryParse(v.toString()) ?? 0.0;
        final dt = DateTime.tryParse(p['data_vencimento']);
        if (dt != null) {
          // Buscamos o próximo vencimento pendente que ainda não venceu (ou o mais próximo)
          if (dt.isAfter(DateTime.now().subtract(const Duration(hours: 24)))) {
             if (next == null || dt.isBefore(next)) next = dt;
          } else if (next == null) {
             // Caso só haja parcelas vencidas, pega a mais antiga delas para mostrar
             if (next == null || dt.isBefore(next)) next = dt;
          }
        }
      }
    }
    return {'parcelas': parcelas, 'pendente': pendente, 'next': next};
  }

  Future<void> _confirmDelete(Map<String, dynamic> conta) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.secondarySurface, // Usando a nova cor de fundo
        title: const Text('Excluir conta', style: TextStyle(color: AppTheme.lightText)), // Nova cor da letra
        content: const Text('Deseja realmente excluir essa conta e todas as parcelas?', style: TextStyle(color: AppTheme.lightText)), // Nova cor da letra
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), 
            child: const Text('Cancelar', style: TextStyle(color: AppTheme.lightText))), // Nova cor da letra
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), 
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryBlue), // Nova cor do botão
            child: const Text('Excluir')),
        ],
      ),
    );

    if (ok == true) {
      await db.deletarConta(conta['id'] as int);
      await _carregar();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Conta excluída')));
    }
  }

  Future<void> _editarContaModal(Map<String, dynamic> conta) async {
    final descCtrl = TextEditingController(text: conta['descricao']);
    final obsCtrl = TextEditingController(text: conta['obs'] ?? '');
    await showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: AppTheme.secondarySurface, // Usando a nova cor de fundo
          title: const Text('Editar conta', style: TextStyle(color: AppTheme.lightText)), // Nova cor da letra
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: descCtrl, 
                decoration: InputDecoration(
                  labelText: 'Descrição', 
                  labelStyle: TextStyle(color: AppTheme.lightText.withOpacity(0.7)),
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppTheme.lightText.withOpacity(0.5))),
                  focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppTheme.primaryBlue)),
                ),
                style: const TextStyle(color: AppTheme.lightText),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: obsCtrl, 
                decoration: InputDecoration(
                  labelText: 'OBS',
                  labelStyle: TextStyle(color: AppTheme.lightText.withOpacity(0.7)),
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppTheme.lightText.withOpacity(0.5))),
                  focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppTheme.primaryBlue)),
                ),
                style: const TextStyle(color: AppTheme.lightText),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), 
              child: const Text('Cancelar', style: TextStyle(color: AppTheme.lightText))), // Nova cor da letra
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryBlue), // Nova cor do botão
              onPressed: () async {
                final dbClient = await db.database;
                await dbClient.update(
                  'contas',
                  {'descricao': descCtrl.text.trim(), 'obs': obsCtrl.text.trim()},
                  where: 'id = ?',
                  whereArgs: [conta['id']],
                );
                if (mounted) {
                   Navigator.pop(ctx);
                   await _carregar();
                   ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Conta atualizada')));
                }
              },
              child: const Text('Salvar'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildContaTile(Map<String, dynamic> conta) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _infoResumoConta(conta),
      builder: (ctx, snap) {
        if (!snap.hasData) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Center(child: CircularProgressIndicator(color: AppTheme.primaryBlue)), // Nova cor
          );
        }

        final parcelas = snap.data!['parcelas'] as List<Map<String, dynamic>>;
        final pendente = snap.data!['pendente'] as double;
        final next = snap.data!['next'] as DateTime?;
        final cor = _corConta(conta, parcelas);
        final totalGeral = (conta['valor_total'] as num).toDouble();

        return Card(
          color: AppTheme.secondarySurface.withOpacity(0.9), // Nova cor do card
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 2,
          margin: const EdgeInsets.symmetric(vertical: 6),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(radius: 22, backgroundColor: cor.withOpacity(0.2), child: Icon(Icons.receipt_long, color: cor)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(conta['descricao'] ?? '-', style: const TextStyle(color: AppTheme.lightText, fontWeight: FontWeight.bold, fontSize: 16)), // Nova cor da letra
                      const SizedBox(height: 4),
                      Text('Total: ${_nf.format(totalGeral)}', style: const TextStyle(color: AppTheme.lightText)), // Nova cor da letra + formatação
                      if (next != null) Text('Próx. vencimento: ${_df.format(next)}', style: const TextStyle(color: AppTheme.lightText)), // Nova cor da letra
                      const SizedBox(height: 4),
                      Text('Pendente: ${_nf.format(pendente)}', style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.w500)), // Cor amarela para pendente
                    ],
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(icon: Icon(Icons.edit, color: AppTheme.primaryBlue), onPressed: () => _editarContaModal(conta)), // Nova cor do botão
                    IconButton(icon: const Icon(Icons.delete, color: Colors.redAccent), onPressed: () => _confirmDelete(conta)),
                    IconButton(
                      icon: const Icon(Icons.open_in_new, color: AppTheme.lightText), // Nova cor do ícone
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => TelaDetalhesContas(idConta: conta['id'] as int)),
                        );
                        await _carregar();
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBackground, // Nova cor de fundo
      appBar: AppBar(
        title: const Text('Gerenciar Contas', style: TextStyle(color: AppTheme.lightText)), // Nova cor da letra
        backgroundColor: AppTheme.secondarySurface, // Nova cor do AppBar
        actions: [
          IconButton(icon: const Icon(Icons.add, color: AppTheme.lightText), onPressed: () async { // Nova cor do ícone
            await Navigator.push(context, MaterialPageRoute(builder: (_) => const TelaNovaConta()));
            await _carregar();
          }),
          IconButton(icon: const Icon(Icons.refresh, color: AppTheme.lightText), onPressed: () => _carregar()), // Nova cor do ícone
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            // Card de Totais
            Card(
              color: AppTheme.secondarySurface, // Nova cor do card
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Total Vencida', style: TextStyle(color: AppTheme.lightText)), // Nova cor da letra
                      const SizedBox(height: 6),
                      Text(_nf.format(totalVencida), style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)), // Formatação
                    ])),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Total a pagar', style: TextStyle(color: AppTheme.lightText)), // Nova cor da letra
                      const SizedBox(height: 6),
                      Text(_nf.format(totalAPagar), style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold)), // Formatação
                    ])),
                    // Botão de Filtro
                    IconButton(icon: const Icon(Icons.filter_alt, color: AppTheme.lightText), onPressed: () { // Nova cor do ícone
                      showModalBottomSheet(
                        context: context,
                        backgroundColor: AppTheme.secondarySurface, // Nova cor de fundo do Modal
                        builder: (ctx) {
                          return Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ListTile(
                                  title: const Text('Data inicial', style: TextStyle(color: AppTheme.lightText)), // Nova cor da letra
                                  subtitle: Text(_filterFrom == null ? 'Nenhuma' : _df.format(_filterFrom!), style: const TextStyle(color: AppTheme.lightText)), // Nova cor da letra
                                  trailing: IconButton(icon: Icon(Icons.date_range, color: AppTheme.primaryBlue), onPressed: () { // Nova cor do ícone
                                    _abrirFiltroData(context, isFrom: true);
                                    Navigator.pop(ctx);
                                  }),
                                ),
                                ListTile(
                                  title: const Text('Data final', style: TextStyle(color: AppTheme.lightText)), // Nova cor da letra
                                  subtitle: Text(_filterTo == null ? 'Nenhuma' : _df.format(_filterTo!), style: const TextStyle(color: AppTheme.lightText)), // Nova cor da letra
                                  trailing: IconButton(icon: Icon(Icons.date_range, color: AppTheme.primaryBlue), onPressed: () { // Nova cor do ícone
                                    _abrirFiltroData(context, isFrom: false);
                                    Navigator.pop(ctx);
                                  }),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: ElevatedButton(onPressed: _limparFiltro, 
                                        style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryBlue), 
                                        child: const Text('Limpar'))
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: ElevatedButton(onPressed: () { 
                                        Navigator.pop(ctx); 
                                        _carregar(); 
                                      }, 
                                      style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryBlue),
                                      child: const Text('Aplicar'))
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                              ],
                            ),
                          );
                        },
                      );
                    }),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Lista de Contas
            Expanded(
              child: _loading
                  ? Center(child: CircularProgressIndicator(color: AppTheme.primaryBlue))
                  : _contas.isEmpty
                      ? const Center(child: Text('Nenhuma conta encontrada.', style: TextStyle(color: AppTheme.lightText))) // Nova cor da letra
                      : RefreshIndicator(
                            onRefresh: _carregar,
                            color: AppTheme.primaryBlue, // Nova cor do RefreshIndicator
                            child: ListView.builder(
                              itemCount: _contas.length,
                              itemBuilder: (ctx, i) => _buildContaTile(_contas[i]),
                            ),
                          ),
            ),
          ],
        ),
      ),
    );
  }
}