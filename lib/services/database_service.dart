import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/allocation_bucket.dart';
import '../models/capital_config.dart';
import '../models/transaction_item.dart';
import '../models/wallet.dart';

class DatabaseService {
  static const _dbName = 'thesauros.db';
  static const _dbVersion = 7;

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, _dbName);
    return openDatabase(
      fullPath,
      version: _dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> initForTest(Database db) async {
    _database = db;
  }

  /// Exposed for migration unit tests to verify v6 -> v7 upgrade preserves data.
  Future<void> runUpgradeForTest(Database db, int oldVersion, int newVersion) =>
      _onUpgrade(db, oldVersion, newVersion);

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS app_settings (
          key TEXT PRIMARY KEY,
          value TEXT NOT NULL
        )
      ''');
    }

    if (oldVersion < 3) {
      final wallets = await db.query('wallets', orderBy: 'id ASC');
      if (wallets.length > 1) {
        final primaryId = wallets.first['id'] as int;
        double total = 0;
        for (final w in wallets) {
          total += (w['balance'] as num).toDouble();
        }
        await db.delete(
          'transactions',
          where: 'type = ?',
          whereArgs: ['transfer'],
        );
        await db.update('transactions', {
          'wallet_id': primaryId,
          'to_wallet_id': null,
        });
        await db.update(
          'wallets',
          {'balance': total.round()},
          where: 'id = ?',
          whereArgs: [primaryId],
        );
        await db.delete(
          'wallets',
          where: 'id != ?',
          whereArgs: [primaryId],
        );
      }
    }

    if (oldVersion < 4) {
      final cols = await db.rawQuery('PRAGMA table_info(allocation_buckets)');
      if (!cols.any((c) => c['name'] == 'archived')) {
        await db.execute(
          'ALTER TABLE allocation_buckets ADD COLUMN archived INTEGER NOT NULL DEFAULT 0',
        );
      }

      await db.execute('''
        CREATE TABLE IF NOT EXISTS period_allocations (
          period_key TEXT NOT NULL,
          bucket_id INTEGER NOT NULL,
          percentage REAL NOT NULL,
          PRIMARY KEY (period_key, bucket_id),
          FOREIGN KEY (bucket_id) REFERENCES allocation_buckets (id)
        )
      ''');
    }

    if (oldVersion < 5) {
      final bCols = await db.rawQuery('PRAGMA table_info(allocation_buckets)');
      if (!bCols.any((c) => c['name'] == 'is_saving')) {
        await db.execute(
          'ALTER TABLE allocation_buckets ADD COLUMN is_saving INTEGER NOT NULL DEFAULT 0',
        );
        await db.execute('''
          UPDATE allocation_buckets
          SET is_saving = 1
          WHERE LOWER(name) LIKE '%tabung%'
             OR LOWER(name) LIKE '%invest%'
             OR LOWER(name) LIKE '%darurat%'
        ''');
      }

      final tCols = await db.rawQuery('PRAGMA table_info(transactions)');
      if (!tCols.any((c) => c['name'] == 'is_opening')) {
        await db.execute(
          'ALTER TABLE transactions ADD COLUMN is_opening INTEGER NOT NULL DEFAULT 0',
        );
      }
    }

    if (oldVersion < 6) {
      final tCols = await db.rawQuery('PRAGMA table_info(transactions)');
      if (!tCols.any((c) => c['name'] == 'source')) {
        await db.execute(
          "ALTER TABLE transactions ADD COLUMN source TEXT NOT NULL DEFAULT 'manual'",
        );
        // Migrate legacy auto:<Source> markers from note into dedicated source column
        await db.execute('''
          UPDATE transactions
          SET source = note, note = ''
          WHERE note LIKE 'auto:%'
        ''');
        await db.execute('''
          UPDATE transactions
          SET source = 'opening'
          WHERE is_opening = 1 AND source = 'manual'
        ''');
      }

      // Normalize stored amounts & balances to exact integers
      await db.execute('UPDATE transactions SET amount = CAST(ROUND(amount) AS INTEGER)');
      await db.execute('UPDATE wallets SET balance = CAST(ROUND(balance) AS INTEGER)');
      await db.execute('UPDATE capital_configs SET manual_capital = CAST(ROUND(manual_capital) AS INTEGER)');

      await db.execute('''
        CREATE TABLE IF NOT EXISTS auto_capture_log (
          notif_key TEXT PRIMARY KEY,
          created_at TEXT NOT NULL
        )
      ''');
    }

    if (oldVersion < 7) {
      final bCols = await db.rawQuery('PRAGMA table_info(allocation_buckets)');
      if (!bCols.any((c) => c['name'] == 'is_system')) {
        await db.execute(
          'ALTER TABLE allocation_buckets ADD COLUMN is_system INTEGER NOT NULL DEFAULT 0',
        );
      }

      final tCols = await db.rawQuery('PRAGMA table_info(transactions)');
      if (!tCols.any((c) => c['name'] == 'group_id')) {
        await db.execute('ALTER TABLE transactions ADD COLUMN group_id TEXT');
      }

      await _ensureSystemAdminFeeBucket(db);
    }
  }

  Future<int> _ensureSystemAdminFeeBucket(DatabaseExecutor db) async {
    final existing = await db.query(
      'allocation_buckets',
      where: 'is_system = 1',
      limit: 1,
    );
    if (existing.isNotEmpty) {
      return existing.first['id'] as int;
    }
    return db.insert(
      'allocation_buckets',
      AllocationBucket(
        name: 'Biaya Admin',
        percentage: 0,
        colorValue: const Color(0xFFD97706).toARGB32(),
        iconCodePoint: Icons.swap_horiz_rounded.codePoint,
        sortOrder: 999,
        archived: false,
        isSaving: false,
        isSystem: true,
      ).toMap(),
    );
  }

  Future<int> ensureAdminFeeBucket() async {
    final db = await database;
    return _ensureSystemAdminFeeBucket(db);
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE wallets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        balance INTEGER NOT NULL DEFAULT 0,
        color_value INTEGER NOT NULL,
        icon_code_point INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE allocation_buckets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        percentage REAL NOT NULL DEFAULT 0,
        color_value INTEGER NOT NULL,
        icon_code_point INTEGER NOT NULL,
        sort_order INTEGER NOT NULL DEFAULT 0,
        archived INTEGER NOT NULL DEFAULT 0,
        is_saving INTEGER NOT NULL DEFAULT 0,
        is_system INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        amount INTEGER NOT NULL,
        wallet_id INTEGER NOT NULL,
        to_wallet_id INTEGER,
        bucket_id INTEGER,
        title TEXT NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        date TEXT NOT NULL,
        is_opening INTEGER NOT NULL DEFAULT 0,
        source TEXT NOT NULL DEFAULT 'manual',
        group_id TEXT,
        FOREIGN KEY (wallet_id) REFERENCES wallets (id),
        FOREIGN KEY (to_wallet_id) REFERENCES wallets (id),
        FOREIGN KEY (bucket_id) REFERENCES allocation_buckets (id)
      )
    ''');

    await db.execute('''
      CREATE TABLE capital_configs (
        month_key TEXT PRIMARY KEY,
        manual_capital INTEGER NOT NULL DEFAULT 0,
        use_actual_income INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE period_allocations (
        period_key TEXT NOT NULL,
        bucket_id INTEGER NOT NULL,
        percentage REAL NOT NULL,
        PRIMARY KEY (period_key, bucket_id),
        FOREIGN KEY (bucket_id) REFERENCES allocation_buckets (id)
      )
    ''');

    await db.execute('''
      CREATE TABLE auto_capture_log (
        notif_key TEXT PRIMARY KEY,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    await _seedDefaults(db);
  }

  Future<void> _seedDefaults(DatabaseExecutor db) async {
    await db.insert(
      'wallets',
      Wallet(
        name: 'Peti Utama',
        type: 'cash',
        balance: 0,
        colorValue: const Color(0xFF1C1D1A).toARGB32(),
        iconCodePoint: Icons.savings_rounded.codePoint,
      ).toMap(),
    );

    final starterBuckets = [
      AllocationBucket(
        name: 'Makan & Minum',
        percentage: 30,
        colorValue: const Color(0xFF7B9449).toARGB32(),
        iconCodePoint: Icons.restaurant_rounded.codePoint,
        sortOrder: 0,
      ),
      AllocationBucket(
        name: 'Kebutuhan Sehari-hari',
        percentage: 25,
        colorValue: const Color(0xFF1C1D1A).toARGB32(),
        iconCodePoint: Icons.shopping_bag_rounded.codePoint,
        sortOrder: 1,
      ),
      AllocationBucket(
        name: 'Transportasi',
        percentage: 20,
        colorValue: const Color(0xFF8C6239).toARGB32(),
        iconCodePoint: Icons.directions_car_rounded.codePoint,
        sortOrder: 2,
      ),
      AllocationBucket(
        name: 'Tabungan & Darurat',
        percentage: 25,
        colorValue: const Color(0xFF3E635B).toARGB32(),
        iconCodePoint: Icons.savings_rounded.codePoint,
        sortOrder: 3,
        isSaving: true,
      ),
    ];

    for (final b in starterBuckets) {
      await db.insert('allocation_buckets', b.toMap());
    }
    await _ensureSystemAdminFeeBucket(db);
  }

  /// Wipes all financial data & settings safely under `maintenance_lock`, then
  /// re-seeds the default chest and starter buckets.
  Future<void> resetAllData() async {
    final db = await database;
    await setSetting('maintenance_lock', '1');
    try {
      await db.transaction((txn) async {
        await txn.delete('transactions');
        await txn.delete('period_allocations');
        await txn.delete('capital_configs');
        await txn.delete('auto_capture_log');
        await txn.delete('allocation_buckets');
        await txn.delete('wallets');
        await txn.delete('app_settings');
        await _seedDefaults(txn);
      });
    } finally {
      await setSetting('maintenance_lock', '0');
    }
  }

  // --- Unified Wallet (Single Main Chest) ---

  Future<List<Wallet>> getWallets() async {
    final db = await database;
    final rows = await db.query('wallets', orderBy: 'id ASC');
    if (rows.isEmpty) {
      await db.insert(
        'wallets',
        Wallet(
          name: 'Peti Utama',
          type: 'cash',
          balance: 0,
          colorValue: const Color(0xFF1C1D1A).toARGB32(),
          iconCodePoint: Icons.savings_rounded.codePoint,
        ).toMap(),
      );
      final seeded = await db.query('wallets', orderBy: 'id ASC');
      return seeded.map(Wallet.fromMap).toList();
    }
    return rows.map(Wallet.fromMap).toList();
  }

  // --- App Settings ---

  Future<String?> getSetting(String key) async {
    final db = await database;
    final rows = await db.query(
      'app_settings',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String;
  }

  Future<void> setSetting(String key, String value) async {
    final db = await database;
    await db.insert(
      'app_settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // --- Allocation Buckets (Soft-Archive + Per-Period Snapshots) ---

  Future<List<AllocationBucket>> getBuckets({
    bool includeArchived = false,
  }) async {
    final db = await database;
    final rows = await db.query(
      'allocation_buckets',
      where: includeArchived ? null : 'archived = 0',
      orderBy: 'archived ASC, sort_order ASC, id ASC',
    );
    return rows.map(AllocationBucket.fromMap).toList();
  }

  Future<int> insertBucket(AllocationBucket bucket) async {
    final db = await database;
    return db.insert('allocation_buckets', bucket.toMap());
  }

  Future<void> updateBucketMetadata(AllocationBucket bucket) async {
    final db = await database;
    await db.update(
      'allocation_buckets',
      {
        'name': bucket.name,
        'color_value': bucket.colorValue,
        'icon_code_point': bucket.iconCodePoint,
        'sort_order': bucket.sortOrder,
        'is_saving': bucket.isSaving ? 1 : 0,
      },
      where: 'id = ?',
      whereArgs: [bucket.id],
    );
  }

  Future<void> archiveBucket(
    int id, {
    required String periodKey,
    required Map<int, double> remainingPeriodAllocations,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.update(
        'allocation_buckets',
        {'archived': 1},
        where: 'id = ? AND is_system = 0',
        whereArgs: [id],
      );
      await _writePeriodSnapshot(txn, periodKey, remainingPeriodAllocations);
    });
  }

  Future<List<int>> replaceBuckets(
    List<AllocationBucket> buckets, {
    required String periodKey,
  }) async {
    final db = await database;
    return db.transaction((txn) async {
      await txn.update(
        'allocation_buckets',
        {'archived': 1},
        where: 'archived = 0 AND is_system = 0',
      );
      final insertedIds = <int>[];
      final snapshot = <int, double>{};
      for (var i = 0; i < buckets.length; i++) {
        final id = await txn.insert(
          'allocation_buckets',
          buckets[i]
              .copyWith(
                clearId: true,
                archived: false,
                isSystem: false,
                sortOrder: i,
              )
              .toMap(),
        );
        insertedIds.add(id);
        snapshot[id] = buckets[i].percentage;
      }
      await _writePeriodSnapshot(txn, periodKey, snapshot);
      return insertedIds;
    });
  }

  Future<bool> hasExactPeriodAllocations(String periodKey) async {
    final db = await database;
    final rows = await db.query(
      'period_allocations',
      columns: ['period_key'],
      where: 'period_key = ?',
      whereArgs: [periodKey],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<Map<int, double>> getPeriodAllocations(String periodKey) async {
    final db = await database;
    final exact = await db.query(
      'period_allocations',
      where: 'period_key = ?',
      whereArgs: [periodKey],
    );
    if (exact.isNotEmpty) {
      return {
        for (final row in exact)
          row['bucket_id'] as int: (row['percentage'] as num).toDouble(),
      };
    }

    final priorKeyRows = await db.rawQuery(
      'SELECT period_key FROM period_allocations WHERE period_key < ? ORDER BY period_key DESC LIMIT 1',
      [periodKey],
    );
    if (priorKeyRows.isEmpty) {
      return {};
    }
    final priorKey = priorKeyRows.first['period_key'] as String;
    final priorRows = await db.query(
      'period_allocations',
      where: 'period_key = ?',
      whereArgs: [priorKey],
    );
    return {
      for (final row in priorRows)
        row['bucket_id'] as int: (row['percentage'] as num).toDouble(),
    };
  }

  Future<void> savePeriodAllocations(
    String periodKey,
    Map<int, double> allocations,
  ) async {
    final db = await database;
    await db.transaction((txn) async {
      await _writePeriodSnapshot(txn, periodKey, allocations);
    });
  }

  Future<void> _writePeriodSnapshot(
    Transaction txn,
    String periodKey,
    Map<int, double> allocations,
  ) async {
    await txn.delete(
      'period_allocations',
      where: 'period_key = ?',
      whereArgs: [periodKey],
    );
    for (final entry in allocations.entries) {
      await txn.insert(
        'period_allocations',
        {
          'period_key': periodKey,
          'bucket_id': entry.key,
          'percentage': entry.value,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }

  // --- Capital Config (with Automatic Rollover Inheritance) ---

  Future<CapitalConfig> getCapitalConfig(String periodKey) async {
    final db = await database;
    final rows = await db.query(
      'capital_configs',
      where: 'month_key = ?',
      whereArgs: [periodKey],
      limit: 1,
    );
    if (rows.isNotEmpty) {
      return CapitalConfig.fromMap(rows.first);
    }

    final priorRows = await db.query(
      'capital_configs',
      where: 'month_key < ?',
      whereArgs: [periodKey],
      orderBy: 'month_key DESC',
      limit: 1,
    );
    if (priorRows.isNotEmpty) {
      final prior = CapitalConfig.fromMap(priorRows.first);
      return CapitalConfig(
        monthKey: periodKey,
        manualCapital: prior.manualCapital,
        useActualIncome: prior.useActualIncome,
      );
    }

    return CapitalConfig(
      monthKey: periodKey,
      manualCapital: 0,
      useActualIncome: true,
    );
  }

  Future<void> upsertCapitalConfig(CapitalConfig config) async {
    final db = await database;
    await db.insert(
      'capital_configs',
      {
        'month_key': config.monthKey,
        'manual_capital': config.manualCapital.round(),
        'use_actual_income': config.useActualIncome ? 1 : 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // --- Transactions (Authoritative Integer Arithmetic) ---

  Future<List<TransactionItem>> getTransactions() async {
    final db = await database;
    final rows = await db.query(
      'transactions',
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(TransactionItem.fromMap).toList();
  }

  Future<int> insertTransaction(TransactionItem item) async {
    final db = await database;
    final normalized = item.copyWith(amount: item.amount.roundToDouble());
    return db.transaction((txn) async {
      final id = await txn.insert('transactions', normalized.toMap());
      await _applyBalanceEffect(txn, normalized, reverse: false);
      return id;
    });
  }

  Future<void> updateTransaction(TransactionItem newItem) async {
    final db = await database;
    final normalized = newItem.copyWith(amount: newItem.amount.roundToDouble());
    await db.transaction((txn) async {
      final existingRows = await txn.query(
        'transactions',
        where: 'id = ?',
        whereArgs: [normalized.id],
        limit: 1,
      );
      if (existingRows.isEmpty) return;
      final authoritativeOld = TransactionItem.fromMap(existingRows.first);
      await _applyBalanceEffect(txn, authoritativeOld, reverse: true);
      await txn.update(
        'transactions',
        normalized.toMap(),
        where: 'id = ?',
        whereArgs: [normalized.id],
      );
      await _applyBalanceEffect(txn, normalized, reverse: false);
    });
  }

  Future<void> insertTransferGroup({
    required TransactionItem transfer,
    TransactionItem? feeExpense,
  }) async {
    final db = await database;
    final normTransfer = transfer.copyWith(amount: transfer.amount.roundToDouble());
    final normFee = feeExpense != null && feeExpense.amount > 0
        ? feeExpense.copyWith(amount: feeExpense.amount.roundToDouble())
        : null;
    await db.transaction((txn) async {
      await txn.insert('transactions', normTransfer.toMap());
      await _applyBalanceEffect(txn, normTransfer, reverse: false);
      if (normFee != null) {
        await txn.insert('transactions', normFee.toMap());
        await _applyBalanceEffect(txn, normFee, reverse: false);
      }
    });
  }

  Future<void> updateTransferGroup({
    required String groupId,
    required TransactionItem transfer,
    TransactionItem? feeExpense,
  }) async {
    final db = await database;
    final normTransfer = transfer.copyWith(
      clearId: true,
      amount: transfer.amount.roundToDouble(),
      groupId: groupId,
    );
    final normFee = feeExpense != null && feeExpense.amount > 0
        ? feeExpense.copyWith(
            clearId: true,
            amount: feeExpense.amount.roundToDouble(),
            groupId: groupId,
          )
        : null;
    await db.transaction((txn) async {
      final oldRows = await txn.query(
        'transactions',
        where: 'group_id = ?',
        whereArgs: [groupId],
      );
      for (final r in oldRows) {
        await _applyBalanceEffect(
          txn,
          TransactionItem.fromMap(r),
          reverse: true,
        );
      }
      await txn.delete(
        'transactions',
        where: 'group_id = ?',
        whereArgs: [groupId],
      );
      await txn.insert('transactions', normTransfer.toMap());
      await _applyBalanceEffect(txn, normTransfer, reverse: false);
      if (normFee != null) {
        await txn.insert('transactions', normFee.toMap());
        await _applyBalanceEffect(txn, normFee, reverse: false);
      }
    });
  }

  Future<void> deleteTransaction(int id) async {
    final db = await database;
    await db.transaction((txn) async {
      final existingRows = await txn.query(
        'transactions',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (existingRows.isEmpty) return;
      final authoritativeOld = TransactionItem.fromMap(existingRows.first);
      final gid = authoritativeOld.groupId;
      if (gid != null && gid.isNotEmpty) {
        final groupRows = await txn.query(
          'transactions',
          where: 'group_id = ?',
          whereArgs: [gid],
        );
        for (final row in groupRows) {
          await _applyBalanceEffect(
            txn,
            TransactionItem.fromMap(row),
            reverse: true,
          );
        }
        await txn.delete(
          'transactions',
          where: 'group_id = ?',
          whereArgs: [gid],
        );
      } else {
        await _applyBalanceEffect(txn, authoritativeOld, reverse: true);
        await txn.delete(
          'transactions',
          where: 'id = ?',
          whereArgs: [id],
        );
      }
    });
  }

  Future<void> _applyBalanceEffect(
    Transaction txn,
    TransactionItem item, {
    required bool reverse,
  }) async {
    final sign = reverse ? -1 : 1;
    final delta = item.amount.round() * sign;
    switch (item.type) {
      case TransactionType.income:
        await txn.rawUpdate(
          'UPDATE wallets SET balance = balance + ? WHERE id = ?',
          [delta, item.walletId],
        );
        break;
      case TransactionType.expense:
        await txn.rawUpdate(
          'UPDATE wallets SET balance = balance - ? WHERE id = ?',
          [delta, item.walletId],
        );
        break;
      case TransactionType.transfer:
        await txn.rawUpdate(
          'UPDATE wallets SET balance = balance - ? WHERE id = ?',
          [delta, item.walletId],
        );
        if (item.toWalletId != null) {
          await txn.rawUpdate(
            'UPDATE wallets SET balance = balance + ? WHERE id = ?',
            [delta, item.toWalletId],
          );
        }
        break;
    }
  }
}
