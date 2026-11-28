import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:thesauros/main.dart';
import 'package:thesauros/models/transaction_item.dart';
import 'package:thesauros/providers/finance_provider.dart';
import 'package:thesauros/screens/spending_map_screen.dart';
import 'package:thesauros/services/database_service.dart';
import 'package:thesauros/widgets/spending_treemap.dart';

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
          });
          await db.insert('allocation_buckets', {
            'name': 'Transportasi',
            'percentage': 30,
            'color_value': 0xFF8C6239,
            'icon_code_point': 0xe1d7,
            'sort_order': 1,
            'archived': 0,
            'is_saving': 0,
          });
          await db.insert('allocation_buckets', {
            'name': 'Tabungan',
            'percentage': 30,
            'color_value': 0xFF3E635B,
            'icon_code_point': 0xe55d,
            'sort_order': 2,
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

  group('Prompt 03 Part B · Peta Pengeluaran UI & Mini Peta', () {
    testWidgets('Empty state renders when there are no expenses', (tester) async {
      final provider = await tester.runAsync(
        () => createTestProvider(fixedNow: DateTime(2026, 11, 20)),
      );
      await tester.pumpWidget(ThesaurosApp(provider: provider));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Peta'));
      await tester.pumpAndSettle();

      expect(find.text('Peta Pengeluaran'), findsOneWidget);
      expect(find.textContaining('Petanya masih kosong'), findsOneWidget);
      expect(find.text('Catat pengeluaran'), findsOneWidget);
    });

    testWidgets(
        'Shows all 4 sections, tapping block opens Detail Pos, Mini Peta uses compact treemap, and hideAmounts hides numbers',
        (tester) async {
      final now = DateTime(2026, 11, 20);
      final provider = await tester.runAsync(() => createTestProvider(fixedNow: now));
      await tester.runAsync(() async {
        final foodId = provider!.buckets[0].id!;
        final transId = provider.buckets[1].id!;
        await provider.addTransaction(
          TransactionItem(
            type: TransactionType.income,
            amount: 2000000,
            walletId: provider.primaryWalletId,
            title: 'Gaji',
            date: DateTime(2026, 11, 1),
          ),
        );
        for (var i = 1; i <= 4; i++) {
          await provider.addTransaction(
            TransactionItem(
              type: TransactionType.expense,
              amount: 25000,
              walletId: provider.primaryWalletId,
              bucketId: foodId,
              title: 'Kopi Kenangan',
              date: DateTime(2026, 11, i),
            ),
          );
        }
        await provider.addTransaction(
          TransactionItem(
            type: TransactionType.expense,
            amount: 150000,
            walletId: provider.primaryWalletId,
            bucketId: transId,
            title: 'Bensin',
            date: DateTime(2026, 11, 10),
          ),
        );
      });

      await tester.pumpWidget(ThesaurosApp(provider: provider));
      await tester.pumpAndSettle();

      // Mini Peta on Beranda uses SpendingTreemap(compact: true)
      final miniTreemap = tester.widget<SpendingTreemap>(
        find.byType(SpendingTreemap).first,
      );
      expect(miniTreemap.compact, isTrue);

      // Navigate to Tab Peta
      await tester.tap(find.text('Peta'));
      await tester.pumpAndSettle();

      // Section 1: Treemap
      expect(find.text('Ke mana uangmu pergi'), findsWidgets);
      // Section 2: Plan vs Actual
      expect(find.text('Rencana vs kenyataan'), findsOneWidget);

      // Scroll down to verify Section 3 & Section 4
      final mapScroll = find
          .descendant(
            of: find.byType(SpendingMapScreen),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('Peta waktu'),
        250,
        scrollable: mapScroll,
      );
      expect(find.text('Peta waktu'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Tempat & kebiasaan'),
        250,
        scrollable: mapScroll,
      );
      expect(find.text('Tempat & kebiasaan'), findsOneWidget);
      expect(find.textContaining('Kurangi separuh'), findsOneWidget);

      // Privacy mode masks numeric amounts while preserving treemap
      await tester.runAsync(() => provider!.setHideAmounts(true));
      await tester.pumpAndSettle();
      expect(find.textContaining('150.000'), findsNothing);
      expect(find.textContaining('250.000'), findsNothing);
      expect(find.textContaining('Rp ••••'), findsWidgets);

      // Scroll back to top and tap a Treemap block -> opens BucketDetailScreen!
      await tester.drag(mapScroll, const Offset(0, 900));
      await tester.pumpAndSettle();

      final mapTreemap = find.descendant(
        of: find.byType(SpendingMapScreen),
        matching: find.byType(SpendingTreemap),
      );
      await tester.tap(
        find.descendant(of: mapTreemap, matching: find.text('Transportasi')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(BucketDetailScreen), findsOneWidget);
      expect(find.text('4 periode terakhir'), findsOneWidget);
    });
  });
}
