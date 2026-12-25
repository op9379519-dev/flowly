import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../database/app_database.dart';
import 'alarm_scheduler.dart';
import 'notification_ids.dart';

@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse response) {
  // Handled on next app foreground/launch via reconciliation; action IDs logged safely.
  debugPrint('Background notification action: ${response.actionId}');
}

class NotificationService {
  NotificationService(this._db);

  final AppDatabase _db;
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  String _iconName = 'ic_stat_flowly';

  static const _channelReminders = 'flowly_reminders';
  static const _channelMeetings = 'flowly_meetings';
  static const _channelAlerts = 'flowly_alerts';

  static const actionSnooze10 = 'snooze_10';
  static const actionMarkDone = 'mark_done';

  Future<void> init() async {
    if (_initialized || kIsWeb) return;
    try {
      tz_data.initializeTimeZones();
      try {
        final info = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(info.identifier));
      } catch (_) {
        tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));
      }

      try {
        const androidInit = AndroidInitializationSettings('ic_stat_flowly');
        const initSettings = InitializationSettings(android: androidInit);
        await _plugin.initialize(
          settings: initSettings,
          onDidReceiveNotificationResponse: _onResponse,
          onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
        );
        _iconName = 'ic_stat_flowly';
      } catch (e) {
        debugPrint('ic_stat_flowly init failed ($e), falling back to launcher icon');
        const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
        const initSettings = InitializationSettings(android: androidInit);
        await _plugin.initialize(
          settings: initSettings,
          onDidReceiveNotificationResponse: _onResponse,
          onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
        );
        _iconName = '@mipmap/ic_launcher';
      }
    } catch (e) {
      debugPrint('NotificationService init skipped: $e');
      return;
    }

    if (Platform.isAndroid) {
      final androidImpl = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidImpl?.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelReminders,
          'Reminders & Follow-ups',
          description: 'Scheduled task, reminder, and lead follow-up alerts.',
          importance: Importance.high,
        ),
      );
      await androidImpl?.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelMeetings,
          'Meetings',
          description: 'Early alerts before your scheduled meetings.',
          importance: Importance.high,
        ),
      );
      await androidImpl?.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelAlerts,
          'Budgets & Renewals',
          description: 'Monthly budget alerts and subscription renewals.',
          importance: Importance.defaultImportance,
        ),
      );
    }
    _initialized = true;
  }

  Future<void> requestPermissions() async {
    if (kIsWeb || !Platform.isAndroid) return;
    final androidImpl = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidImpl?.requestNotificationsPermission();
    await androidImpl?.requestExactAlarmsPermission();
  }

  Future<void> _onResponse(NotificationResponse response) async {
    final payload = response.payload ?? '';
    if (!payload.startsWith('reminder:')) return;
    final id = int.tryParse(payload.replaceFirst('reminder:', ''));
    if (id == null) return;

    final row = await (_db.select(
      _db.reminders,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null) return;

    if (response.actionId == actionSnooze10) {
      final snoozed = AlarmScheduler.snoozeTarget(
        delay: const Duration(minutes: 10),
        now: DateTime.now(),
      );
      await _db.updateReminderById(
        id,
        RemindersCompanion(snoozedUntil: Value(snoozed)),
      );
      final updated = await (_db.select(
        _db.reminders,
      )..where((t) => t.id.equals(id))).getSingle();
      await scheduleReminder(updated);
    } else if (response.actionId == actionMarkDone) {
      await completeOrAdvanceReminder(row);
    }
  }

  Future<void> completeOrAdvanceReminder(Reminder reminder) async {
    if (reminder.repeatRule == 'none') {
      await _db.updateReminderById(
        reminder.id,
        RemindersCompanion(
          isCompleted: const Value(true),
          snoozedUntil: const Value(null),
          lastTriggeredAt: Value(DateTime.now()),
        ),
      );
      await cancel(NotificationIds.reminder(reminder.id));
    } else {
      final next = AlarmScheduler.advanceByRule(
        base: reminder.remindAt,
        current: reminder.remindAt.isAfter(DateTime.now())
            ? reminder.remindAt
            : DateTime.now(),
        repeatRule: reminder.repeatRule,
        interval: reminder.repeatInterval,
      );
      await _db.updateReminderById(
        reminder.id,
        RemindersCompanion(
          remindAt: Value(next),
          snoozedUntil: const Value(null),
          lastTriggeredAt: Value(DateTime.now()),
        ),
      );
      final updated = await (_db.select(
        _db.reminders,
      )..where((t) => t.id.equals(reminder.id))).getSingle();
      await scheduleReminder(updated);
    }
  }

  Future<AndroidScheduleMode> _preferredScheduleMode() async {
    if (!kIsWeb && Platform.isAndroid) {
      try {
        final androidImpl = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        final canExact = await androidImpl?.canScheduleExactNotifications();
        if (canExact == true) return AndroidScheduleMode.exactAllowWhileIdle;
      } catch (_) {}
    }
    return AndroidScheduleMode.inexactAllowWhileIdle;
  }

  Future<void> _zonedScheduleSafe({
    required int id,
    required String title,
    required String body,
    required DateTime when,
    required String channelId,
    required String channelName,
    String? payload,
    List<AndroidNotificationAction>? actions,
  }) async {
    if (!_initialized || kIsWeb) return;
    if (!when.isAfter(DateTime.now())) {
      await cancel(id);
      return;
    }
    final mode = await _preferredScheduleMode();
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        importance: Importance.high,
        priority: Priority.high,
        icon: _iconName,
        actions: actions,
      ),
    );
    await _plugin.zonedSchedule(
      id: id,
      scheduledDate: tz.TZDateTime.from(when, tz.local),
      notificationDetails: details,
      androidScheduleMode: mode,
      title: title,
      body: body,
      payload: payload,
    );
  }

  Future<void> scheduleReminder(Reminder reminder) async {
    final nid = NotificationIds.reminder(reminder.id);
    if (!reminder.isEnabled || reminder.isCompleted) {
      await cancel(nid);
      return;
    }
    final next = AlarmScheduler.nextReminderOccurrence(
      base: reminder.remindAt,
      repeatRule: reminder.repeatRule,
      repeatInterval: reminder.repeatInterval,
      snoozedUntil: reminder.snoozedUntil,
      now: DateTime.now(),
    );
    if (next == null) {
      await cancel(nid);
      return;
    }
    await _zonedScheduleSafe(
      id: nid,
      title: reminder.title,
      body: reminder.notes.isNotEmpty ? reminder.notes : 'Flowly Reminder',
      when: next,
      channelId: _channelReminders,
      channelName: 'Reminders & Follow-ups',
      payload: 'reminder:${reminder.id}',
      actions: const [
        AndroidNotificationAction(
          actionSnooze10,
          'Snooze 10m',
          showsUserInterface: false,
        ),
        AndroidNotificationAction(
          actionMarkDone,
          'Done',
          showsUserInterface: false,
        ),
      ],
    );
  }

  Future<void> scheduleMeeting(Meeting meeting) async {
    final nid = NotificationIds.meeting(meeting.id);
    final alertTime = AlarmScheduler.meetingAlertTime(
      startsAt: meeting.startsAt,
      earlyAlertMinutes: meeting.earlyAlertMinutes,
      now: DateTime.now(),
    );
    if (alertTime == null) {
      await cancel(nid);
      return;
    }
    await _zonedScheduleSafe(
      id: nid,
      title: 'Meeting in ${meeting.earlyAlertMinutes}m: ${meeting.title}',
      body: meeting.meetingLink?.isNotEmpty == true
          ? 'Tap to open meeting details & link.'
          : 'Tap to review agenda and notes.',
      when: alertTime,
      channelId: _channelMeetings,
      channelName: 'Meetings',
      payload: 'meeting:${meeting.id}',
    );
  }

  Future<void> scheduleSubscription(Subscription sub) async {
    for (var slot = 0; slot < 3; slot++) {
      await cancel(NotificationIds.subscription(sub.id, slot: slot));
    }
    if (!sub.isActive) return;
    final slots = AlarmScheduler.subscriptionAlertTimes(
      renewalDate: sub.renewalDate,
      alertDaysBefore: sub.alertDaysBefore,
      now: DateTime.now(),
    );
    for (final (slot, scheduledAt) in slots) {
      final daysLeft = sub.renewalDate
          .difference(
            DateTime(scheduledAt.year, scheduledAt.month, scheduledAt.day),
          )
          .inDays;
      await _zonedScheduleSafe(
        id: NotificationIds.subscription(sub.id, slot: slot),
        title: 'Renewal soon: ${sub.name}',
        body: daysLeft <= 0
            ? 'Renews today (${sub.provider.isNotEmpty ? sub.provider : sub.category}).'
            : 'Renews in $daysLeft day${daysLeft == 1 ? '' : 's'}.',
        when: scheduledAt,
        channelId: _channelAlerts,
        channelName: 'Budgets & Renewals',
        payload: 'subscription:${sub.id}',
      );
    }
  }

  Future<void> scheduleLeadFollowUp(Lead lead) async {
    final nid = NotificationIds.leadFollowUp(lead.id);
    if (AppDatabase.leadStatusDisallowsFollowUp(lead.status) ||
        lead.followUpAt == null ||
        !lead.followUpAt!.isAfter(DateTime.now())) {
      await cancel(nid);
      return;
    }
    await _zonedScheduleSafe(
      id: nid,
      title: 'Follow up: ${lead.businessName}',
      body: lead.hasWebsite
          ? 'Scheduled lead follow-up.'
          : 'No website lead — send a quick WhatsApp message!',
      when: lead.followUpAt!,
      channelId: _channelReminders,
      channelName: 'Reminders & Follow-ups',
      payload: 'lead:${lead.id}',
    );
  }

  Future<void> scheduleTaskDue(Task task) async {
    final nid = NotificationIds.taskDue(task.id);
    if (task.status == 'done' || task.reminderAt == null) {
      await cancel(nid);
      return;
    }
    await _zonedScheduleSafe(
      id: nid,
      title: 'Task due: ${task.title}',
      body: task.description.isNotEmpty ? task.description : 'Tap to view task.',
      when: task.reminderAt!,
      channelId: _channelReminders,
      channelName: 'Reminders & Follow-ups',
      payload: 'task:${task.id}',
    );
  }

  Future<void> showBudgetAlert({
    required String title,
    required String body,
  }) async {
    if (!_initialized || kIsWeb) return;
    await _plugin.show(
      id: NotificationIds.budgetAlert,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channelAlerts,
          'Budgets & Renewals',
          importance: Importance.high,
          priority: Priority.high,
          icon: _iconName,
        ),
      ),
    );
  }

  Future<void> cancel(int id) async {
    if (!_initialized || kIsWeb) return;
    await _plugin.cancel(id: id);
  }

  Future<void> cancelAll() async {
    if (!_initialized || kIsWeb) return;
    await _plugin.cancelAll();
  }

  /// Reconciles all active DB reminders, meetings, subscriptions, leads & tasks.
  Future<void> reconcileAll() async {
    if (!_initialized || kIsWeb) return;
    await cancelAll();
    final activeReminders = await _db.getActiveReminders();
    for (final r in activeReminders) {
      await scheduleReminder(r);
    }
    final allMeetings = await _db.select(_db.meetings).get();
    for (final m in allMeetings) {
      await scheduleMeeting(m);
    }
    final allSubs = await _db.select(_db.subscriptions).get();
    for (final s in allSubs) {
      await scheduleSubscription(s);
    }
    final allLeads = await _db.select(_db.leads).get();
    for (final l in allLeads) {
      await scheduleLeadFollowUp(l);
    }
    final allTasks = await _db.select(_db.tasks).get();
    for (final t in allTasks) {
      if (t.reminderAt != null && t.status != 'done') {
        await scheduleTaskDue(t);
      }
    }
  }
}
