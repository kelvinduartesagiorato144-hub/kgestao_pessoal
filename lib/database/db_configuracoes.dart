import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DBConfiguracoes {
  static final DBConfiguracoes _instance = DBConfiguracoes._internal();
  static Database? _database;

  factory DBConfiguracoes() => _instance;
  DBConfiguracoes._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB();
    return _database!;
  }

  // ==================================================
  // 🔹 Inicialização do banco de configurações
  // ==================================================
  Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'configuracoes.db');

    return await openDatabase(
      path,
      version: 3, // ⬅️ Subiu a versão pra criar/atualizar tabela bancos
      onCreate: (db, version) async {
        await _criarTabelas(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 3) {
          // 🔹 Garante que a coluna 'saldo' exista
          await db.execute('ALTER TABLE bancos ADD COLUMN saldo REAL DEFAULT 0');
        }
      },
    );
  }

  // ==================================================
  // 🔹 Criação das tabelas
  // ==================================================
  Future<void> _criarTabelas(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS categorias (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nome TEXT NOT NULL,
        usuario TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS bancos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nome TEXT NOT NULL,
        usuario TEXT NOT NULL,
        saldo REAL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS formas_pagamento (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nome TEXT NOT NULL,
        usuario TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS usuarios (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nome TEXT NOT NULL,
        criado_em TEXT NOT NULL
      )
    ''');

    // 🔹 Inserção inicial padrão (caso vazio)
    await db.insert(
      'bancos',
      {'nome': 'Caixa Principal', 'usuario': 'default', 'saldo': 0.0},
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );

    await db.insert(
      'formas_pagamento',
      {'nome': 'Dinheiro', 'usuario': 'default'},
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );

    await db.insert(
      'categorias',
      {'nome': 'Contas', 'usuario': 'default'},
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  // ==================================================
  // 🔹 Métodos genéricos CRUD
  // ==================================================
  Future<int> inserir(String tabela, Map<String, dynamic> dados) async {
    final db = await database;
    return await db.insert(tabela, dados, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> getTodos(String tabela, {String? usuario}) async {
    final db = await database;
    if (usuario != null) {
      return await db.query(
        tabela,
        where: 'usuario = ?',
        whereArgs: [usuario],
        orderBy: 'nome ASC',
      );
    }
    return await db.query(tabela, orderBy: 'nome ASC');
  }

  Future<Map<String, dynamic>?> getPorId(String tabela, int id) async {
    final db = await database;
    final res = await db.query(tabela, where: 'id = ?', whereArgs: [id]);
    return res.isNotEmpty ? res.first : null;
  }

  Future<int> atualizar(String tabela, Map<String, dynamic> dados) async {
    final db = await database;
    return await db.update(
      tabela,
      dados,
      where: 'id = ?',
      whereArgs: [dados['id']],
    );
  }

  Future<int> deletar(String tabela, int id) async {
    final db = await database;
    return await db.delete(
      tabela,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ==================================================
  // 🔹 Métodos auxiliares
  // ==================================================
  Future<List<String>> listarNomes(String tabela, {String usuario = 'default'}) async {
    final db = await database;
    final res = await db.query(
      tabela,
      columns: ['nome'],
      where: 'usuario = ?',
      whereArgs: [usuario],
      orderBy: 'nome ASC',
    );
    return res.map((e) => e['nome'].toString()).toList();
  }

  Future<void> resetarBanco() async {
    final db = await database;
    await db.delete('categorias');
    await db.delete('bancos');
    await db.delete('formas_pagamento');
    await db.insert('bancos', {'nome': 'Caixa Principal', 'usuario': 'default', 'saldo': 0.0});
    await db.insert('formas_pagamento', {'nome': 'Dinheiro', 'usuario': 'default'});
    await db.insert('categorias', {'nome': 'Contas', 'usuario': 'default'});
  }

  // ==================================================
  // 🔹 Controle de saldo do banco
  // ==================================================
  Future<void> atualizarSaldoBanco(int bancoId, double valor, {bool descontar = true}) async {
    final db = await database;

    final banco = await db.query('bancos', where: 'id = ?', whereArgs: [bancoId]);
    if (banco.isEmpty) return;

    double saldoAtual = banco.first['saldo'] is int
        ? (banco.first['saldo'] as int).toDouble()
        : (banco.first['saldo'] ?? 0.0) as double;

    double novoSaldo = descontar ? saldoAtual - valor : saldoAtual + valor;

    await db.update(
      'bancos',
      {'saldo': novoSaldo},
      where: 'id = ?',
      whereArgs: [bancoId],
    );
  }
}
