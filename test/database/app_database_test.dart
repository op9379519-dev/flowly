import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flowly/core/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test('seeds default settings, categories, and note folders on open', () async {
    final settings = await db.getSettingsMap();
    expect(settings['theme_mode'], 'dark');
    expect(settings['invoice_prefix'], 'FLW');

    final cats = await db.getCategories();
    expect(cats.any((c) => c.type == 'expense' && c.name == 'Food & Chai'), isTrue);
    expect(cats.any((c) => c.type == 'income' && c.name == 'Client Payment'), isTrue);

    final folders = await db.select(db.noteFolders).get();
    expect(folders.length, greaterThanOrEqualTo(3));
  });

  test('task subtasks cascade delete when parent task is deleted', () async {
    final taskId = await db.addTask(
      TasksCompanion.insert(title: 'Ship Flowly', priority: const Value('high')),
    );
    await db.addSubtask(taskId, 'Write tests');
    await db.addSubtask(taskId, 'Build APK');

    expect((await db.select(db.subtasks).get()).length, 2);

    await db.deleteTaskById(taskId);
    expect((await db.select(db.subtasks).get()), isEmpty);
  });

  test('marking client payment received syncs linked income transaction once', () async {
    final clientId = await db.addClient(ClientsCompanion.insert(name: 'Verma Co'));
    final projectId = await db.addProject(
      ProjectsCompanion.insert(
        clientId: clientId,
        name: 'Website Redesign',
        budgetPaise: const Value(5000000),
      ),
    );
    final payId = await db.addPayment(
      ProjectPaymentsCompanion.insert(
        clientId: clientId,
        projectId: projectId,
        amountPaise: 2500000,
        status: const Value('pending'),
      ),
    );

    expect(await db.select(db.transactions).get(), isEmpty);

    await db.markPaymentReceived(payId, paymentMode: 'upi');
    await db.markPaymentReceived(payId, paymentMode: 'upi'); // idempotent!

    final txns = await db.select(db.transactions).get();
    expect(txns.length, 1);
    expect(txns.first.type, 'income');
    expect(txns.first.amountPaise, 2500000);
    expect(txns.first.paymentId, payId);

    await db.deletePaymentById(payId);
    expect(await db.select(db.transactions).get(), isEmpty);
  });

  test('lead follow-up date is cleared for not_interested, won, and lost', () async {
    final followUp = DateTime(2027, 1, 5, 11, 0);
    final leadId = await db.addLead(
      LeadsCompanion.insert(
        businessName: 'Sharma Sweets',
        phone: const Value('9876543210'),
        status: const Value('new_lead'),
        followUpAt: Value(followUp),
      ),
    );
    var lead = await (db.select(db.leads)..where((t) => t.id.equals(leadId)))
        .getSingle();
    expect(lead.followUpAt, isNotNull);

    await db.updateLeadById(
      leadId,
      LeadsCompanion(
        status: const Value('not_interested'),
        followUpAt: Value(followUp),
      ),
    );
    lead = await (db.select(db.leads)..where((t) => t.id.equals(leadId)))
        .getSingle();
    expect(lead.status, 'not_interested');
    expect(lead.followUpAt, isNull);

    // Even trying to re-set follow-up while not_interested keeps it null.
    await db.updateLeadById(
      leadId,
      LeadsCompanion(followUpAt: Value(followUp)),
    );
    lead = await (db.select(db.leads)..where((t) => t.id.equals(leadId)))
        .getSingle();
    expect(lead.followUpAt, isNull);
  });

  test('convertActionItemToTask creates linked task atomically once', () async {
    final meetingId = await db.addMeeting(
      MeetingsCompanion.insert(
        title: 'Kickoff Call',
        startsAt: DateTime(2026, 12, 26, 11, 0),
        endsAt: DateTime(2026, 12, 26, 11, 45),
      ),
    );
    final itemId = await db.addActionItem(meetingId, 'Send wireframe link');

    final taskId1 = await db.convertActionItemToTask(itemId);
    final taskId2 = await db.convertActionItemToTask(itemId);
    expect(taskId1, taskId2);

    final tasks = await db.select(db.tasks).get();
    expect(tasks.length, 1);
    expect(tasks.first.meetingId, meetingId);
    expect(tasks.first.title, 'Send wireframe link');
  });

  test('searchNotes skips locked note body content', () async {
    await db.addNote(
      NotesCompanion.insert(
        title: const Value('Private Vault'),
        body: const Value('supersecretbankpin'),
        isLocked: const Value(true),
      ),
    );
    await db.addNote(
      NotesCompanion.insert(
        title: const Value('Open Note'),
        body: const Value('supersecretbankpin mentioned here'),
        isLocked: const Value(false),
      ),
    );

    final results = await db.searchNotes('supersecretbankpin');
    expect(results.length, 1);
    expect(results.first.title, 'Open Note');

    final byTitle = await db.searchNotes('Private');
    expect(byTitle.length, 1);
    expect(byTitle.first.isLocked, isTrue);
  });

  test('startTimer ensures at most one active running timer', () async {
    final cId = await db.addClient(ClientsCompanion.insert(name: 'Acme'));
    final p1 = await db.addProject(
      ProjectsCompanion.insert(clientId: cId, name: 'App'),
    );
    final p2 = await db.addProject(
      ProjectsCompanion.insert(clientId: cId, name: 'Web'),
    );

    await db.startTimer(projectId: p1, description: 'Phase 1');
    await db.startTimer(projectId: p2, description: 'Phase 2');

    final active = await (db.select(db.timeEntries)
          ..where((t) => t.endedAt.isNull()))
        .get();
    expect(active.length, 1);
    expect(active.first.projectId, p2);

    final all = await db.select(db.timeEntries).get();
    expect(all.length, 2);
    expect(all.where((e) => e.endedAt != null).length, 1);
  });

  test('invoice numbers increment sequentially with configured prefix', () async {
    await db.setSetting('invoice_prefix', 'TXO');
    final n1 = await db.generateNextInvoiceNumber();
    final n2 = await db.generateNextInvoiceNumber();
    expect(n1, endsWith('-0001'));
    expect(n2, endsWith('-0002'));
    expect(n1, startsWith('TXO-'));
  });

  test('subscription renewal advances renewal date by billing cycle', () async {
    final id = await db.addSubscription(
      SubscriptionsCompanion.insert(
        name: 'flowly.in',
        category: const Value('domain'),
        billingCycle: const Value('yearly'),
        renewalDate: DateTime(2027, 1, 15),
      ),
    );
    await db.markSubscriptionRenewed(id);
    final updated = await (db.select(db.subscriptions)
          ..where((t) => t.id.equals(id)))
        .getSingle();
    expect(updated.renewalDate, DateTime(2028, 1, 15));
  });
}
