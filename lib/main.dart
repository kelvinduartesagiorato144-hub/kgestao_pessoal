import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:convex_bottom_bar/convex_bottom_bar.dart' as cb;

import 'tela_usuario.dart';
import 'tela_home.dart';
import 'tela_gerenciar_contas.dart';
import 'tela_configuracao.dart';
import 'theme.dart';

void main() {
  runApp(const AppApp());
}

class AppApp extends StatefulWidget {
  const AppApp({super.key});

  @override
  AppAppState createState() => AppAppState();
}

class AppAppState extends State<AppApp> {
  bool _isLoading = true;
  bool _primeiraVez = true;
  String _nomeUsuario = '';

  @override
  void initState() {
    super.initState();
    _checkPrimeiraVez();
  }

  Future<void> _checkPrimeiraVez() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    bool primeiraVez = prefs.getBool('primeira_vez') ?? true;
    String? nome = prefs.getString('nome_usuario');

    if (mounted) {
      setState(() {
        _primeiraVez = primeiraVez;
        _nomeUsuario = nome ?? '';
        _isLoading = false;
      });
    }
  }

  void _onUserSet() {
    _checkPrimeiraVez();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.theme,
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [
          Locale('pt', 'BR'),
        ],
        home: Scaffold(
          body: Center(
            child: CircularProgressIndicator(
              color: AppTheme.primaryBlue,
            ),
          ),
        ),
      );
    }

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.theme,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('pt', 'BR'),
      ],
      locale: const Locale('pt', 'BR'),
      home: _primeiraVez
          ? TelaUsuario(onUserSet: _onUserSet)
          : TelaPrincipal(nomeUsuario: _nomeUsuario),
    );
  }
}

// =======================================================
//  📱 Tela Principal com ConvexAppBar
// =======================================================
class TelaPrincipal extends StatefulWidget {
  final String nomeUsuario;

  const TelaPrincipal({super.key, required this.nomeUsuario});

  @override
  State<TelaPrincipal> createState() => _TelaPrincipalState();
}

class _TelaPrincipalState extends State<TelaPrincipal> {
  int _indiceAtual = 0;

  void _mudarAba(int index) {
    setState(() {
      _indiceAtual = index;
    });
  }

  late final List<Widget> _telas;

  @override
  void initState() {
    super.initState();

    _telas = [
      TelaHome(
        nomeUsuario: widget.nomeUsuario,
        onNavigate: _mudarAba,
      ),
      const TelaGerenciarContas(),
      const TelaConfiguracao(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _telas[_indiceAtual],

      bottomNavigationBar: cb.ConvexAppBar(
        style: cb.TabStyle.reactCircle,
        backgroundColor: AppTheme.secondarySurface,
        activeColor: AppTheme.primaryBlue,
        color: AppTheme.lightText.withOpacity(0.7),
        items: const [
          cb.TabItem(icon: Icons.home, title: 'Início'),
          cb.TabItem(icon: Icons.account_balance_wallet, title: 'Contas'),
          cb.TabItem(icon: Icons.settings, title: 'Config'),
        ],
        initialActiveIndex: _indiceAtual,
        onTap: _mudarAba,
      ),
    );
  }
}
