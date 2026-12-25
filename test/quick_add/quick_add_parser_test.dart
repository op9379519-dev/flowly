import 'package:flowly/features/quick_add/domain/quick_add_models.dart';
import 'package:flowly/features/quick_add/domain/quick_add_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Friday, Dec 25, 2026 10:00 AM
  final now = DateTime(2026, 12, 25, 10, 0);

  group('QuickAddParser - Hinglish & English', () {
    test('"kal 5 baje client call" parses tomorrow 17:00', () {
      final r = QuickAddParser.parse('kal 5 baje client call', now: now);
      expect(r.type, QuickAddType.meeting);
      expect(r.alternateType, QuickAddType.task);
      expect(r.dateTime, DateTime(2026, 12, 26, 17, 0));
      expect(r.title.toLowerCase(), contains('client call'));
    });

    test('"200 chai" parses expense ₹200 Food & Chai', () {
      final r = QuickAddParser.parse('200 chai', now: now);
      expect(r.type, QuickAddType.expense);
      expect(r.amountPaise, 20000);
      expect(r.suggestedCategory, 'Food & Chai');
      expect(r.paymentMode, 'upi');
    });

    test('"500 cash petrol" parses cash transport expense', () {
      final r = QuickAddParser.parse('500 cash petrol', now: now);
      expect(r.type, QuickAddType.expense);
      expect(r.amountPaise, 50000);
      expect(r.paymentMode, 'cash');
      expect(r.suggestedCategory, 'Transport');
    });

    test('"₹1,250.50 zomato card" parses decimal rupee card expense', () {
      final r = QuickAddParser.parse('₹1,250.50 zomato card', now: now);
      expect(r.type, QuickAddType.expense);
      expect(r.amountPaise, 125050);
      expect(r.paymentMode, 'card');
      expect(r.suggestedCategory, 'Food & Chai');
    });

    test('"15000 mila acme logo upi" parses income', () {
      final r = QuickAddParser.parse('15000 mila acme logo upi', now: now);
      expect(r.type, QuickAddType.income);
      expect(r.amountPaise, 1500000);
      expect(r.paymentMode, 'upi');
      expect(r.suggestedCategory, 'Client Payment');
    });

    test('"15k salary received bank" parses shorthand k income', () {
      final r = QuickAddParser.parse('15k salary received bank', now: now);
      expect(r.type, QuickAddType.income);
      expect(r.amountPaise, 1500000);
      expect(r.paymentMode, 'bank');
      expect(r.suggestedCategory, 'Salary');
    });

    test('"parso subah 9 baje dentist reminder" parses day after tomorrow 09:00', () {
      final r = QuickAddParser.parse(
        'parso subah 9 baje dentist reminder',
        now: now,
      );
      expect(r.type, QuickAddType.reminder);
      expect(r.dateTime, DateTime(2026, 12, 27, 9, 0));
      expect(r.title.toLowerCase(), contains('dentist'));
    });

    test('"roz subah 8 baje paani" parses daily reminder', () {
      final r = QuickAddParser.parse('roz subah 8 baje paani', now: now);
      expect(r.type, QuickAddType.reminder);
      expect(r.repeatRule, 'daily');
      expect(r.dateTime?.hour, 8);
      expect(r.dateTime?.minute, 0);
      // 8 AM already passed at 10 AM -> bumps to tomorrow
      expect(r.dateTime?.day, 26);
    });

    test('"har hafte monday 10am team sync" parses weekly repeat', () {
      final r = QuickAddParser.parse('har hafte monday 10am team sync', now: now);
      expect(r.type, QuickAddType.reminder);
      expect(r.repeatRule, 'weekly');
      expect(r.dateTime, DateTime(2026, 12, 28, 10, 0));
    });

    test('"har mahine rent bill remind" parses monthly repeat', () {
      final r = QuickAddParser.parse('har mahine rent bill remind', now: now);
      expect(r.type, QuickAddType.reminder);
      expect(r.repeatRule, 'monthly');
    });

    test('"har saal domain renew" parses yearly repeat', () {
      final r = QuickAddParser.parse('har saal domain renew', now: now);
      expect(r.type, QuickAddType.reminder);
      expect(r.repeatRule, 'yearly');
    });

    test('"30 min baad chai break remind" parses relative Hinglish duration', () {
      final r = QuickAddParser.parse('30 min baad chai break remind', now: now);
      expect(r.type, QuickAddType.reminder);
      expect(r.dateTime, DateTime(2026, 12, 25, 10, 30));
    });

    test('"in 2 hours deploy site" parses relative English duration', () {
      final r = QuickAddParser.parse('in 2 hours deploy site', now: now);
      expect(r.type, QuickAddType.task);
      expect(r.dateTime, DateTime(2026, 12, 25, 12, 0));
    });

    test('"lead Sharma Bakery 9876543210 no website" parses lead', () {
      final r = QuickAddParser.parse(
        'lead Sharma Bakery 9876543210 no website',
        now: now,
      );
      expect(r.type, QuickAddType.lead);
      expect(r.title, 'Sharma Bakery');
      expect(r.phone, '9876543210');
      expect(r.hasWebsite, isFalse);
    });

    test('"note: homepage hero copy idea" parses note', () {
      final r = QuickAddParser.parse(
        'note: homepage hero copy idea',
        now: now,
      );
      expect(r.type, QuickAddType.note);
      expect(r.title, 'Homepage hero copy idea');
    });

    test('"urgent send invoice to Verma today 6:30 pm" parses urgent task', () {
      final r = QuickAddParser.parse(
        'urgent send invoice to Verma today 6:30 pm',
        now: now,
      );
      expect(r.type, QuickAddType.task);
      expect(r.priority, 'urgent');
      expect(r.dateTime, DateTime(2026, 12, 25, 18, 30));
    });

    test('"zaroori server backup" parses urgent Hindi keyword', () {
      final r = QuickAddParser.parse('zaroori server backup', now: now);
      expect(r.type, QuickAddType.task);
      expect(r.priority, 'urgent');
    });

    test('"shaam 7 baje gym" parses 19:00', () {
      final r = QuickAddParser.parse('shaam 7 baje gym', now: now);
      expect(r.dateTime, DateTime(2026, 12, 25, 19, 0));
    });

    test('"raat 10 baje reading" parses 22:00', () {
      final r = QuickAddParser.parse('raat 10 baje reading', now: now);
      expect(r.dateTime, DateTime(2026, 12, 25, 22, 0));
    });

    test('"28 dec zoom call with Rahul 11am" parses named month meeting', () {
      final r = QuickAddParser.parse(
        '28 dec zoom call with Rahul 11am',
        now: now,
      );
      expect(r.type, QuickAddType.meeting);
      expect(r.dateTime, DateTime(2026, 12, 28, 11, 0));
    });

    test('"05/01 16:00 review deck" rolls next year when date passed', () {
      final r = QuickAddParser.parse('05/01 16:00 review deck', now: now);
      expect(r.dateTime, DateTime(2027, 1, 5, 16, 0));
    });

    test('"350 rs recharge jio paytm" extracts amount, category and UPI mode', () {
      final r = QuickAddParser.parse('350 rs recharge jio paytm', now: now);
      expect(r.type, QuickAddType.expense);
      expect(r.amountPaise, 35000);
      expect(r.paymentMode, 'upi');
      expect(r.suggestedCategory, 'Bills & Recharge');
    });

    test('"5 baje" is NOT misclassified as ₹5 expense', () {
      final r = QuickAddParser.parse('kal 5 baje standup', now: now);
      expect(r.type, QuickAddType.meeting);
      expect(r.amountPaise, isNull);
    });
  });
}
