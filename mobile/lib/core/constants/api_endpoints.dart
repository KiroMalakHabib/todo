abstract class ApiEndpoints {
  static const _base = '/v1';

  // Auth
  static const register = '$_base/auth/register';
  static const me = '$_base/auth/me';
  static const deleteMe = '$_base/auth/me';
  static const fcmToken = '$_base/auth/fcm-token';
  static const settings = '$_base/auth/settings';

  // Tasks
  static const tasks = '$_base/tasks';
  static String task(String id) => '$_base/tasks/$id';
  static String taskStatus(String id) => '$_base/tasks/$id/status';

  // Attachments
  static String attachments(String taskId) => '$_base/tasks/$taskId/attachments';
  static String attachment(String taskId, String attachId) =>
      '$_base/tasks/$taskId/attachments/$attachId';
}
