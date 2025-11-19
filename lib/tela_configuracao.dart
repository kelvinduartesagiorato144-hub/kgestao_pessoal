// lib/tela_configuracao.dart
import 'package:flutter/material.dart';
import 'database/db_configuracoes.dart'; // Assumindo que este arquivo existe
import 'theme.dart'; // Importa o seu tema global

class TelaConfiguracao extends StatefulWidget {
  const TelaConfiguracao({super.key});

  @override
  _TelaConfiguracaoState createState() => _TelaConfiguracaoState();
}

class _TelaConfiguracaoState extends State<TelaConfiguracao> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final DBConfiguracoes dbConfig = DBConfiguracoes();

  List<Map<String, dynamic>> categorias = [];
  List<Map<String, dynamic>> bancos = [];
  List<Map<String, dynamic>> formasPagamento = [];
  List<Map<String, dynamic>> usuarios = [];

  final _textController = TextEditingController();
  int _editarIndex = -1;
  String _tabelaAtual = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(() {
      _cancelarEdicao();
      _carregarDadosDaAba();
    });
    // Garante que a primeira aba seja carregada ao iniciar
    _tabelaAtual = 'categorias'; 
    _carregarDadosDaAba();
  }
  
  @override
  void dispose() {
    _tabController.dispose();
    _textController.dispose();
    super.dispose();
  }

  void _carregarDadosDaAba() {
    String tabela = '';
    switch (_tabController.index) {
      case 0:
        tabela = 'categorias';
        break;
      case 1:
        tabela = 'bancos';
        break;
      case 2:
        tabela = 'formas_pagamento';
        break;
      case 3:
        tabela = 'usuarios';
        break;
    }
    _tabelaAtual = tabela;

    dbConfig.getTodos(tabela).then((dados) {
      if (mounted) {
        setState(() {
          switch (_tabController.index) {
            case 0:
              categorias = dados;
              break;
            case 1:
              bancos = dados;
              break;
            case 2:
              formasPagamento = dados;
              break;
            case 3:
              usuarios = dados;
              break;
          }
        });
      }
    });
  }

  void _cancelarEdicao() {
    if (mounted) {
      setState(() {
        _editarIndex = -1;
        _textController.clear();
      });
    }
  }

  List<Map<String, dynamic>> _listaAtual() {
    switch (_tabController.index) {
      case 0:
        return categorias;
      case 1:
        return bancos;
      case 2:
        return formasPagamento;
      case 3:
        return usuarios;
      default:
        return [];
    }
  }

  Future<void> _adicionarOuEditar() async {
    final texto = _textController.text.trim();
    if (texto.isEmpty) return;

    if (_editarIndex >= 0) {
      Map<String, dynamic> item = _listaAtual()[_editarIndex];
      Map<String, dynamic> atualizado = {
        'id': item['id'],
        'nome': texto,
      };
      await dbConfig.atualizar(_tabelaAtual, atualizado);
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Item atualizado com sucesso!')));
    } else {
      // Evita inserir 'default' como nome de usuário, caso seja a aba Usuários
      if (_tabelaAtual == 'usuarios' && texto.toLowerCase() == 'default') {
         if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('O nome de usuário "default" é reservado.')));
         return;
      }
      
      Map<String, dynamic> novo = {
        'nome': texto,
        'usuario': 'default', // Assumindo 'default' para as tabelas de configuração
      };
      if (_tabelaAtual == 'usuarios') {
        novo = {
          'nome': texto,
          'criado_em': DateTime.now().toIso8601String(),
        };
      }
      await dbConfig.inserir(_tabelaAtual, novo);
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Item adicionado com sucesso!')));
    }

    _cancelarEdicao();
    _carregarDadosDaAba();
  }

  void _editarItem(int index) {
    if (mounted) {
      setState(() {
        _editarIndex = index;
        _textController.text = _listaAtual()[index]['nome'];
      });
    }
  }

  Future<void> _excluirItem(int index) async {
    var id = _listaAtual()[index]['id'] as int;
    await dbConfig.deletar(_tabelaAtual, id);
    if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Item excluído!')));
    _cancelarEdicao();
    _carregarDadosDaAba();
  }

  Widget _buildAba(List<Map<String, dynamic>> lista) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _textController,
                  style: const TextStyle(color: AppTheme.lightText), // Tema
                  decoration: InputDecoration(
                    labelText: _editarIndex >= 0 ? 'Editar item' : 'Adicionar item',
                    labelStyle: TextStyle(color: AppTheme.lightText.withOpacity(0.7)), // Tema
                    enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppTheme.lightText.withOpacity(0.5))),
                    focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppTheme.primaryBlue)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton(
                onPressed: _adicionarOuEditar,
                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryBlue), // Tema
                child: Text(_editarIndex >= 0 ? 'Salvar' : 'Adicionar', style: const TextStyle(color: AppTheme.lightText)),
              ),
              if (_editarIndex >= 0)
                IconButton(
                  icon: const Icon(Icons.cancel),
                  color: Colors.redAccent, 
                  onPressed: _cancelarEdicao,
                ),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: lista.isEmpty
                ? Center(
                    child: Text(
                      'Nenhum item cadastrado',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppTheme.lightText), // Tema
                    ),
                  )
                : ListView.builder(
                    itemCount: lista.length,
                    itemBuilder: (context, index) {
                      return Card(
                        color: AppTheme.secondarySurface.withOpacity(0.9), // Tema
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        elevation: 2,
                        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                        child: ListTile(
                          title: Text(
                            lista[index]['nome'],
                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppTheme.lightText, fontWeight: FontWeight.w500), // Tema
                          ),
                          subtitle: _tabelaAtual == 'usuarios' ? Text('ID: ${lista[index]['id']}', style: const TextStyle(color: AppTheme.lightText)) : null,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: Icon(Icons.edit),
                                color: AppTheme.primaryBlue, // Tema
                                onPressed: () => _editarItem(index),
                              ),
                              // Impede exclusão do usuário 'default'
                              if (_tabelaAtual != 'usuarios' || lista[index]['nome'] != 'default')
                                IconButton(
                                  icon: const Icon(Icons.delete),
                                  color: Colors.redAccent,
                                  onPressed: () => _excluirItem(index),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBackground, // Tema
      appBar: AppBar(
        title: const Text('Configuração', style: TextStyle(color: AppTheme.lightText)), // Tema
        backgroundColor: AppTheme.secondarySurface, // Tema
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppTheme.lightText, // Tema
          unselectedLabelColor: AppTheme.lightText.withOpacity(0.5), // Tema
          indicatorColor: AppTheme.primaryBlue, // Tema
          tabs: const [
            Tab(text: 'Categorias'),
            Tab(text: 'Bancos'),
            Tab(text: 'Formas Pagamento'),
            Tab(text: 'Usuário'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildAba(categorias),
          _buildAba(bancos),
          _buildAba(formasPagamento),
          _buildAba(usuarios),
        ],
      ),
    );
  }
}