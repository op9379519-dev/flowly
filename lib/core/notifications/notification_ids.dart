class NotificationIds {
  NotificationIds._();

  static int reminder(int id) => 100000 + id;
  static int meeting(int id) => 200000 + id;
  static int subscription(int id, {int slot = 0}) => 300000 + id * 10 + slot;
  static int leadFollowUp(int id) => 400000 + id;
  static int taskDue(int id) => 500000 + id;
  static const int dailyHabitNudge = 900001;
  static const int budgetAlert = 900002;
}
