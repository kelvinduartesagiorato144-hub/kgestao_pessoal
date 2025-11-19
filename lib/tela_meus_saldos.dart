// lib/tela_meus_saldos.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_masked_text2/flutter_masked_text2.dart';
import 'database/db_configuracoes.dart'; // Assumindo que existe
import 'database/db_financeiro.dart'; // Assumindo que existe
import 'theme.dart'; // Importa as constantes de tema

class TelaMeusSaldos extends StatefulWidget {
  const TelaMeusSaldos({super.key});

  @override
  _TelaMeusSaldosState createState() => _TelaMeusSaldosState();
}

class _TelaMeusSaldosState extends State<TelaMeusSaldos> {
  final DBFinanceiro dbFinanceiro = DBFinanceiro();
  final DBConfiguracoes dbConfig = DBConfiguracoes();

  List<Map<String, dynamic>> _bancos = [];
  List<Map<String, dynamic>> _saldos = [];
  String? _bancoSelecionado;
  final _valorController = MoneyMaskedTextController(
    leftSymbol: 'R\$ ',
    decimalSeparator: ',',
    thousandSeparator: '.',
  );
  double _totalSaldos = 0.0;

  @override
  void initState() {
    super.initState();
    _carregarDados();
  }

  Future<void> _carregarDados() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? usuario = prefs.getString('nome_usuario') ?? 'default';

    final bancos = await dbConfig.getTodos('bancos');
    final saldos = await dbFinanceiro.getSaldos();

    if (mounted) {
      setState(() {
        // Exibe todos os bancos cadastrados (sem filtro por usuário)
        _bancos = bancos;
        // Filtra saldos por usuário atual
        _saldos = saldos.where((s) => s['usuario'] == usuario || s['usuario'] == 'default').toList();
        _calcularTotal();
      });
    }
  }

  void _calcularTotal() {
    _totalSaldos = _saldos.fold(0.0, (soma, item) => soma + (item['saldo'] as num).toDouble());
  }

  Future<void> _salvarSaldo() async {
    if (_bancoSelecionado == null) {
      _mostrarSnack('Selecione um banco!');
      return;
    }
    
    // Se o valor for 0, limpa para não salvar saldo vazio
    if (_valorController.numberValue == 0.0) {
      _mostrarSnack('Informe um valor de saldo válido!');
      return;
    }

    SharedPreferences prefs = await SharedPreferences.getInstance();
    String usuario = prefs.getString('nome_usuario') ?? 'Usuário Padrão';

    double valor = _valorController.numberValue;

    await dbFinanceiro.salvarSaldo(_bancoSelecionado!, valor, usuario);
    if (mounted) {
      _valorController.updateValue(0.0);
      setState(() {
        _bancoSelecionado = null;
      });
      await _carregarDados();
      _mostrarSnack('Saldo salvo com sucesso!');
    }
  }

  void _editarSaldo(Map<String, dynamic> saldo) {
    if (mounted) {
      setState(() {
        _bancoSelecionado = saldo['banco'];
        _valorController.updateValue((saldo['saldo'] as num).toDouble());
      });
    }
  }

  Future<void> _excluirSaldo(int id) async {
    await dbFinanceiro.deletarSaldo(id);
    if (mounted) {
      await _carregarDados();
      _mostrarSnack('Saldo excluído.');
    }
  }

  void _mostrarSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: AppTheme.primaryBlue), // Tema
    );
  }

  // Estilo de decoração do campo de texto
  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: AppTheme.lightText.withOpacity(0.7)),
      enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppTheme.lightText.withOpacity(0.5))),
      focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppTheme.primaryBlue)),
      errorBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.redAccent)),
      focusedErrorBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.red)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBackground, // Tema
      appBar: AppBar(
        title: const Text('Meus Saldos', style: TextStyle(color: AppTheme.lightText)), // Tema
        backgroundColor: AppTheme.secondarySurface, // Tema
        iconTheme: const IconThemeData(color: AppTheme.lightText),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Selecionar banco
            DropdownButtonFormField<String>(
              initialValue: _bancoSelecionado,
              dropdownColor: AppTheme.secondarySurface, // Tema
              style: const TextStyle(color: AppTheme.lightText), // Tema
              decoration: _inputDecoration('Banco'),
              items: _bancos
                  .map((b) => DropdownMenuItem<String>(
                        value: b['nome'].toString(),
                        child: Text(b['nome'], style: const TextStyle(color: AppTheme.lightText)), // Tema
                      ))
                  .toList(),
              onChanged: (valor) => setState(() => _bancoSelecionado = valor),
            ),
            const SizedBox(height: 12),

            // Campo de valor
            TextFormField(
              controller: _valorController,
              style: const TextStyle(color: AppTheme.lightText), // Tema
              decoration: _inputDecoration('Saldo (R\$)'),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),

            // Botão salvar
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.save, color: AppTheme.lightText), // Tema
                label: const Text('Salvar Saldo', style: TextStyle(color: AppTheme.lightText)), // Tema
                onPressed: _salvarSaldo,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryBlue, // Tema
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  elevation: 4,
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Lista de saldos
            Expanded(
              child: _saldos.isEmpty
                  ? const Center(child: Text('Nenhum saldo cadastrado.', style: TextStyle(color: AppTheme.lightText))) // Tema
                  : ListView.builder(
                      itemCount: _saldos.length,
                      itemBuilder: (context, index) {
                        final saldo = _saldos[index];
                        final valorFormatado = 'R\$ ${(saldo['saldo'] as num).toDouble().toStringAsFixed(2).replaceAll('.', ',')}';
                        
                        return Card(
                          color: AppTheme.secondarySurface, // Tema
                          margin: const EdgeInsets.symmetric(vertical: 6),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          child: ListTile(
                            title: Text(
                              saldo['banco'],
                              style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.lightText), // Tema
                            ),
                            subtitle: Text(
                              valorFormatado,
                              style: const TextStyle(fontSize: 16, color: Colors.greenAccent, fontWeight: FontWeight.bold),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit, color: AppTheme.primaryBlue), // Tema
                                  onPressed: () => _editarSaldo(saldo),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete, color: Colors.redAccent),
                                  onPressed: () => _excluirSaldo(saldo['id']),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),

            // Total de saldos
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.secondarySurface, // Tema
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.primaryBlue.withOpacity(0.5)), // Tema
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total Geral:',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.lightText), // Tema
                  ),
                  Text(
                    'R\$ ${_totalSaldos.toStringAsFixed(2).replaceAll('.', ',')}',
                    style: const TextStyle(
                      fontSize: 18,
                      color: Colors.greenAccent,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}