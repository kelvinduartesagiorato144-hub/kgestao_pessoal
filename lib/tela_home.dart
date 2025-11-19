import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'database/db_financeiro.dart';
import 'database/db_configuracoes.dart';
import 'tela_novo.dart';
import 'tela_gerenciar.dart';
import 'tela_meus_saldos.dart';
import 'tela_usuario.dart';
import 'theme.dart';

class TelaHome extends StatefulWidget {
  final String nomeUsuario;
  final Function(int)? onNavigate;

  const TelaHome({super.key, required this.nomeUsuario, this.onNavigate});

  @override
  State<TelaHome> createState() => _TelaHomeState();
}

class _TelaHomeState extends State<TelaHome> {
  double saldoAtual = 0.0;
  double totalSaidas = 0.0;
  double totalEntradas = 0.0;
  bool carregando = true;

  final DBFinanceiro dbFinanceiro = DBFinanceiro();
  final DBConfiguracoes dbConfig = DBConfiguracoes();

  final NumberFormat _formatter =
      NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

  @override
  void initState() {
    super.initState();
    _carregarSaldos();
  }

  Future<void> _carregarSaldos() async {
    if (!mounted) return;
    setState(() => carregando = true);

    try {
      final usuario = widget.nomeUsuario;

      // Total de entradas e saídas
      double entradas = 0.0;
      double saidas = 0.0;

      try {
        entradas = await dbFinanceiro.calcularTotalEntradas(usuario);
        saidas = await dbFinanceiro.calcularTotalSaidas(usuario);
      } catch (_) {}

      // Saldo total (entradas - saídas)
      double saldoLancamentos = entradas - saidas;

      // Saldos adicionais (db_financeiro)
      double saldosFinanceiro = 0.0;
      try {
        final saldosList = await dbFinanceiro.getSaldos();
        saldosFinanceiro = saldosList
            .where((s) => s['usuario'] == usuario || s['usuario'] == 'default')
            .fold<double>(0.0, (acc, s) {
          final val = s['saldo'];
          if (val == null) return acc;
          return acc +
              (val is num ? val.toDouble() : double.tryParse(val.toString()) ?? 0.0);
        });
      } catch (_) {}

      // Saldos em bancos (db_configuracoes)
      double saldosBancos = 0.0;
      try {
        final bancos = await dbConfig.getTodos('bancos');
        saldosBancos = bancos
            .where((b) => b['usuario'] == usuario || b['usuario'] == 'default')
            .fold<double>(0.0, (acc, b) {
          final s = b['saldo'];
          if (s == null) return acc;
          return acc +
              (s is num ? s.toDouble() : double.tryParse(s.toString()) ?? 0.0);
        });
      } catch (_) {}

      if (mounted) {
        setState(() {
          totalEntradas = entradas;
          totalSaidas = saidas;
          saldoAtual = saldoLancamentos + saldosFinanceiro + saldosBancos;
          carregando = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          saldoAtual = 0.0;
          totalEntradas = 0.0;
          totalSaidas = 0.0;
          carregando = false;
        });
      }
    }
  }

  void _abrirNovoLancamento() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TelaNovo(onSalvar: _carregarSaldos),
      ),
    ).then((_) => _carregarSaldos());
  }

  void _abrirGerenciar() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const TelaGerenciar()),
    );
  }

  void _abrirMeusSaldos() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const TelaMeusSaldos()),
    );
  }

  void _trocarUsuario() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => TelaUsuario(
          onUserSet: _carregarSaldos,
        ),
      ),
    );
  }

  Future<void> _alternarTema() async {
    await AppTheme.mostrarSeletorDeCores(context);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.corFundo,
      appBar: AppBar(
        backgroundColor: AppTheme.primaryBlue,
        title: Text(
          'Olá, ${widget.nomeUsuario}',
          style: const TextStyle(color: Colors.white),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.color_lens, color: Colors.white),
            tooltip: 'Alterar Cores',
            onPressed: _alternarTema,
          ),
        ],
      ),
      body: carregando
          ? Center(child: CircularProgressIndicator(color: AppTheme.primaryBlue))
          : _buildConteudoHome(),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppTheme.primaryBlue,
        onPressed: _trocarUsuario,
        tooltip: 'Trocar Usuário',
        child: const Icon(Icons.switch_account, color: Colors.white),
      ),
    );
  }

  Widget _buildConteudoHome() {
    return RefreshIndicator(
      onRefresh: _carregarSaldos,
      color: AppTheme.primaryBlue,
      backgroundColor: AppTheme.corFundo,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _buildSaldoCard(),
            const SizedBox(height: 30),
            _botaoPrincipal(
              texto: 'Novo Lançamento',
              icone: Icons.add_circle_outline,
              onPressed: _abrirNovoLancamento,
            ),
            const SizedBox(height: 20),
            _botaoPrincipal(
              texto: 'Gerenciar',
              icone: Icons.manage_accounts,
              onPressed: _abrirGerenciar,
            ),
            const SizedBox(height: 20),
            _botaoPrincipal(
              texto: 'Meus Saldos',
              icone: Icons.account_balance_wallet,
              onPressed: _abrirMeusSaldos,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSaldoCard() {
    return Container(
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: AppTheme.corCartao,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade300),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.25),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Saldo Total Atual',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppTheme.corTexto,
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _formatter.format(saldoAtual),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.bold,
              color: saldoAtual >= 0
                  ? const Color(0xFF2E7D32)
                  : const Color(0xFFD32F2F),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _infoCardMini(
                titulo: 'Entradas',
                valor: _formatter.format(totalEntradas),
                cor: const Color(0xFF2E7D32),
              ),
              _infoCardMini(
                titulo: 'Saídas',
                valor: _formatter.format(totalSaidas),
                cor: const Color(0xFFD32F2F),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoCardMini({required String titulo, required String valor, required Color cor}) {
    return Column(
      children: [
        Text(
          titulo,
          style: TextStyle(
            color: AppTheme.corTexto,
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          valor,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: cor,
          ),
        ),
      ],
    );
  }

  Widget _botaoPrincipal({
    required String texto,
    required IconData icone,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.primaryBlue,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 3,
        ),
        icon: Icon(icone, size: 26, color: Colors.white),
        label: Text(
          texto,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        onPressed: onPressed,
      ),
    );
  }
}
