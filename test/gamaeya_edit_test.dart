import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:baqy/core/database/app_database.dart';
import 'package:baqy/core/services/notification_service.dart';
import 'package:baqy/features/gamaeya/data/repositories/gamaeya_repository_impl.dart';
import 'package:baqy/features/gamaeya/data/services/gamaeya_reminder_prefs.dart';
import 'package:baqy/features/gamaeya/domain/exceptions/gamaeya_exceptions.dart';
import 'package:baqy/features/gamaeya/domain/models/gamaeya_item.dart';
import 'package:baqy/features/gamaeya/presentation/providers/gamaeya_providers.dart';
import 'package:baqy/features/gamaeya/presentation/screens/add_gamaeya_screen.dart';
import 'package:baqy/features/gamaeya/presentation/screens/gamaeya_details_screen.dart';
import 'package:baqy/l10n/app_localizations.dart';

class _FakeNotificationService extends NotificationService {
  _FakeNotificationService() : super.test();

  final List<List<GamaeyaItem>> rescheduledSnapshots = [];
  final Map<int, DateTime> activeScheduledDatesByNotifId = {};

  @override
  Future<void> rescheduleGamaeyas(List<GamaeyaItem> gamaeyas) async {
    rescheduledSnapshots.add(List<GamaeyaItem>.from(gamaeyas));
    for (final g in gamaeyas) {
      final notifId = NotificationService.gamaeyaNotificationId(g.id);
      if (g.isCancelled || g.hasReceivedPayout || !g.reminderEnabled) {
        activeScheduledDatesByNotifId.remove(notifId);
      } else {
        // Simulates zonedSchedule replacing existing notification at 400000 + id
        activeScheduledDatesByNotifId[notifId] = g.payoutDueDate;
      }
    }
  }

  @override
  Future<void> cancelGamaeyaNotification(int gamaeyaId) async {
    activeScheduledDatesByNotifId.remove(
      NotificationService.gamaeyaNotificationId(gamaeyaId),
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late _FakeNotificationService fakeNotif;
  late GamaeyaRepositoryImpl repo;
  late DateTime fakeNow;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory());
    fakeNotif = _FakeNotificationService();
    fakeNow = DateTime.utc(2026, 5, 10, 10, 0);
    repo = GamaeyaRepositoryImpl(
      db,
      clock: () => fakeNow,
      notificationService: fakeNotif,
      reminderPrefs: GamaeyaReminderPrefs(),
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('Gamaeya Editing - Repository Locking & Behavior', () {
    test('1. Full edit allowed when no installment is paid and payout not received', () async {
      final id = await repo.addGamaeya(
        name: 'جمعية قديمة',
        monthlyAmount: 1000,
        totalMonths: 5,
        payoutTurn: 2,
        startDate: DateTime.utc(2026, 4, 1),
        payoutAmount: 5000,
      );

      await repo.updateGamaeya(
        id: id,
        name: 'جمعية جديدة',
        monthlyAmount: 2000,
        totalMonths: 6,
        payoutTurn: 4,
        startDate: DateTime.utc(2026, 5, 1),
        payoutAmount: 12000,
        reminderEnabled: true,
        reminderOffsetDays: 3,
      );

      final updated = await repo.getGamaeyaById(id);
      expect(updated, isNotNull);
      expect(updated!.name, equals('جمعية جديدة'));
      expect(updated.monthlyAmount, equals(2000));
      expect(updated.totalMonths, equals(6));
      expect(updated.payoutTurn, equals(4));
      expect(updated.startDate, equals(DateTime.utc(2026, 5, 1)));
      expect(updated.payoutAmount, equals(12000));
      expect(updated.reminderEnabled, isTrue);
      expect(updated.reminderOffsetDays, equals(3));

      // Reminder rescheduled to new payout turn date under 400000 + id
      expect(
        fakeNotif.activeScheduledDatesByNotifId[400000 + id],
        equals(updated.payoutDueDate),
      );
    });

    test('2. After one paid installment: only name and payout turn change; locked fields refused', () async {
      final start = DateTime.utc(2026, 4, 1);
      final id = await repo.addGamaeya(
        name: 'جمعية العيلة',
        monthlyAmount: 1000,
        totalMonths: 5,
        payoutTurn: 2,
        startDate: start,
        payoutAmount: 5000,
      );
      await repo.payInstallment(
        gamaeyaId: id,
        monthNumber: 1,
        paidAt: DateTime.utc(2026, 4, 5),
      );

      // Refuses monthlyAmount change
      await expectLater(
        () => repo.updateGamaeya(
          id: id,
          name: 'جمعية العيلة',
          monthlyAmount: 1500,
          totalMonths: 5,
          payoutTurn: 2,
          startDate: start,
          payoutAmount: 5000,
        ),
        throwsA(isA<GamaeyaEditLockedException>()),
      );

      // Refuses totalMonths change
      await expectLater(
        () => repo.updateGamaeya(
          id: id,
          name: 'جمعية العيلة',
          monthlyAmount: 1000,
          totalMonths: 6,
          payoutTurn: 2,
          startDate: start,
          payoutAmount: 5000,
        ),
        throwsA(isA<GamaeyaEditLockedException>()),
      );

      // Refuses startDate change
      await expectLater(
        () => repo.updateGamaeya(
          id: id,
          name: 'جمعية العيلة',
          monthlyAmount: 1000,
          totalMonths: 5,
          payoutTurn: 2,
          startDate: DateTime.utc(2026, 3, 1),
          payoutAmount: 5000,
        ),
        throwsA(isA<GamaeyaEditLockedException>()),
      );

      // Refuses payoutAmount change
      await expectLater(
        () => repo.updateGamaeya(
          id: id,
          name: 'جمعية العيلة',
          monthlyAmount: 1000,
          totalMonths: 5,
          payoutTurn: 2,
          startDate: start,
          payoutAmount: 6000,
        ),
        throwsA(isA<GamaeyaEditLockedException>()),
      );

      // Invalid payoutTurn refused
      await expectLater(
        () => repo.updateGamaeya(
          id: id,
          name: 'جمعية العيلة',
          monthlyAmount: 1000,
          totalMonths: 5,
          payoutTurn: 6,
          startDate: start,
          payoutAmount: 5000,
        ),
        throwsA(isA<ArgumentError>()),
      );

      // Valid edit of name & payoutTurn succeeds
      final countBefore = fakeNotif.rescheduledSnapshots.length;
      await repo.updateGamaeya(
        id: id,
        name: 'جمعية العيلة المعدلة',
        monthlyAmount: 1000,
        totalMonths: 5,
        payoutTurn: 4,
        startDate: start,
        payoutAmount: 5000,
      );

      final updated = await repo.getGamaeyaById(id);
      expect(updated!.name, equals('جمعية العيلة المعدلة'));
      expect(updated.payoutTurn, equals(4));
      expect(updated.monthlyAmount, equals(1000));
      expect(updated.totalMonths, equals(5));
      expect(fakeNotif.rescheduledSnapshots.length, equals(countBefore + 1));
      expect(
        fakeNotif.activeScheduledDatesByNotifId[400000 + id],
        equals(DateTime.utc(2026, 7, 1)),
      );
      // Single key in map => no duplicate notification IDs
      expect(
        fakeNotif.activeScheduledDatesByNotifId.keys
            .where((k) => k == 400000 + id)
            .length,
        equals(1),
      );
    });

    test('3. After payout received: only name changes; payoutTurn and schedule locked', () async {
      final start = DateTime.utc(2026, 4, 1);
      final id = await repo.addGamaeya(
        name: 'جمعية الشغل',
        monthlyAmount: 1000,
        totalMonths: 3,
        payoutTurn: 1,
        startDate: start,
        payoutAmount: 3000,
      );
      await repo.payInstallment(
        gamaeyaId: id,
        monthNumber: 1,
        paidAt: DateTime.utc(2026, 4, 2),
      );
      await repo.payInstallment(
        gamaeyaId: id,
        monthNumber: 2,
        paidAt: DateTime.utc(2026, 5, 2),
      );
      await repo.receivePayout(
        gamaeyaId: id,
        receivedAt: DateTime.utc(2026, 5, 3),
      );

      // Refuses payoutTurn change
      await expectLater(
        () => repo.updateGamaeya(
          id: id,
          name: 'جمعية الشغل',
          monthlyAmount: 1000,
          totalMonths: 3,
          payoutTurn: 3,
          startDate: start,
          payoutAmount: 3000,
        ),
        throwsA(isA<GamaeyaEditLockedException>()),
      );

      // Allows name-only update
      await repo.updateGamaeya(
        id: id,
        name: 'جمعية الشغل - اسم جديد',
        monthlyAmount: 1000,
        totalMonths: 3,
        payoutTurn: 1,
        startDate: start,
        payoutAmount: 3000,
      );

      final updated = await repo.getGamaeyaById(id);
      expect(updated!.name, equals('جمعية الشغل - اسم جديد'));
      expect(updated.payoutTurn, equals(1));
      expect(updated.hasReceivedPayout, isTrue);
    });

    test('4. Cancelled and completed gamaeyas refuse every edit', () async {
      final start = DateTime.utc(2026, 3, 1);

      // Cancelled gamaeya (with 1 paid installment so it marks cancelled rather than deleted)
      final cancelledId = await repo.addGamaeya(
        name: 'جمعية ملغية',
        monthlyAmount: 500,
        totalMonths: 4,
        payoutTurn: 2,
        startDate: start,
        payoutAmount: 2000,
      );
      await repo.payInstallment(
        gamaeyaId: cancelledId,
        monthNumber: 1,
        paidAt: DateTime.utc(2026, 3, 2),
      );
      await repo.cancelGamaeya(cancelledId);

      await expectLater(
        () => repo.updateGamaeya(
          id: cancelledId,
          name: 'اسم جديد',
          monthlyAmount: 500,
          totalMonths: 4,
          payoutTurn: 2,
          startDate: start,
          payoutAmount: 2000,
        ),
        throwsA(isA<GamaeyaCancelledException>()),
      );

      // Completed gamaeya (all months paid)
      final completedId = await repo.addGamaeya(
        name: 'جمعية مكتملة',
        monthlyAmount: 500,
        totalMonths: 2,
        payoutTurn: 1,
        startDate: start,
        payoutAmount: 1000,
      );
      await repo.payInstallment(
        gamaeyaId: completedId,
        monthNumber: 1,
        paidAt: DateTime.utc(2026, 3, 2),
      );
      await repo.payInstallment(
        gamaeyaId: completedId,
        monthNumber: 2,
        paidAt: DateTime.utc(2026, 4, 2),
      );

      await expectLater(
        () => repo.updateGamaeya(
          id: completedId,
          name: 'اسم جديد',
          monthlyAmount: 500,
          totalMonths: 2,
          payoutTurn: 1,
          startDate: start,
          payoutAmount: 1000,
        ),
        throwsA(isA<GamaeyaEditLockedException>()),
      );
    });

    test('5. Rename leaves past transactions (amounts, links, and stored descriptions) untouched', () async {
      final start = DateTime.utc(2026, 4, 1);
      final id = await repo.addGamaeya(
        name: 'اسم أصلي',
        monthlyAmount: 1000,
        totalMonths: 3,
        payoutTurn: 1,
        startDate: start,
        payoutAmount: 3000,
      );
      await repo.payInstallment(
        gamaeyaId: id,
        monthNumber: 1,
        paidAt: DateTime.utc(2026, 4, 2),
      );
      final payoutTxId = await repo.receivePayout(
        gamaeyaId: id,
        receivedAt: DateTime.utc(2026, 4, 10),
      );

      final txsBefore = await db.select(db.transactions).get();
      expect(txsBefore.length, equals(2));

      await repo.updateGamaeya(
        id: id,
        name: 'اسم معدّل',
        monthlyAmount: 1000,
        totalMonths: 3,
        payoutTurn: 1,
        startDate: start,
        payoutAmount: 3000,
      );

      final txsAfter = await db.select(db.transactions).get();
      expect(txsAfter.length, equals(2));
      for (int i = 0; i < txsBefore.length; i++) {
        expect(txsAfter[i].id, equals(txsBefore[i].id));
        expect(txsAfter[i].amount, equals(txsBefore[i].amount));
        expect(txsAfter[i].description, equals(txsBefore[i].description));
      }
      final g = await repo.getGamaeyaById(id);
      expect(g!.payoutTransactionId, equals(payoutTxId));
    });
  });

  group('Gamaeya Editing - UI & Lock Notes Tests', () {
    Widget wrapScreen(Widget child) {
      return ProviderScope(
        overrides: [
          gamaeyaRepositoryProvider.overrideWithValue(repo),
        ],
        child: MaterialApp(
          locale: const Locale('ar'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: child,
        ),
      );
    }

    testWidgets('AddGamaeyaScreen shows all fields enabled when paidCount == 0', (tester) async {
      final item = GamaeyaItem(
        id: 1,
        name: 'جمعية 1',
        monthlyAmount: 1000,
        totalMonths: 6,
        payoutTurn: 2,
        startDate: DateTime.utc(2026, 5, 1),
        payoutAmount: 6000,
        createdAt: DateTime.utc(2026, 5, 1),
        paidCount: 0,
      );

      await tester.pumpWidget(wrapScreen(AddGamaeyaScreen(gamaeyaToEdit: item)));
      await tester.pumpAndSettle();

      expect(find.text('تعديل الجمعية'), findsOneWidget);
      final fields = tester.widgetList<TextField>(find.byType(TextField)).toList();
      expect(fields.length, equals(5));
      expect(fields.every((f) => f.enabled == true), isTrue);
      expect(
        find.text('اتقفلوا بعد ما دفعت أول قسط علشان حساباتك ماتتلخبطش.'),
        findsNothing,
      );
    });

    testWidgets('AddGamaeyaScreen locks 4 schedule fields with Arabic note when paidCount > 0', (tester) async {
      final item = GamaeyaItem(
        id: 2,
        name: 'جمعية 2',
        monthlyAmount: 1000,
        totalMonths: 6,
        payoutTurn: 2,
        startDate: DateTime.utc(2026, 5, 1),
        payoutAmount: 6000,
        createdAt: DateTime.utc(2026, 5, 1),
        paidCount: 1,
      );

      await tester.pumpWidget(wrapScreen(AddGamaeyaScreen(gamaeyaToEdit: item)));
      await tester.pumpAndSettle();

      final fields = tester.widgetList<TextField>(find.byType(TextField)).toList();
      expect(fields.length, equals(5));
      // 0: name (enabled), 1: monthly (disabled), 2: months (disabled), 3: payoutTurn (enabled), 4: payoutAmount (disabled)
      expect(fields[0].enabled, isTrue);
      expect(fields[1].enabled, isFalse);
      expect(fields[2].enabled, isFalse);
      expect(fields[3].enabled, isTrue);
      expect(fields[4].enabled, isFalse);

      expect(
        find.text('اتقفلوا بعد ما دفعت أول قسط علشان حساباتك ماتتلخبطش.'),
        findsOneWidget,
      );
      expect(
        find.text('القبض اتسجّل كدخل فعلي، فمينفعش تغيّر دوره.'),
        findsNothing,
      );
    });

    testWidgets('AddGamaeyaScreen locks payoutTurn too with Arabic note when payout is received', (tester) async {
      final item = GamaeyaItem(
        id: 3,
        name: 'جمعية 3',
        monthlyAmount: 1000,
        totalMonths: 6,
        payoutTurn: 2,
        startDate: DateTime.utc(2026, 5, 1),
        payoutAmount: 6000,
        createdAt: DateTime.utc(2026, 5, 1),
        paidCount: 2,
        hasReceivedPayout: true,
        payoutTransactionId: 99,
      );

      await tester.pumpWidget(wrapScreen(AddGamaeyaScreen(gamaeyaToEdit: item)));
      await tester.pumpAndSettle();

      final fields = tester.widgetList<TextField>(find.byType(TextField)).toList();
      expect(fields.length, equals(5));
      expect(fields[0].enabled, isTrue);
      expect(fields[1].enabled, isFalse);
      expect(fields[2].enabled, isFalse);
      expect(fields[3].enabled, isFalse);
      expect(fields[4].enabled, isFalse);

      expect(
        find.text('القبض اتسجّل كدخل فعلي، فمينفعش تغيّر دوره.'),
        findsOneWidget,
      );
      expect(
        find.text('اتقفلوا بعد ما دفعت أول قسط علشان حساباتك ماتتلخبطش.'),
        findsOneWidget,
      );
    });

    testWidgets('GamaeyaDetailsScreen shows edit button only when not cancelled and not completed', (tester) async {
      final activeId = await repo.addGamaeya(
        name: 'جمعية نشطة',
        monthlyAmount: 1000,
        totalMonths: 2,
        payoutTurn: 1,
        startDate: DateTime.utc(2026, 4, 1),
        payoutAmount: 2000,
      );

      final container = ProviderContainer(
        overrides: [
          gamaeyaRepositoryProvider.overrideWithValue(repo),
        ],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            locale: const Locale('ar'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: GamaeyaDetailsScreen(gamaeyaId: activeId),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.edit_outlined), findsOneWidget);

      // Complete all installments -> edit button disappears
      await repo.payInstallment(
        gamaeyaId: activeId,
        monthNumber: 1,
        paidAt: DateTime.utc(2026, 4, 2),
      );
      await repo.payInstallment(
        gamaeyaId: activeId,
        monthNumber: 2,
        paidAt: DateTime.utc(2026, 5, 2),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.edit_outlined), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
      await tester.pump(const Duration(milliseconds: 50));
    });
  });
}
