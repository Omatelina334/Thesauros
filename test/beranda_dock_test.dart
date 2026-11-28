import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:thesauros/main.dart';
import 'package:thesauros/models/transaction_item.dart';
import 'package:thesauros/providers/finance_provider.dart';
import 'package:thesauros/services/database_service.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  Future<FinanceProvider> createTestProvider({
    DateTime? fixedNow,
    String languageMode = 'id',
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
          await db.insert('app_settings', {'key': 'language_mode', 'value': languageMode});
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
          });
          await db.insert('allocation_buckets', {
            'name': 'Tabungan',
            'percentage': 60,
            'color_value': 0xFF3E635B,
            'icon_code_point': 0xe55d,
            'sort_order': 1,
            'archived': 0,
            'is_saving': 1,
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

  group('Prompt 02 · Beranda Warm Brutal, 4-Tab Dock & Koreksi Saldo fix', () {
    test('Koreksi saldo hanya mengubah saldo, bukan statistik periode', () async {
      final provider = await createTestProvider(
        fixedNow: DateTime(2026, 11, 20, 14, 30),
      );
      await provider.recordOpeningBalance(500000);
      await provider.adjustBalanceTo(625000);
      await provider.adjustBalanceTo(550000);
      expect(provider.totalBalance, 550000);
      expect(provider.monthlyIncome, 0);
      expect(provider.monthlyExpense, 0);
      expect(provider.uncategorizedPeriodExpenses, isEmpty);
    });

    testWidgets(
        'Dock shows 4 tabs + center +, tapping Peta switches tab, hero shows balance, hideAmounts masks all amounts',
        (tester) async {
      final now = DateTime(2026, 11, 20, 14, 30);
      final provider = await tester.runAsync(() => createTestProvider(fixedNow: now));
      await tester.runAsync(() async {
        await provider!.addTransaction(
          TransactionItem(
            type: TransactionType.income,
            amount: 2500000,
            walletId: provider.primaryWalletId,
            title: 'Gaji',
            date: now,
          ),
        );
        await provider.addTransaction(
          TransactionItem(
            type: TransactionType.expense,
            amount: 45000,
            walletId: provider.primaryWalletId,
            bucketId: provider.buckets.first.id,
            title: 'Kopi Pagi',
            date: now,
          ),
        );
      });

      await tester.pumpWidget(ThesaurosApp(provider: provider));
      await tester.pumpAndSettle();

      // Dock shows all 4 tabs + center '+' button
      expect(find.text('Beranda'), findsOneWidget);
      expect(find.text('Peta'), findsOneWidget);
      expect(find.text('Alokasi'), findsOneWidget);
      expect(find.text('Riwayat'), findsOneWidget);
      expect(find.byIcon(Icons.add_rounded), findsOneWidget);

      // Hero shows formatted balance (2.500.000 - 45.000 = 2.455.000)
      expect(find.text('Rp 2.455.000'), findsOneWidget);

      // Privacy mode hides all monetary figures on Beranda
      await tester.runAsync(() => provider!.setHideAmounts(true));
      await tester.pumpAndSettle();
      expect(find.text('Rp 2.455.000'), findsNothing);
      expect(find.textContaining('2.455.000'), findsNothing);
      expect(find.textContaining('45.000'), findsNothing);
      expect(find.textContaining('Rp ••••••'), findsWidgets);

      // Tap "Peta" tab switches IndexedStack to Peta Pengeluaran screen
      await tester.tap(find.text('Peta'));
      await tester.pumpAndSettle();
      expect(find.text('Peta Pengeluaran'), findsOneWidget);
    });
  });
}
