import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:thesauros/models/transaction_item.dart';
import 'package:thesauros/providers/finance_provider.dart';
import 'package:thesauros/services/database_service.dart';
import 'package:thesauros/theme/app_theme.dart';
import 'package:thesauros/widgets/add_transaction_sheet.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  Future<FinanceProvider> createTestProvider({
    DateTime? fixedNow,
  }) async {
    final dbService = DatabaseService();
    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        singleInstance: false,
        version: 7,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (db, version) async {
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
          await db.insert('app_settings', {'key': 'onboarding_done', 'value': '1'});
          await db.insert('app_settings', {'key': 'guide_version', 'value': '1'});
          await db.insert('app_settings', {'key': 'language_mode', 'value': 'id'});
          await db.insert('wallets', {
            'name': 'Peti Utama',
            'type': 'cash',
            'balance': 0,
            'color_value': 0xFF1C1D1A,
            'icon_code_point': 0xe55d,
          });
          await db.insert('allocation_buckets', {
            'name': 'Makan & Minum',
            'percentage': 40,
            'color_value': 0xFF7B9449,
            'icon_code_point': 0xe532,
            'sort_order': 0,
            'archived': 0,
            'is_saving': 0,
            'is_system': 0,
          });
          await db.insert('allocation_buckets', {
            'name': 'Tabungan',
            'percentage': 60,
            'color_value': 0xFF3E635B,
            'icon_code_point': 0xe55d,
            'sort_order': 1,
            'archived': 0,
            'is_saving': 1,
            'is_system': 0,
          });
          await db.insert('allocation_buckets', {
            'name': 'Biaya Admin',
            'percentage': 0,
            'color_value': 0xFFD97706,
            'icon_code_point': 0xe623,
            'sort_order': 999,
            'archived': 0,
            'is_saving': 0,
            'is_system': 1,
          });
        },
      ),
    );
    await dbService.initForTest(db);
    addTearDown(db.close);
    final provider = FinanceProvider(
      databaseService: dbService,
      nowProvider: fixedNow != null ? () => fixedNow : null,
    );
    await provider.initialize();
    return provider;
  }

  group('Prompt 04 · Sheet Catat Cepat, Numpad & Pindah Dana (DB v7)', () {
    test(
        'Pindah Dana Rp 100.000 + fee Rp 1.000 adjusts balance by Rp 1.000, counts fee as expense, hides transfer from uncategorized, and deletes group atomically',
        () async {
      final now = DateTime(2026, 11, 20, 12, 0);
      final provider = await createTestProvider(fixedNow: now);
      await provider.recordOpeningBalance(500000);

      final groupId = await provider.recordTransfer(
        amount: 100000,
        fromAccount: 'BCA',
        toAccount: 'GoPay',
        adminFee: 1000,
        date: now,
      );

      expect(provider.totalBalance, 499000);
      expect(provider.monthlyExpense, 1000);
      expect(provider.monthlyIncome, 0);
      expect(provider.uncategorizedPeriodExpenses, isEmpty);
      expect(provider.selectableBuckets.any((b) => b.isSystem), isFalse);
      expect(provider.spendingMap.adminFeeSpent, 1000);

      final groupRows = provider.transactionsInGroup(groupId);
      expect(groupRows.length, 2);

      // Deleting EITHER row in the group removes BOTH and restores Rp 1.000
      await provider.removeTransaction(groupRows.first);
      expect(provider.transactionsInGroup(groupId), isEmpty);
      expect(provider.totalBalance, 500000);
      expect(provider.monthlyExpense, 0);
    });

    test('DB v6 -> v7 upgrade preserves existing rows and seeds Biaya Admin system bucket',
        () async {
      final dbService = DatabaseService();
      final db = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          singleInstance: false,
          version: 6,
          onCreate: (db, version) async {
            await db.execute('''
              CREATE TABLE wallets (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                name TEXT NOT NULL, type TEXT NOT NULL,
                balance INTEGER NOT NULL DEFAULT 0,
                color_value INTEGER NOT NULL, icon_code_point INTEGER NOT NULL
              )
            ''');
            await db.execute('''
              CREATE TABLE allocation_buckets (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                name TEXT NOT NULL, percentage REAL NOT NULL DEFAULT 0,
                color_value INTEGER NOT NULL, icon_code_point INTEGER NOT NULL,
                sort_order INTEGER NOT NULL DEFAULT 0,
                archived INTEGER NOT NULL DEFAULT 0,
                is_saving INTEGER NOT NULL DEFAULT 0
              )
            ''');
            await db.execute('''
              CREATE TABLE transactions (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                type TEXT NOT NULL, amount INTEGER NOT NULL,
                wallet_id INTEGER NOT NULL, to_wallet_id INTEGER, bucket_id INTEGER,
                title TEXT NOT NULL, note TEXT NOT NULL DEFAULT '',
                date TEXT NOT NULL, is_opening INTEGER NOT NULL DEFAULT 0,
                source TEXT NOT NULL DEFAULT 'manual'
              )
            ''');
            await db.execute(
              'CREATE TABLE capital_configs (month_key TEXT PRIMARY KEY, manual_capital INTEGER NOT NULL DEFAULT 0, use_actual_income INTEGER NOT NULL DEFAULT 0)',
            );
            await db.execute(
              'CREATE TABLE period_allocations (period_key TEXT NOT NULL, bucket_id INTEGER NOT NULL, percentage REAL NOT NULL, PRIMARY KEY (period_key, bucket_id))',
            );
            await db.execute(
              'CREATE TABLE auto_capture_log (notif_key TEXT PRIMARY KEY, created_at TEXT NOT NULL)',
            );
            await db.execute(
              'CREATE TABLE app_settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
            );
            await db.insert('wallets', {
              'name': 'Peti Utama', 'type': 'cash', 'balance': 750000,
              'color_value': 0xFF1C1D1A, 'icon_code_point': 0xe55d,
            });
            await db.insert('allocation_buckets', {
              'name': 'Makan', 'percentage': 100,
              'color_value': 0xFF7B9449, 'icon_code_point': 0xe532,
              'sort_order': 0, 'archived': 0, 'is_saving': 0,
            });
            await db.insert('transactions', {
              'type': 'expense', 'amount': 25000, 'wallet_id': 1, 'bucket_id': 1,
              'title': 'Soto', 'note': '', 'date': DateTime(2026, 11, 10).toIso8601String(),
              'is_opening': 0, 'source': 'manual',
            });
          },
        ),
      );
      addTearDown(db.close);

      await dbService.runUpgradeForTest(db, 6, 7);
      await dbService.initForTest(db);

      final provider = FinanceProvider(
        databaseService: dbService,
        nowProvider: () => DateTime(2026, 11, 20),
      );
      await provider.initialize();

      expect(provider.totalBalance, 750000);
      expect(provider.transactions.length, 1);
      expect(provider.transactions.first.title, 'Soto');
      expect(provider.adminFeeBucket, isNotNull);
      expect(provider.adminFeeBucket!.name, 'Biaya Admin');
      expect(provider.selectableBuckets.length, 1);
    });

    test('Quick-repeat returns top 3 most frequent last 30 days with zero duplicate titles',
        () async {
      final now = DateTime(2026, 11, 20);
      final provider = await createTestProvider(fixedNow: now);
      final foodId = provider.selectableBuckets.first.id!;

      Future<void> addExp(String title, double amt, DateTime d) =>
          provider.addTransaction(
            TransactionItem(
              type: TransactionType.expense,
              amount: amt,
              walletId: provider.primaryWalletId,
              bucketId: foodId,
              title: title,
              date: d,
            ),
          );

      // Kopi: 4x (mixed case -> deduped!)
      await addExp('Kopi', 20000, now.subtract(const Duration(days: 5)));
      await addExp('kopi', 20000, now.subtract(const Duration(days: 4)));
      await addExp('KOPI', 22000, now.subtract(const Duration(days: 2)));
      await addExp('Kopi', 22000, now.subtract(const Duration(days: 1)));
      // Parkir: 3x
      for (var i = 1; i <= 3; i++) {
        await addExp('Parkir', 5000, now.subtract(Duration(days: i)));
      }
      // Nasi: 2x
      await addExp('Nasi', 25000, now.subtract(const Duration(days: 3)));
      await addExp('Nasi', 25000, now.subtract(const Duration(days: 1)));
      // Bakso: 1x
      await addExp('Bakso', 18000, now.subtract(const Duration(days: 2)));
      // Old (>30 days): 5x -> must be ignored!
      for (var i = 35; i <= 39; i++) {
        await addExp('Lama', 10000, now.subtract(Duration(days: i)));
      }

      final top3 = provider.frequentExpensesLast30Days(limit: 3);
      expect(top3.length, 3);
      expect(top3.map((e) => e.title.toLowerCase()).toList(), [
        'kopi',
        'parkir',
        'nasi',
      ]);
    });

    testWidgets(
        'Numpad typing 1, 5, 000 displays Rp 15.000; long-press ⌫ clears; Pindah mode hides buckets',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2280);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final provider = await tester.runAsync(
        () => createTestProvider(fixedNow: DateTime(2026, 11, 20)),
      );

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: provider!,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(
              body: AddTransactionSheet(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Bucket chip is visible in Keluar mode
      expect(find.text('Makan & Minum'), findsOneWidget);
      expect(find.text('Rp 0'), findsOneWidget);

      // Type "1", "5", "000" -> "Rp 15.000"
      await tester.tap(find.text('1'));
      await tester.pump();
      await tester.tap(find.text('5'));
      await tester.pump();
      await tester.tap(find.text('000'));
      await tester.pump();
      expect(find.text('Rp 15.000'), findsOneWidget);

      // Long-press ⌫ clears back to "Rp 0"
      await tester.longPress(find.text('⌫'));
      await tester.pumpAndSettle();
      expect(find.text('Rp 0'), findsOneWidget);

      // Switch to Pindah mode -> hides bucket selection and shows Dari / Ke
      await tester.tap(find.text('Pindah'));
      await tester.pumpAndSettle();
      expect(find.text('Makan & Minum'), findsNothing);
      expect(find.text('Dari'), findsOneWidget);
      expect(find.text('Ke'), findsOneWidget);
    });
  });
}
