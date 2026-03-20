import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../tasks/presentation/providers/tasks_provider.dart';
import '../../../../app.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../l10n/app_localizations.dart';

// ── Settings provider ──────────────────────────────────────────────────────────

final userSettingsProvider =
    FutureProvider<Map<String, dynamic>>((ref) async {
  final dio = ref.read(dioProvider);
  final res = await dio.get(ApiEndpoints.settings);
  return Map<String, dynamic>.from(res.data as Map);
});

// ── Screen ────────────────────────────────────────────────────────────────────

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final themeMode = ref.watch(themeModeProvider);
    final themeNotifier = ref.read(themeModeProvider.notifier);
    final settingsAsync = ref.watch(userSettingsProvider);
    final primaryColor = ref.watch(primaryColorProvider);
    final colorNotifier = ref.read(primaryColorProvider.notifier);
    final locale = ref.watch(localeProvider);
    final localeNotifier = ref.read(localeProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        title: Text(l10n.settingsTitle),
      ),
      body: ListView(
        children: [
          // ── Appearance ───────────────────────────────────────────────
          _SectionHeader(l10n.settingsSectionAppearance),
          ListTile(
            leading: const Icon(Icons.brightness_6_outlined),
            title: Text(l10n.settingsTheme),
            trailing: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(
                    value: ThemeMode.light,
                    icon: Icon(Icons.light_mode, size: 18)),
                ButtonSegment(
                    value: ThemeMode.system,
                    icon: Icon(Icons.phone_android, size: 18)),
                ButtonSegment(
                    value: ThemeMode.dark,
                    icon: Icon(Icons.dark_mode, size: 18)),
              ],
              selected: {themeMode},
              onSelectionChanged: (s) => themeNotifier.setMode(s.first),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.palette_outlined),
            title: Text(l10n.settingsPrimaryColor),
            trailing: CircleAvatar(
              radius: 12,
              backgroundColor: primaryColor,
            ),
            onTap: () => _showColorPicker(
              context: context,
              l10n: l10n,
              current: primaryColor,
              onPick: (c) => colorNotifier.setColor(c),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.language_outlined),
            title: Text(l10n.settingsLanguage),
            trailing: Text(
              locale == null
                  ? l10n.settingsLanguageSystem
                  : kSupportedLocales
                      .firstWhere((e) => e.locale == locale)
                      .nativeName,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            onTap: () => _showLanguagePicker(
              context: context,
              l10n: l10n,
              current: locale,
              onPick: (l) => localeNotifier.setLocale(l),
            ),
          ),

          const Divider(),

          // ── Automation ────────────────────────────────────────────────
          _SectionHeader(l10n.settingsSectionAutomation),
          settingsAsync.when(
            loading: () => const LinearProgressIndicator(),
            error: (_, __) => const SizedBox.shrink(),
            data: (settings) {
              final notificationsEnabled =
                  (settings['notificationsEnabled'] ?? true) as bool;
              final escalationEnabled =
                  (settings['priorityEscalationEnabled'] ?? true) as bool;
              final archiveEnabled =
                  (settings['autoArchiveEnabled'] ?? true) as bool;
              return Column(
                children: [
                  SwitchListTile(
                    secondary: const Icon(Icons.notifications_outlined),
                    title: Text(l10n.settingsNotifications),
                    subtitle: Text(l10n.settingsNotificationsSubtitle),
                    value: notificationsEnabled,
                    onChanged: (v) => _patchSetting(
                        context, ref, l10n, 'notificationsEnabled', v),
                  ),
                  const Divider(indent: 16, endIndent: 16),
                  SwitchListTile(
                    secondary: const Icon(Icons.trending_up),
                    title: Text(l10n.settingsPriorityEscalationEnabled),
                    value: escalationEnabled,
                    onChanged: (v) => _patchSetting(
                        context, ref, l10n, 'priorityEscalationEnabled', v),
                  ),
                  if (escalationEnabled)
                    ListTile(
                      leading: const SizedBox(width: 24),
                      title: Text(l10n.settingsPriorityEscalation),
                      subtitle: Text(l10n.settingsPriorityEscalationSubtitle(
                          (settings['priorityEscalationDays'] ?? 2) as int)),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _showNumberDialog(
                        context: context,
                        ref: ref,
                        l10n: l10n,
                        title: l10n.settingsPriorityEscalation,
                        description: l10n.settingsPriorityEscalationDesc,
                        icon: Icons.trending_up,
                        currentValue:
                            (settings['priorityEscalationDays'] ?? 2) as int,
                        min: 1,
                        max: 30,
                        settingKey: 'priorityEscalationDays',
                      ),
                    ),
                  SwitchListTile(
                    secondary: const Icon(Icons.archive_outlined),
                    title: Text(l10n.settingsAutoArchiveEnabled),
                    value: archiveEnabled,
                    onChanged: (v) => _patchSetting(
                        context, ref, l10n, 'autoArchiveEnabled', v),
                  ),
                  if (archiveEnabled)
                    ListTile(
                      leading: const SizedBox(width: 24),
                      title: Text(l10n.settingsAutoArchive),
                      subtitle: Text(l10n.settingsAutoArchiveSubtitle(
                          (settings['autoArchiveDays'] ?? 7) as int)),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _showNumberDialog(
                        context: context,
                        ref: ref,
                        l10n: l10n,
                        title: l10n.settingsAutoArchive,
                        description: l10n.settingsAutoArchiveDesc,
                        icon: Icons.archive_outlined,
                        currentValue:
                            (settings['autoArchiveDays'] ?? 7) as int,
                        min: 1,
                        max: 90,
                        settingKey: 'autoArchiveDays',
                      ),
                    ),
                ],
              );
            },
          ),

          const Divider(),

          // ── Data ──────────────────────────────────────────────────────
          _SectionHeader(l10n.settingsSectionData),
          ListTile(
            leading: const Icon(Icons.delete_sweep_outlined),
            title: Text(l10n.settingsClearAllTasks),
            subtitle: Text(l10n.settingsClearAllTasksSubtitle),
            onTap: () => _confirmClearAllTasks(context, ref, l10n),
          ),

          const Divider(),

          // ── Account ──────────────────────────────────────────────────
          _SectionHeader(l10n.settingsSectionAccount),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: Text(l10n.signOut,
                style: const TextStyle(color: Colors.red)),
            onTap: () => ref.read(authActionsProvider).signOut(),
          ),
          ListTile(
            leading: const Icon(Icons.person_remove_outlined,
                color: Colors.red),
            title: Text(l10n.settingsDeleteAccount,
                style: const TextStyle(color: Colors.red)),
            subtitle: Text(l10n.settingsDeleteAccountSubtitle),
            onTap: () => _confirmDeleteAccount(context, ref, l10n),
          ),
        ],
      ),
    );
  }

  void _showLanguagePicker({
    required BuildContext context,
    required AppLocalizations l10n,
    required Locale? current,
    required void Function(Locale?) onPick,
  }) {
    final options = <({Locale? locale, String label, String? subtitle})>[
      (locale: null, label: l10n.settingsLanguageSystem, subtitle: null),
      ...kSupportedLocales.map(
          (e) => (locale: e.locale, label: e.nativeName, subtitle: e.name)),
    ];

    showDialog<void>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(l10n.settingsLanguage),
        children: options
            .map((opt) => ListTile(
                  title: Text(opt.label),
                  subtitle: opt.subtitle != null ? Text(opt.subtitle!) : null,
                  trailing: opt.locale == current
                      ? Icon(Icons.check,
                          color: Theme.of(ctx).colorScheme.primary)
                      : null,
                  onTap: () {
                    onPick(opt.locale);
                    Navigator.pop(ctx);
                  },
                ))
            .toList(),
      ),
    );
  }

  void _showColorPicker({
    required BuildContext context,
    required AppLocalizations l10n,
    required Color current,
    required void Function(Color) onPick,
  }) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.palette_outlined),
        title: Text(l10n.settingsPrimaryColor),
        content: Wrap(
          spacing: 12,
          runSpacing: 12,
          children: kPrimaryColorOptions.map((option) {
            final selected = option.color == current;
            return GestureDetector(
              onTap: () {
                onPick(option.color);
                Navigator.pop(ctx);
              },
              child: Tooltip(
                message: option.name,
                child: CircleAvatar(
                  radius: 22,
                  backgroundColor: option.color,
                  child: selected
                      ? const Icon(Icons.check, color: Colors.white, size: 18)
                      : null,
                ),
              ),
            );
          }).toList(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.cancel),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmClearAllTasks(
      BuildContext context, WidgetRef ref, AppLocalizations l10n) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.delete_sweep_outlined, color: Colors.orange),
        title: Text(l10n.settingsClearAllTasksDialogTitle),
        content: Text(l10n.settingsClearAllTasksDialogBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.settingsClearAll),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    try {
      final dio = ref.read(dioProvider);
      await dio.delete('/v1/tasks');
      ref.read(tasksNotifierProvider.notifier).clearAll();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.settingsClearedSuccess)),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.settingsFailedToClear(e.toString()))),
        );
      }
    }
  }

  Future<void> _confirmDeleteAccount(
      BuildContext context, WidgetRef ref, AppLocalizations l10n) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.person_remove_outlined, color: Colors.red),
        title: Text(l10n.settingsDeleteAccountDialogTitle),
        content: Text(l10n.settingsDeleteAccountDialogBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: Text(l10n.settingsDeleteAccount),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    try {
      await ref.read(authActionsProvider).deleteAccount();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content:
                  Text(l10n.settingsFailedToDeleteAccount(e.toString()))),
        );
      }
    }
  }

  Future<void> _patchSetting(BuildContext context, WidgetRef ref,
      AppLocalizations l10n, String key, dynamic value) async {
    try {
      final dio = ref.read(dioProvider);
      await dio.patch(ApiEndpoints.settings, data: {key: value});
      ref.invalidate(userSettingsProvider);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.settingsFailedToSave(e.toString()))),
        );
      }
    }
  }

  Future<void> _showNumberDialog({
    required BuildContext context,
    required WidgetRef ref,
    required AppLocalizations l10n,
    required String title,
    required String description,
    required IconData icon,
    required int currentValue,
    required int min,
    required int max,
    required String settingKey,
  }) async {
    int value = currentValue;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          icon: Icon(icon),
          title: Text(title),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(description, style: Theme.of(ctx).textTheme.bodyMedium),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton.filledTonal(
                    icon: const Icon(Icons.remove),
                    onPressed:
                        value > min ? () => setState(() => value--) : null,
                  ),
                  const SizedBox(width: 16),
                  Text('$value',
                      style: Theme.of(ctx).textTheme.headlineMedium),
                  const SizedBox(width: 4),
                  Text(l10n.settingsDays,
                      style: Theme.of(ctx).textTheme.bodyMedium),
                  const SizedBox(width: 16),
                  IconButton.filledTonal(
                    icon: const Icon(Icons.add),
                    onPressed:
                        value < max ? () => setState(() => value++) : null,
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l10n.save),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !context.mounted) return;

    try {
      final dio = ref.read(dioProvider);
      await dio.patch(ApiEndpoints.settings, data: {settingKey: value});
      ref.invalidate(userSettingsProvider);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.settingsFailedToSave(e.toString()))),
        );
      }
    }
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        title.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Theme.of(context).colorScheme.outline,
              letterSpacing: 1,
            ),
      ),
    );
  }
}
