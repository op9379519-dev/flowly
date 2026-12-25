enum QuickAddType { task, expense, income, reminder, meeting, lead, note }

extension QuickAddTypeX on QuickAddType {
  String get label => switch (this) {
    QuickAddType.task => 'Task',
    QuickAddType.expense => 'Expense',
    QuickAddType.income => 'Income',
    QuickAddType.reminder => 'Reminder',
    QuickAddType.meeting => 'Meeting',
    QuickAddType.lead => 'Lead',
    QuickAddType.note => 'Note',
  };
}

class ParsedQuickAdd {
  const ParsedQuickAdd({
    required this.rawInput,
    required this.type,
    required this.title,
    this.amountPaise,
    this.paymentMode = 'upi',
    this.suggestedCategory,
    this.dateTime,
    this.hasExplicitTime = false,
    this.repeatRule = 'none',
    this.priority = 'medium',
    this.phone,
    this.hasWebsite,
    this.alternateType,
    this.tags = const [],
  });

  final String rawInput;
  final QuickAddType type;
  final String title;
  final int? amountPaise;
  final String paymentMode; // upi | cash | card | bank
  final String? suggestedCategory;
  final DateTime? dateTime;
  final bool hasExplicitTime;
  final String repeatRule; // none | daily | weekly | monthly | yearly
  final String priority; // low | medium | high | urgent
  final String? phone;
  final bool? hasWebsite;
  final QuickAddType? alternateType;
  final List<String> tags;

  ParsedQuickAdd copyWith({
    QuickAddType? type,
    String? title,
    int? amountPaise,
    bool clearAmount = false,
    String? paymentMode,
    String? suggestedCategory,
    DateTime? dateTime,
    bool clearDateTime = false,
    bool? hasExplicitTime,
    String? repeatRule,
    String? priority,
    String? phone,
    bool? hasWebsite,
  }) {
    return ParsedQuickAdd(
      rawInput: rawInput,
      type: type ?? this.type,
      title: title ?? this.title,
      amountPaise: clearAmount ? null : (amountPaise ?? this.amountPaise),
      paymentMode: paymentMode ?? this.paymentMode,
      suggestedCategory: suggestedCategory ?? this.suggestedCategory,
      dateTime: clearDateTime ? null : (dateTime ?? this.dateTime),
      hasExplicitTime: hasExplicitTime ?? this.hasExplicitTime,
      repeatRule: repeatRule ?? this.repeatRule,
      priority: priority ?? this.priority,
      phone: phone ?? this.phone,
      hasWebsite: hasWebsite ?? this.hasWebsite,
      alternateType: alternateType,
      tags: tags,
    );
  }
}
