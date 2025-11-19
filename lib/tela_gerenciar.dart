// tela_gerenciar.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart'; // Necessário para formatação de moeda
import 'database/db_financeiro.dart'; // Assumindo que este arquivo existe
import 'theme.dart';

// Classe Lancamento (inalterada)
class Lancamento {
  final int id;
  final String descricao;
  final double valor;
  final String tipo; // 'Entrada' ou 'Saída'
  final String categoria;
  final String formaPagamento;
  final String banco;
  final String usuario;
  final String data;

  Lancamento({
    required this.id,
    required this.descricao,
    required this.valor,
    required this.tipo,
    required this.categoria,
    required this.formaPagamento,
    required this.banco,
    required this.usuario,
    required this.data,
  });

  factory Lancamento.fromMap(Map<String, dynamic> map) {
    return Lancamento(
      id: map['id'],
      descricao: map['descricao'],
      valor: map['valor'],
      tipo: map['tipo'],
      categoria: map['categoria'],
      formaPagamento: map['formaPagamento'],
      banco: map['banco'],
      usuario: map['usuario'],
      data: map['data'],
    );
  }
}

class TelaGerenciar extends StatefulWidget {
  const TelaGerenciar({super.key});

  @override
  _TelaGerenciarState createState() => _TelaGerenciarState();
}

class _TelaGerenciarState extends State<TelaGerenciar> {
  late Future<List<Lancamento>> _futureLancamentos;
  final DBFinanceiro dbFinanceiro = DBFinanceiro();
  final NumberFormat _formatter = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');


  @override
  void initState() {
    super.initState();
    _carregarLancamentos();
  }

  void _carregarLancamentos() {
    setState(() {
      _futureLancamentos = dbFinanceiro.getLancamentos().then(
        (list) => list.map((map) => Lancamento.fromMap(map)).toList(),
      );
    });
  }

  double _calcularTotal(List<Lancamento> lancamentos, String tipo) {
    return lancamentos.where((l) => l.tipo == tipo).fold(0, (sum, l) => sum + l.valor);
  }

  void _excluirLancamento(int id) async {
    await dbFinanceiro.deletarLancamento(id);
    _carregarLancamentos();
  }

  void _editarLancamento(Lancamento lancamento) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      backgroundColor: AppTheme.secondarySurface, // Usando a nova cor
      content: Text(
        'Editar lançamento: ${lancamento.descricao} (implementar depois)',
        style: const TextStyle(color: AppTheme.lightText), // Usando a nova cor
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      // AppBar usa o tema, mas definimos o título
      appBar: AppBar(
        title: const Text('Gerenciar Lançamentos'),
      ),
      body: FutureBuilder<List<Lancamento>>(
        future: _futureLancamentos,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(
              child: CircularProgressIndicator(color: AppTheme.primaryBlue), // Usando a nova cor
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Erro ao carregar lançamentos',
                style: TextStyle(color: AppTheme.lightText), // Usando a nova cor
              ),
            );
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(
              child: Text(
                'Nenhum lançamento encontrado.',
                style: TextStyle(color: AppTheme.lightText), // Usando a nova cor
              ),
            );
          }

          final lancamentos = snapshot.data!;
          final totalEntrada = _calcularTotal(lancamentos, 'Entrada');
          final totalSaida = _calcularTotal(lancamentos, 'Saída');

          return Column(
            children: [
              // Card de Totais
              Container(
                color: AppTheme.secondarySurface, // Usando a nova cor
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Text(
                      'Entrada: ${_formatter.format(totalEntrada)}',
                      style: textTheme.bodyLarge?.copyWith(
                        color: const Color(0xFF4CAF50), // Verde Forte
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Saída: ${_formatter.format(totalSaida)}',
                      style: textTheme.bodyLarge?.copyWith(
                        color: const Color(0xFFF44336), // Vermelho Forte
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              
              // Lista de Lançamentos
              Expanded(
                child: ListView.builder(
                  itemCount: lancamentos.length,
                  itemBuilder: (context, index) {
                    final lanc = lancamentos[index];
                    final bool entrada = lanc.tipo == 'Entrada';

                    return Card(
                      color: AppTheme.secondarySurface.withOpacity(0.7), // Usando a nova cor
                      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 2,
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor:
                              entrada ? const Color(0xFF4CAF50).withOpacity(0.2) : const Color(0xFFF44336).withOpacity(0.2),
                          child: Icon(
                            entrada ? Icons.arrow_downward : Icons.arrow_upward,
                            color: entrada ? const Color(0xFF4CAF50) : const Color(0xFFF44336),
                          ),
                        ),
                        title: Text(
                          lanc.descricao,
                          style: textTheme.bodyLarge?.copyWith(color: AppTheme.lightText, fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          // Formatação do valor usando o formatter
                          '${_formatter.format(lanc.valor)}  •  ${lanc.categoria}  •  ${lanc.data.substring(0, 10)}', 
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppTheme.lightText.withOpacity(0.8),
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit),
                              color: AppTheme.primaryBlue, // Usando a nova cor
                              onPressed: () => _editarLancamento(lanc),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete),
                              color: Colors.redAccent,
                              onPressed: () => _excluirLancamento(lanc.id),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}