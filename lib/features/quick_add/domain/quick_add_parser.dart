import 'quick_add_models.dart';

/// Pure-Dart rule-based Hinglish + English Quick Add parser.
/// Handles examples like:
/// - "kal 5 baje client call"
/// - "200 chai"
/// - "500 cash petrol"
/// - "15000 mila acme logo upi"
/// - "parso subah 9 baje dentist reminder"
/// - "roz subah 8 baje paani"
/// - "lead Sharma Bakery 9876543210 no website"
/// - "note: homepage layout ideas"
class QuickAddParser {
  QuickAddParser._();

  static const _expenseCategoryRules = <String, List<String>>{
    'Food & Chai': [
      'chai',
      'tea',
      'coffee',
      'food',
      'lunch',
      'dinner',
      'breakfast',
      'khana',
      'nashta',
      'snacks',
      'samosa',
      'pizza',
      'burger',
      'biryani',
      'zomato',
      'swiggy',
      'grocery',
      'groceries',
      'sabzi',
      'milk',
      'doodh',
    ],
    'Transport': [
      'petrol',
      'diesel',
      'fuel',
      'uber',
      'ola',
      'rapido',
      'auto',
      'cab',
      'metro',
      'bus',
      'train',
      'ticket',
      'parking',
      'toll',
      'kiraya',
    ],
    'Bills & Recharge': [
      'recharge',
      'bill',
      'bijli',
      'electricity',
      'wifi',
      'broadband',
      'jio',
      'airtel',
      'vi',
      'gas',
      'water',
      'emi',
    ],
    'Shopping': [
      'amazon',
      'flipkart',
      'myntra',
      'clothes',
      'shoes',
      'shopping',
      'kapde',
      'gift',
    ],
    'Software & Tools': [
      'domain',
      'hosting',
      'ssl',
      'server',
      'cloud',
      'software',
      'app',
      'subscription',
      'figma',
      'canva',
    ],
    'Health': [
      'medicine',
      'dawai',
      'doctor',
      'hospital',
      'chemist',
      'pharmacy',
      'gym',
      'health',
    ],
    'Rent & Utilities': ['rent', 'kiraya ghar', 'maintenance', 'society'],
    'Entertainment': ['movie', 'cinema', 'netflix', 'spotify', 'game', 'party'],
  };

  static const _incomeKeywords = [
    'income',
    'received',
    'mila',
    'mili',
    'mile',
    'aaya',
    'aayi',
    'kamai',
    'salary',
    'payout',
    'payment received',
    'got paid',
    'refund',
    'cashback',
    'bonus',
  ];

  static const _expenseKeywords = [
    'spent',
    'expense',
    'kharch',
    'kharcha',
    'paid',
    'diya',
    'diye',
    'bought',
    'buy',
  ];

  static const _weekdayMap = <String, int>{
    'monday': DateTime.monday,
    'mon': DateTime.monday,
    'somwar': DateTime.monday,
    'somvaar': DateTime.monday,
    'tuesday': DateTime.tuesday,
    'tue': DateTime.tuesday,
    'tues': DateTime.tuesday,
    'mangalwar': DateTime.tuesday,
    'mangalvaar': DateTime.tuesday,
    'wednesday': DateTime.wednesday,
    'wed': DateTime.wednesday,
    'budhwar': DateTime.wednesday,
    'budhvaar': DateTime.wednesday,
    'thursday': DateTime.thursday,
    'thu': DateTime.thursday,
    'thur': DateTime.thursday,
    'thurs': DateTime.thursday,
    'guruwar': DateTime.thursday,
    'guruvaar': DateTime.thursday,
    'veerwar': DateTime.thursday,
    'friday': DateTime.friday,
    'fri': DateTime.friday,
    'shukrawar': DateTime.friday,
    'shukravaar': DateTime.friday,
    'saturday': DateTime.saturday,
    'sat': DateTime.saturday,
    'shaniwar': DateTime.saturday,
    'shanivaar': DateTime.saturday,
    'sunday': DateTime.sunday,
    'sun': DateTime.sunday,
    'raviwar': DateTime.sunday,
    'ravivaar': DateTime.sunday,
  };

  static const _monthMap = <String, int>{
    'jan': 1,
    'january': 1,
    'feb': 2,
    'february': 2,
    'mar': 3,
    'march': 3,
    'apr': 4,
    'april': 4,
    'may': 5,
    'jun': 6,
    'june': 6,
    'jul': 7,
    'july': 7,
    'aug': 8,
    'august': 8,
    'sep': 9,
    'sept': 9,
    'september': 9,
    'oct': 10,
    'october': 10,
    'nov': 11,
    'november': 11,
    'dec': 12,
    'december': 12,
  };

  static ParsedQuickAdd parse(String input, {DateTime? now}) {
    final ref = now ?? DateTime.now();
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      return ParsedQuickAdd(rawInput: input, type: QuickAddType.task, title: '');
    }

    var working = trimmed;
    final lower = working.toLowerCase();

    // 1. Explicit prefix shortcuts: "note:", "idea:", "likh lo", "lead:"
    final notePrefix = RegExp(
      r'^(note|idea|likh\s*lo|memo)\s*[:\-]?\s+',
      caseSensitive: false,
    );
    if (notePrefix.hasMatch(working)) {
      final clean = working.replaceFirst(notePrefix, '').trim();
      return ParsedQuickAdd(
        rawInput: input,
        type: QuickAddType.note,
        title: _capitalize(clean),
      );
    }

    // 2. Lead detection (explicit "lead" keyword or phone number + website cue)
    final phoneMatch = RegExp(r'(?:\+91[\s\-]?)?[6-9]\d{9}\b|\b\d{10,12}\b')
        .firstMatch(working);
    final startsWithLead = RegExp(
      r'^lead\s*[:\-]?\s+',
      caseSensitive: false,
    ).hasMatch(working);
    final mentionsWebsite =
        lower.contains('no website') ||
        lower.contains('without website') ||
        lower.contains('website nahi') ||
        lower.contains('no site') ||
        lower.contains('has website') ||
        lower.contains('website hai');

    if (startsWithLead || (phoneMatch != null && mentionsWebsite)) {
      final phone = phoneMatch?.group(0)?.replaceAll(RegExp(r'[^\d+]'), '');
      bool? hasWebsite;
      if (lower.contains('no website') ||
          lower.contains('without website') ||
          lower.contains('website nahi') ||
          lower.contains('no site')) {
        hasWebsite = false;
      } else if (lower.contains('has website') ||
          lower.contains('website hai')) {
        hasWebsite = true;
      }
      var title = working
          .replaceFirst(RegExp(r'^lead\s*[:\-]?\s*', caseSensitive: false), '')
          .replaceAll(phoneMatch?.group(0) ?? '', '')
          .replaceAll(
            RegExp(
              r'\b(no\s+website|without\s+website|website\s+nahi|no\s+site|has\s+website|website\s+hai)\b',
              caseSensitive: false,
            ),
            '',
          )
          .replaceAll(RegExp(r'\s{2,}'), ' ')
          .trim();
      if (title.isEmpty) title = 'New Lead';
      return ParsedQuickAdd(
        rawInput: input,
        type: QuickAddType.lead,
        title: _capitalize(title),
        phone: phone,
        hasWebsite: hasWebsite ?? false,
      );
    }

    // 3. Extract recurrence
    var repeatRule = 'none';
    final repeatPatterns = <(RegExp, String)>[
      (
        RegExp(
          r'\b(daily|every\s*day|everyday|roz|roj|har\s*din|daily\s+once)\b',
          caseSensitive: false,
        ),
        'daily',
      ),
      (
        RegExp(r'\b(weekly|every\s*week|har\s*hafte)\b', caseSensitive: false),
        'weekly',
      ),
      (
        RegExp(
          r'\b(monthly|every\s*month|har\s*mahine)\b',
          caseSensitive: false,
        ),
        'monthly',
      ),
      (
        RegExp(r'\b(yearly|annually|every\s*year|har\s*saal)\b', caseSensitive: false),
        'yearly',
      ),
    ];
    for (final (regex, rule) in repeatPatterns) {
      if (regex.hasMatch(working)) {
        repeatRule = rule;
        working = working.replaceAll(regex, ' ');
        break;
      }
    }

    // 4. Extract priority
    var priority = 'medium';
    if (RegExp(r'\b(urgent|asap|zaroori|emergency|critical)\b', caseSensitive: false)
        .hasMatch(working)) {
      priority = 'urgent';
      working = working.replaceAll(
        RegExp(r'\b(urgent|asap|zaroori|emergency|critical)\b', caseSensitive: false),
        ' ',
      );
    } else if (RegExp(r'\b(high|important|imp)\b', caseSensitive: false)
        .hasMatch(working)) {
      priority = 'high';
      working = working.replaceAll(
        RegExp(r'\b(high|important|imp)\b', caseSensitive: false),
        ' ',
      );
    } else if (RegExp(r'\blow\s+priority\b', caseSensitive: false)
        .hasMatch(working)) {
      priority = 'low';
      working = working.replaceAll(
        RegExp(r'\blow\s+priority\b', caseSensitive: false),
        ' ',
      );
    }

    // 5. Extract payment mode
    var paymentMode = 'upi';
    final modePatterns = <(RegExp, String)>[
      (
        RegExp(r'\b(upi|gpay|google\s*pay|phonepe|paytm|bhim)\b', caseSensitive: false),
        'upi',
      ),
      (RegExp(r'\b(cash|nakad|naqad)\b', caseSensitive: false), 'cash'),
      (RegExp(r'\b(card|credit\s*card|debit\s*card|visa|mastercard)\b', caseSensitive: false), 'card'),
      (RegExp(r'\b(bank|neft|imps|rtgs|transfer)\b', caseSensitive: false), 'bank'),
    ];
    var hasExplicitMode = false;
    for (final (regex, mode) in modePatterns) {
      if (regex.hasMatch(working)) {
        paymentMode = mode;
        hasExplicitMode = true;
        working = working.replaceAll(regex, ' ');
        break;
      }
    }

    // 6. Relative duration ("in 30 min", "30 min baad", "2 ghante baad", "in 2 hours")
    DateTime? parsedDate;
    var hasExplicitDate = false;
    var hasExplicitTime = false;

    final inDurationEn = RegExp(
      r'\bin\s+(\d+)\s*(min|mins|minute|minutes|hr|hrs|hour|hours)\b',
      caseSensitive: false,
    ).firstMatch(working);
    final inDurationHi = RegExp(
      r'\b(\d+)\s*(min|mins|minute|minutes|ghante|ghanta|hr|hrs|hour|hours)\s*(?:ke\s+)?baad\b',
      caseSensitive: false,
    ).firstMatch(working);
    final relMatch = inDurationEn ?? inDurationHi;
    if (relMatch != null) {
      final qty = int.tryParse(relMatch.group(1)!) ?? 0;
      final unit = relMatch.group(2)!.toLowerCase();
      final duration = (unit.startsWith('h') || unit.startsWith('g'))
          ? Duration(hours: qty)
          : Duration(minutes: qty);
      parsedDate = ref.add(duration);
      hasExplicitDate = true;
      hasExplicitTime = true;
      working = working.replaceFirst(relMatch.group(0)!, ' ');
    }

    // 7. Time-of-day Hinglish qualifier
    String? todQualifier;
    final todMatch = RegExp(
      r'\b(subah|morning|dopahar|dopehar|afternoon|shaam|sham|evening|raat|night|tonight)\b',
      caseSensitive: false,
    ).firstMatch(working);
    if (todMatch != null) {
      todQualifier = todMatch.group(1)!.toLowerCase();
      if (todQualifier == 'tonight') {
        parsedDate = DateTime(ref.year, ref.month, ref.day);
        hasExplicitDate = true;
      }
      working = working.replaceFirst(todMatch.group(0)!, ' ');
    }

    // 8. Date keywords (only if not already set by relative duration)
    if (!hasExplicitDate) {
      final isoDate = RegExp(r'\b(\d{4})-(\d{1,2})-(\d{1,2})\b')
          .firstMatch(working);
      final slashDate = RegExp(r'\b(\d{1,2})/(\d{1,2})(?:/(\d{2,4}))?\b')
          .firstMatch(working);
      final namedMonth = RegExp(
        r'\b(\d{1,2})\s+(jan|january|feb|february|mar|march|apr|april|may|jun|june|jul|july|aug|august|sep|sept|september|oct|october|nov|november|dec|december)\b',
        caseSensitive: false,
      ).firstMatch(working);

      if (isoDate != null) {
        parsedDate = DateTime(
          int.parse(isoDate.group(1)!),
          int.parse(isoDate.group(2)!),
          int.parse(isoDate.group(3)!),
        );
        hasExplicitDate = true;
        working = working.replaceFirst(isoDate.group(0)!, ' ');
      } else if (slashDate != null) {
        final day = int.parse(slashDate.group(1)!);
        final month = int.parse(slashDate.group(2)!);
        var year = ref.year;
        if (slashDate.group(3) != null) {
          final rawY = int.parse(slashDate.group(3)!);
          year = rawY < 100 ? 2000 + rawY : rawY;
        }
        parsedDate = DateTime(year, month, day);
        if (slashDate.group(3) == null &&
            parsedDate.isBefore(DateTime(ref.year, ref.month, ref.day))) {
          parsedDate = DateTime(year + 1, month, day);
        }
        hasExplicitDate = true;
        working = working.replaceFirst(slashDate.group(0)!, ' ');
      } else if (namedMonth != null) {
        final day = int.parse(namedMonth.group(1)!);
        final month = _monthMap[namedMonth.group(2)!.toLowerCase()]!;
        parsedDate = DateTime(ref.year, month, day);
        if (parsedDate.isBefore(DateTime(ref.year, ref.month, ref.day))) {
          parsedDate = DateTime(ref.year + 1, month, day);
        }
        hasExplicitDate = true;
        working = working.replaceFirst(namedMonth.group(0)!, ' ');
      } else if (RegExp(
        r'\b(day\s+after\s+tomorrow|parso|parson)\b',
        caseSensitive: false,
      ).hasMatch(working)) {
        parsedDate = DateTime(ref.year, ref.month, ref.day + 2);
        hasExplicitDate = true;
        working = working.replaceAll(
          RegExp(
            r'\b(day\s+after\s+tomorrow|parso|parson)\b',
            caseSensitive: false,
          ),
          ' ',
        );
      } else if (RegExp(r'\b(tomorrow|tmrw|tmr|kal)\b', caseSensitive: false)
          .hasMatch(working)) {
        parsedDate = DateTime(ref.year, ref.month, ref.day + 1);
        hasExplicitDate = true;
        working = working.replaceAll(
          RegExp(r'\b(tomorrow|tmrw|tmr|kal)\b', caseSensitive: false),
          ' ',
        );
      } else if (RegExp(r'\b(today|aaj|aj)\b', caseSensitive: false)
          .hasMatch(working)) {
        parsedDate = DateTime(ref.year, ref.month, ref.day);
        hasExplicitDate = true;
        working = working.replaceAll(
          RegExp(r'\b(today|aaj|aj)\b', caseSensitive: false),
          ' ',
        );
      } else if (RegExp(r'\b(next\s+week|agle\s+hafte)\b', caseSensitive: false)
          .hasMatch(working)) {
        parsedDate = DateTime(ref.year, ref.month, ref.day + 7);
        hasExplicitDate = true;
        working = working.replaceAll(
          RegExp(r'\b(next\s+week|agle\s+hafte)\b', caseSensitive: false),
          ' ',
        );
      } else {
        for (final entry in _weekdayMap.entries) {
          final reg = RegExp('\\b${entry.key}\\b', caseSensitive: false);
          if (reg.hasMatch(working)) {
            var delta = (entry.value - ref.weekday) % 7;
            if (delta == 0) delta = 7;
            parsedDate = DateTime(ref.year, ref.month, ref.day + delta);
            hasExplicitDate = true;
            working = working.replaceAll(reg, ' ');
            break;
          }
        }
      }
    }

    // 9. Explicit time ("5 baje", "5:30 baje", "5pm", "5:30 pm", "17:00", "at 9")
    int? parsedHour;
    int parsedMinute = 0;

    if (!hasExplicitTime) {
      final bajeMatch = RegExp(
        r'\b(\d{1,2})(?::(\d{2}))?\s*baje\b',
        caseSensitive: false,
      ).firstMatch(working);
      final ampmMatch = RegExp(
        r'\b(\d{1,2})(?::(\d{2}))?\s*(am|pm)\b',
        caseSensitive: false,
      ).firstMatch(working);
      final militaryMatch = RegExp(r'\b([01]?\d|2[0-3]):([0-5]\d)\b')
          .firstMatch(working);
      final atMatch = RegExp(
        r'\bat\s+(\d{1,2})(?::(\d{2}))?\b',
        caseSensitive: false,
      ).firstMatch(working);

      if (bajeMatch != null) {
        parsedHour = int.parse(bajeMatch.group(1)!);
        parsedMinute = int.tryParse(bajeMatch.group(2) ?? '0') ?? 0;
        parsedHour = _applyTimeOfDayHeuristic(parsedHour, todQualifier);
        hasExplicitTime = true;
        working = working.replaceFirst(bajeMatch.group(0)!, ' ');
      } else if (ampmMatch != null) {
        parsedHour = int.parse(ampmMatch.group(1)!);
        parsedMinute = int.tryParse(ampmMatch.group(2) ?? '0') ?? 0;
        final isPm = ampmMatch.group(3)!.toLowerCase() == 'pm';
        if (isPm && parsedHour < 12) parsedHour += 12;
        if (!isPm && parsedHour == 12) parsedHour = 0;
        hasExplicitTime = true;
        working = working.replaceFirst(ampmMatch.group(0)!, ' ');
      } else if (militaryMatch != null) {
        parsedHour = int.parse(militaryMatch.group(1)!);
        parsedMinute = int.parse(militaryMatch.group(2)!);
        hasExplicitTime = true;
        working = working.replaceFirst(militaryMatch.group(0)!, ' ');
      } else if (atMatch != null) {
        parsedHour = int.parse(atMatch.group(1)!);
        parsedMinute = int.tryParse(atMatch.group(2) ?? '0') ?? 0;
        parsedHour = _applyTimeOfDayHeuristic(parsedHour, todQualifier);
        hasExplicitTime = true;
        working = working.replaceFirst(atMatch.group(0)!, ' ');
      } else if (todQualifier != null && !hasExplicitTime) {
        // Standalone "subah" / "shaam" / "raat" + maybe bare hour
        parsedHour = switch (todQualifier) {
          'subah' || 'morning' => 9,
          'dopahar' || 'dopehar' || 'afternoon' => 14,
          'shaam' || 'sham' || 'evening' => 18,
          'raat' || 'night' || 'tonight' => 21,
          _ => 9,
        };
        hasExplicitTime = true;
      }

      if (hasExplicitTime && parsedHour != null) {
        final baseDate = parsedDate ?? DateTime(ref.year, ref.month, ref.day);
        var candidate = DateTime(
          baseDate.year,
          baseDate.month,
          baseDate.day,
          parsedHour.clamp(0, 23),
          parsedMinute.clamp(0, 59),
        );
        // If no date specified and time already passed today, bump to tomorrow.
        if (!hasExplicitDate && candidate.isBefore(ref)) {
          candidate = candidate.add(const Duration(days: 1));
        }
        parsedDate = candidate;
      } else if (hasExplicitDate && parsedDate != null) {
        parsedDate = DateTime(
          parsedDate.year,
          parsedDate.month,
          parsedDate.day,
          9,
          0,
        );
      }
    }

    // 10. Amount extraction (after times/dates removed so "5 baje" isn't read as ₹5!)
    int? amountPaise;
    final moneyCurrencyMatch = RegExp(
      r'(?:₹|rs\.?|inr)\s*(\d+(?:,\d{2,3})*(?:\.\d{1,2})?\s*k?)|(\d+(?:,\d{2,3})*(?:\.\d{1,2})?\s*k?)\s*(?:rs\.?|rupaye|rupees|inr|₹)\b',
      caseSensitive: false,
    ).firstMatch(working);

    if (moneyCurrencyMatch != null) {
      final token = moneyCurrencyMatch.group(1) ?? moneyCurrencyMatch.group(2)!;
      amountPaise = _tokenToPaise(token);
      working = working.replaceFirst(moneyCurrencyMatch.group(0)!, ' ');
    } else {
      final bareAmount = RegExp(
        r'^\s*(\d+(?:,\d{2,3})*(?:\.\d{1,2})?\s*k?)\s+|\s+(\d+(?:,\d{2,3})*(?:\.\d{1,2})?\s*k?)\s*$',
        caseSensitive: false,
      ).firstMatch(working);
      if (bareAmount != null) {
        final token = bareAmount.group(1) ?? bareAmount.group(2)!;
        final isObviouslyMoneyContext =
            !hasExplicitTime &&
            repeatRule == 'none' &&
            !RegExp(
              r'\b(remind|yaad|meeting|meet|zoom|call|task)\b',
              caseSensitive: false,
            ).hasMatch(lower);
        if (isObviouslyMoneyContext ||
            _hasAnyKeyword(lower, _incomeKeywords) ||
            _hasAnyKeyword(lower, _expenseKeywords) ||
            hasExplicitMode) {
          amountPaise = _tokenToPaise(token);
          working = working.replaceFirst(bareAmount.group(0)!, ' ');
        }
      }
    }

    // 11. Intent classification
    final hasReminderCue =
        repeatRule != 'none' ||
        RegExp(
          r'\b(remind|reminder|yaad\s*dila|yaad\s*dilana|alarm)\b',
          caseSensitive: false,
        ).hasMatch(lower);
    final hasMeetingCue = RegExp(
      r'\b(meeting|meet|zoom|google\s*meet|sync|standup|baithak|client\s+call|call\s+with)\b',
      caseSensitive: false,
    ).hasMatch(lower);
    final hasIncomeCue = _hasAnyKeyword(lower, _incomeKeywords);
    final hasExpenseCue =
        _hasAnyKeyword(lower, _expenseKeywords) ||
        _matchExpenseCategory(lower) != null;

    // Remove filler cue words for a cleaner title
    working = working
        .replaceAll(
          RegExp(
            r'\b(remind\s+me\s+to|remind\s+me|remind|reminder|yaad\s+dilana|yaad\s+dila|spent|expense|kharch|kharcha|income|received|mila|mili|mile|rupaye|rupees|ka|ki|ke|ko|par|pe|for|on|to)\b',
            caseSensitive: false,
          ),
          ' ',
        )
        .replaceAll(RegExp(r'[\-:]+$|^[\-:]+'), ' ')
        .replaceAll(RegExp(r'\s{2,}'), ' ')
        .trim();

    QuickAddType type;
    QuickAddType? alternateType;
    String? suggestedCategory;

    if (amountPaise != null && amountPaise > 0) {
      if (hasIncomeCue) {
        type = QuickAddType.income;
        suggestedCategory = lower.contains('salary')
            ? 'Salary'
            : (lower.contains('refund') || lower.contains('cashback'))
            ? 'Refund / Cashback'
            : 'Client Payment';
        alternateType = QuickAddType.expense;
      } else if (hasExpenseCue || !hasReminderCue) {
        type = QuickAddType.expense;
        suggestedCategory = _matchExpenseCategory(lower) ?? 'Other Expense';
        alternateType = QuickAddType.income;
      } else {
        type = QuickAddType.reminder;
      }
    } else if (hasReminderCue) {
      type = QuickAddType.reminder;
      alternateType = QuickAddType.task;
    } else if (hasMeetingCue) {
      type = QuickAddType.meeting;
      alternateType = QuickAddType.task;
    } else {
      type = QuickAddType.task;
      if (hasExplicitTime) alternateType = QuickAddType.reminder;
    }

    final finalTitle = working.isEmpty
        ? (suggestedCategory ?? type.label)
        : _capitalize(working);

    return ParsedQuickAdd(
      rawInput: input,
      type: type,
      title: finalTitle,
      amountPaise: amountPaise,
      paymentMode: paymentMode,
      suggestedCategory: suggestedCategory,
      dateTime: parsedDate,
      hasExplicitTime: hasExplicitTime,
      repeatRule: repeatRule,
      priority: priority,
      alternateType: alternateType,
    );
  }

  static int _applyTimeOfDayHeuristic(int hour, String? tod) {
    if (hour > 12) return hour;
    switch (tod) {
      case 'subah':
      case 'morning':
        return hour == 12 ? 0 : hour;
      case 'dopahar':
      case 'dopehar':
      case 'afternoon':
        return hour < 12 ? hour + 12 : hour;
      case 'shaam':
      case 'sham':
      case 'evening':
        return hour < 12 ? hour + 12 : hour;
      case 'raat':
      case 'night':
      case 'tonight':
        if (hour >= 6 && hour < 12) return hour + 12;
        return hour == 12 ? 0 : hour;
      default:
        // Natural daytime assumption: 1–7 without qualifier means PM (e.g., "5 baje client call" -> 17:00).
        if (hour >= 1 && hour <= 7) return hour + 12;
        return hour;
    }
  }

  static int? _tokenToPaise(String raw) {
    var clean = raw.trim().toLowerCase().replaceAll(',', '').replaceAll(' ', '');
    double mult = 1;
    if (clean.endsWith('k')) {
      mult = 1000;
      clean = clean.substring(0, clean.length - 1);
    }
    final num = double.tryParse(clean);
    if (num == null || num <= 0) return null;
    return (num * mult * 100).round();
  }

  static bool _hasAnyKeyword(String text, List<String> keywords) {
    for (final k in keywords) {
      if (RegExp('\\b${RegExp.escape(k)}\\b', caseSensitive: false)
          .hasMatch(text)) {
        return true;
      }
    }
    return false;
  }

  static String? _matchExpenseCategory(String text) {
    for (final entry in _expenseCategoryRules.entries) {
      if (_hasAnyKeyword(text, entry.value)) return entry.key;
    }
    return null;
  }

  static String _capitalize(String value) {
    final t = value.trim();
    if (t.isEmpty) return t;
    return t[0].toUpperCase() + t.substring(1);
  }
}
