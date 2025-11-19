import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DBFinanceiro {
  static final DBFinanceiro _instance = DBFinanceiro._internal();
  static Database? _database;

  factory DBFinanceiro() => _instance;
  DBFinanceiro._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB();
    return _database!;
  }

  Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'financeiro.db');

    return await openDatabase(
      path,
      version: 3,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE lancamentos (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            descricao TEXT NOT NULL,
            valor REAL NOT NULL,
            tipo TEXT NOT NULL,
            categoria TEXT NOT NULL,
            formaPagamento TEXT NOT NULL,
            banco TEXT NOT NULL,
            usuario TEXT NOT NULL,
            data TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE saldos (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            banco TEXT NOT NULL,
            saldo REAL NOT NULL,
            usuario TEXT NOT NULL
          )
        ''');

        await _criarTabelasContas(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _criarTabelasContas(db);
        }
      },
    );
  }

  Future<void> _criarTabelasContas(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS contas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        descricao TEXT NOT NULL,
        valor_total REAL NOT NULL,
        qtd_parcelas INTEGER NOT NULL,
        data_primeiro_vencimento TEXT NOT NULL,
        obs TEXT,
        status TEXT NOT NULL DEFAULT 'ativa',
        usuario TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS parcelas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        id_conta INTEGER NOT NULL,
        numero_parcela INTEGER NOT NULL,
        valor_parcela REAL NOT NULL,
        data_vencimento TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'pendente',
        descricao TEXT,
        FOREIGN KEY (id_conta) REFERENCES contas (id) ON DELETE CASCADE
      )
    ''');

  }

  Future<int> inserirConta(Map<String, dynamic> conta, List<Map<String, dynamic>> parcelas) async {
    final db = await database;
    int idConta = await db.insert('contas', conta);

    for (var p in parcelas) {
      p['id_conta'] = idConta;
      await db.insert('parcelas', p);
    }
    return idConta;
  }

  Future<List<Map<String, dynamic>>> getContas(String usuario) async {
    final db = await database;
    return await db.query(
      'contas',
      where: 'usuario = ?',
      whereArgs: [usuario],
      orderBy: 'id DESC',
    );
  }

  Future<Map<String, dynamic>?> getContaPorId(int idConta) async {
    final db = await database;
    final result = await db.query('contas', where: 'id = ?', whereArgs: [idConta]);
    return result.isNotEmpty ? result.first : null;
  }

  Future<List<Map<String, dynamic>>> getParcelasPorConta(int idConta) async {
    final db = await database;
    return await db.query(
      'parcelas',
      where: 'id_conta = ?',
      whereArgs: [idConta],
      orderBy: 'numero_parcela ASC',
    );
  }

  Future<void> atualizarParcela(int idParcela, double novoValor, String novaData) async {
    final db = await database;
    await db.update(
      'parcelas',
      {'valor_parcela': novoValor, 'data_vencimento': novaData},
      where: 'id = ?',
      whereArgs: [idParcela],
    );
  }

  Future<void> marcarParcelaComoPaga(
    int idParcela,
    String banco,
    String formaPagamento,
    double valor,
    String descricaoConta,
  ) async {
    final db = await database;

    bool podePagar = await verificarSaldoDisponivel(banco, valor, 'default');
    if (!podePagar) {
      throw Exception('Saldo insuficiente no banco "$banco" para realizar o pagamento.');
    }

    await db.update(
      'parcelas',
      {'status': 'pago'},
      where: 'id = ?',
      whereArgs: [idParcela],
    );

    await db.insert('lancamentos', {
      'descricao': 'Pagamento: $descricaoConta',
      'valor': valor,
      'tipo': 'Saída',
      'categoria': 'Contas',
      'formaPagamento': formaPagamento,
      'banco': banco,
      'usuario': 'default',
      'data': DateTime.now().toIso8601String(),
    });

    await atualizarSaldoPorBanco(banco, -valor, 'default');
  }

  Future<void> deletarConta(int idConta) async {
    final db = await database;
    await db.delete('parcelas', where: 'id_conta = ?', whereArgs: [idConta]);
    await db.delete('contas', where: 'id = ?', whereArgs: [idConta]);
  }

  Future<Map<String, double>> calcularTotaisContas(String usuario) async {
    final db = await database;

    final vencidas = await db.rawQuery('''
      SELECT SUM(valor_parcela) as total 
      FROM parcelas p 
      INNER JOIN contas c ON c.id = p.id_conta 
      WHERE p.status = 'pendente' 
      AND date(p.data_vencimento) < date('now')
      AND c.usuario = ?
    ''', [usuario]);

    final aPagar = await db.rawQuery('''
      SELECT SUM(valor_parcela) as total 
      FROM parcelas p 
      INNER JOIN contas c ON c.id = p.id_conta 
      WHERE p.status = 'pendente' 
      AND date(p.data_vencimento) >= date('now')
      AND c.usuario = ?
    ''', [usuario]);

    final pagas = await db.rawQuery('''
      SELECT SUM(valor_parcela) as total 
      FROM parcelas p 
      INNER JOIN contas c ON c.id = p.id_conta 
      WHERE p.status = 'pago'
      AND c.usuario = ?
    ''', [usuario]);

    double totalVencidas = (vencidas.first['total'] as num?)?.toDouble() ?? 0.0;
    double totalAPagar = (aPagar.first['total'] as num?)?.toDouble() ?? 0.0;
    double totalPagas = (pagas.first['total'] as num?)?.toDouble() ?? 0.0;

    return {
      'vencidas': totalVencidas,
      'a_pagar': totalAPagar,
      'pagas': totalPagas,
    };
  }

  Future<int> inserirLancamento(Map<String, dynamic> lancamento) async {
    final db = await database;

    if (lancamento['tipo'] == 'Saída') {
      bool pode = await verificarSaldoDisponivel(
        lancamento['banco'],
        lancamento['valor'],
        lancamento['usuario'],
      );
      if (!pode) {
        throw Exception('Saldo insuficiente para registrar esta saída.');
      }
      await atualizarSaldoPorBanco(lancamento['banco'], -lancamento['valor'], lancamento['usuario']);
    } else {
      await atualizarSaldoPorBanco(lancamento['banco'], lancamento['valor'], lancamento['usuario']);
    }

    return await db.insert('lancamentos', lancamento);
  }

  Future<List<Map<String, dynamic>>> getLancamentos() async {
    final db = await database;
    return await db.query('lancamentos', orderBy: 'data DESC');
  }

  Future<int> deletarLancamento(int id) async {
    final db = await database;
    return await db.delete('lancamentos', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> atualizarLancamento(Map<String, dynamic> lancamento) async {
    final db = await database;
    return await db.update(
      'lancamentos',
      lancamento,
      where: 'id = ?',
      whereArgs: [lancamento['id']],
    );
  }

  Future<double> calcularSaldoAtual(String usuario) async {
    final db = await database;

    final entrada = await db.rawQuery(
      "SELECT SUM(valor) as total FROM lancamentos WHERE tipo = 'Entrada' AND usuario = ?",
      [usuario],
    );

    final saida = await db.rawQuery(
      "SELECT SUM(valor) as total FROM lancamentos WHERE tipo = 'Saída' AND usuario = ?",
      [usuario],
    );

    double totalEntrada = (entrada.first['total'] as num?)?.toDouble() ?? 0.0;
    double totalSaida = (saida.first['total'] as num?)?.toDouble() ?? 0.0;

    return totalEntrada - totalSaida;
  }

  Future<double> calcularTotalEntradas(String usuario) async {
    final db = await database;
    final result = await db.rawQuery(
      "SELECT SUM(valor) as total FROM lancamentos WHERE tipo = 'Entrada' AND usuario = ?",
      [usuario],
    );
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  Future<double> calcularTotalSaidas(String usuario) async {
    final db = await database;
    final result = await db.rawQuery(
      "SELECT SUM(valor) as total FROM lancamentos WHERE tipo = 'Saída' AND usuario = ?",
      [usuario],
    );
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  Future<List<Map<String, dynamic>>> getSaldos() async {
    final db = await database;
    return await db.query('saldos', orderBy: 'banco ASC');
  }

  Future<int> inserirSaldo(Map<String, dynamic> saldo) async {
    final db = await database;
    return await db.insert('saldos', saldo);
  }

  Future<int> atualizarSaldo(Map<String, dynamic> saldo) async {
    final db = await database;
    return await db.update(
      'saldos',
      saldo,
      where: 'banco = ? AND usuario = ?',
      whereArgs: [saldo['banco'], saldo['usuario']],
    );
  }

  Future<int> deletarSaldo(int id) async {
    final db = await database;
    return await db.delete('saldos', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> salvarSaldo(String banco, double saldo, String usuario) async {
    final db = await database;
    final registros = await db.query(
      'saldos',
      where: 'banco = ? AND usuario = ?',
      whereArgs: [banco, usuario],
    );

    if (registros.isEmpty) {
      await inserirSaldo({'banco': banco, 'saldo': saldo, 'usuario': usuario});
    } else {
      await atualizarSaldo({'banco': banco, 'saldo': saldo, 'usuario': usuario});
    }
  }

  Future<double> calcularTotalSaldos(String usuario) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT SUM(saldo) as total FROM saldos WHERE usuario = ?',
      [usuario],
    );
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  Future<List<String>> getNomesBancos() async {
    final db = await database;
    final result = await db.rawQuery('SELECT DISTINCT banco FROM saldos ORDER BY banco ASC');
    return result.map((r) => r['banco'] as String).toList();
  }

  Future<void> atualizarSaldoPorBanco(
      String banco, double valor, String usuario) async {
    final db = await database;

    final registros = await db.query(
      'saldos',
      where: 'banco = ? AND usuario = ?',
      whereArgs: [banco, usuario],
    );

    double saldoAtual = 0.0;
    if (registros.isNotEmpty) {
      saldoAtual = (registros.first['saldo'] as num).toDouble();
    }

    double novoSaldo = saldoAtual + valor;

    if (novoSaldo < 0) {
      throw Exception('Saldo insuficiente no banco "$banco". Operação cancelada.');
    }

    if (registros.isEmpty) {
      await inserirSaldo({'banco': banco, 'saldo': novoSaldo, 'usuario': usuario});
    } else {
      await atualizarSaldo({'banco': banco, 'saldo': novoSaldo, 'usuario': usuario});
    }
  }

  Future<bool> verificarSaldoDisponivel(
      String banco, double valor, String usuario) async {
    final db = await database;
    final registros = await db.query(
      'saldos',
      where: 'banco = ? AND usuario = ?',
      whereArgs: [banco, usuario],
    );

    if (registros.isEmpty) return false;

    double saldoAtual = (registros.first['saldo'] as num).toDouble();
    return saldoAtual >= valor;
  }
}
