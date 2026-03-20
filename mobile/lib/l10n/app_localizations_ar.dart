// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'مدير المهام الذكي';

  @override
  String get tasksTitleAll => 'مهامي';

  @override
  String get filterAll => 'الكل';

  @override
  String get filterTodo => 'قيد الانتظار';

  @override
  String get filterInProgress => 'جارٍ التنفيذ';

  @override
  String get filterDone => 'منجز';

  @override
  String get filterArchived => 'مؤرشف';

  @override
  String get newTask => 'مهمة جديدة';

  @override
  String get taskTitle => 'العنوان';

  @override
  String get taskDescription => 'الوصف';

  @override
  String get taskPriority => 'الأولوية';

  @override
  String get taskDueDate => 'تاريخ الاستحقاق';

  @override
  String get createTask => 'إنشاء مهمة';

  @override
  String get deleteTask => 'حذف المهمة';

  @override
  String get deleteConfirm => 'لا يمكن التراجع عن هذا الإجراء.';

  @override
  String get cancel => 'إلغاء';

  @override
  String get delete => 'حذف';

  @override
  String get save => 'حفظ';

  @override
  String get signInWithGoogle => 'المتابعة باستخدام Google';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get noTasksYet => 'لا توجد مهام بعد.\nاضغط + لإنشاء مهمة!';

  @override
  String get settingsTitle => 'الإعدادات';

  @override
  String get settingsSectionAppearance => 'المظهر';

  @override
  String get settingsTheme => 'السمة';

  @override
  String get settingsPrimaryColor => 'اللون الرئيسي';

  @override
  String get settingsLanguage => 'اللغة';

  @override
  String get settingsLanguageSystem => 'افتراضي النظام';

  @override
  String get settingsSectionAutomation => 'الأتمتة';

  @override
  String get settingsNotifications => 'الإشعارات';

  @override
  String get settingsNotificationsSubtitle => 'تلقي تنبيهات لتحديثات المهام';

  @override
  String get settingsPriorityEscalation => 'تصعيد الأولوية';

  @override
  String get settingsPriorityEscalationEnabled => 'تفعيل تصعيد الأولوية';

  @override
  String settingsPriorityEscalationSubtitle(int days) {
    return 'كل $days يوم بدون تقدم';
  }

  @override
  String get settingsPriorityEscalationDesc => 'زيادة الأولوية بعد كم يوم بدون تقدم؟';

  @override
  String get settingsAutoArchive => 'الأرشفة التلقائية';

  @override
  String get settingsAutoArchiveEnabled => 'تفعيل الأرشفة التلقائية';

  @override
  String settingsAutoArchiveSubtitle(int days) {
    return 'أرشفة المهام بعد $days يوم في حالة منجز';
  }

  @override
  String get settingsAutoArchiveDesc => 'أرشفة المهام المكتملة بعد كم يوم؟';

  @override
  String get settingsSectionData => 'البيانات';

  @override
  String get settingsClearAllTasks => 'مسح كل المهام';

  @override
  String get settingsClearAllTasksSubtitle => 'حذف جميع مهامك نهائياً';

  @override
  String get settingsClearAllTasksDialogTitle => 'مسح كل المهام؟';

  @override
  String get settingsClearAllTasksDialogBody => 'سيؤدي هذا إلى حذف جميع مهامك نهائياً. لا يمكن التراجع عن هذا الإجراء.';

  @override
  String get settingsClearAll => 'مسح الكل';

  @override
  String get settingsClearedSuccess => 'تم مسح جميع المهام';

  @override
  String settingsFailedToClear(String error) {
    return 'فشل مسح المهام: $error';
  }

  @override
  String get settingsSectionAccount => 'الحساب';

  @override
  String get signOut => 'تسجيل الخروج';

  @override
  String get settingsDeleteAccount => 'حذف الحساب';

  @override
  String get settingsDeleteAccountSubtitle => 'حذف حسابك وبياناتك نهائياً';

  @override
  String get settingsDeleteAccountDialogTitle => 'حذف الحساب؟';

  @override
  String get settingsDeleteAccountDialogBody => 'سيؤدي هذا إلى حذف حسابك وجميع البيانات المرتبطة به نهائياً. لا يمكن التراجع عن ذلك.';

  @override
  String settingsFailedToDeleteAccount(String error) {
    return 'فشل حذف الحساب: $error';
  }

  @override
  String settingsFailedToSave(String error) {
    return 'فشل الحفظ: $error';
  }

  @override
  String get settingsDays => 'يوم';
}
