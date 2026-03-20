// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Smart Task Manager';

  @override
  String get tasksTitleAll => 'My Tasks';

  @override
  String get filterAll => 'All';

  @override
  String get filterTodo => 'Todo';

  @override
  String get filterInProgress => 'In Progress';

  @override
  String get filterDone => 'Done';

  @override
  String get filterArchived => 'Archived';

  @override
  String get newTask => 'New Task';

  @override
  String get taskTitle => 'Title';

  @override
  String get taskDescription => 'Description';

  @override
  String get taskPriority => 'Priority';

  @override
  String get taskDueDate => 'Due Date';

  @override
  String get createTask => 'Create Task';

  @override
  String get deleteTask => 'Delete Task';

  @override
  String get deleteConfirm => 'This action cannot be undone.';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get save => 'Save';

  @override
  String get signInWithGoogle => 'Continue with Google';

  @override
  String get retry => 'Retry';

  @override
  String get noTasksYet => 'No tasks yet.\nTap + to create one!';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsSectionAppearance => 'Appearance';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get settingsPrimaryColor => 'Primary Color';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsLanguageSystem => 'System default';

  @override
  String get settingsSectionAutomation => 'Automation';

  @override
  String get settingsNotifications => 'Push Notifications';

  @override
  String get settingsNotificationsSubtitle => 'Receive alerts for task updates';

  @override
  String get settingsPriorityEscalation => 'Priority Escalation';

  @override
  String get settingsPriorityEscalationEnabled => 'Enable priority escalation';

  @override
  String settingsPriorityEscalationSubtitle(int days) {
    return 'Every $days day(s) without progress';
  }

  @override
  String get settingsPriorityEscalationDesc => 'Increase priority after how many days without progress?';

  @override
  String get settingsAutoArchive => 'Auto Archive';

  @override
  String get settingsAutoArchiveEnabled => 'Enable auto archiving';

  @override
  String settingsAutoArchiveSubtitle(int days) {
    return 'Archive tasks after $days day(s) in Done';
  }

  @override
  String get settingsAutoArchiveDesc => 'Archive completed tasks after how many days?';

  @override
  String get settingsSectionData => 'Data';

  @override
  String get settingsClearAllTasks => 'Clear All Tasks';

  @override
  String get settingsClearAllTasksSubtitle => 'Permanently delete all your tasks';

  @override
  String get settingsClearAllTasksDialogTitle => 'Clear All Tasks?';

  @override
  String get settingsClearAllTasksDialogBody => 'This will permanently delete all your tasks. This action cannot be undone.';

  @override
  String get settingsClearAll => 'Clear All';

  @override
  String get settingsClearedSuccess => 'All tasks cleared';

  @override
  String settingsFailedToClear(String error) {
    return 'Failed to clear tasks: $error';
  }

  @override
  String get settingsSectionAccount => 'Account';

  @override
  String get signOut => 'Sign Out';

  @override
  String get settingsDeleteAccount => 'Delete Account';

  @override
  String get settingsDeleteAccountSubtitle => 'Permanently delete your account and data';

  @override
  String get settingsDeleteAccountDialogTitle => 'Delete Account?';

  @override
  String get settingsDeleteAccountDialogBody => 'This will permanently delete your account and all associated data. This cannot be undone.';

  @override
  String settingsFailedToDeleteAccount(String error) {
    return 'Failed to delete account: $error';
  }

  @override
  String settingsFailedToSave(String error) {
    return 'Failed to save: $error';
  }

  @override
  String get settingsDays => 'day(s)';
}
