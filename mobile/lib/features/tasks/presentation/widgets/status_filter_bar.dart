import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/task_entity.dart';
import '../../../../app.dart';
import '../../../../l10n/app_localizations.dart';

class StatusFilterBar extends ConsumerWidget {
  final TaskStatus? selected;
  final ValueChanged<TaskStatus?> onSelected;

  const StatusFilterBar({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final primaryColor = ref.watch(primaryColorProvider);
    final filters = [
      (null, l10n.filterAll, Icons.list_alt_outlined),
      (TaskStatus.todo, l10n.filterTodo, Icons.radio_button_unchecked),
      (TaskStatus.inProgress, l10n.filterInProgress, Icons.pending_outlined),
      (TaskStatus.done, l10n.filterDone, Icons.check_circle_outline),
      (TaskStatus.archived, l10n.filterArchived, Icons.archive_outlined),
    ];

    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: filters.map((filter) {
          final (status, label, icon) = filter;
          final isSelected = selected == status;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              selected: isSelected,
              label: Text(label),
              avatar: Icon(icon, size: 16),
              onSelected: (_) => onSelected(status),
              showCheckmark: false,
              selectedColor: primaryColor.withValues(alpha: 0.15),
            ),
          );
        }).toList(),
      ),
    );
  }
}
