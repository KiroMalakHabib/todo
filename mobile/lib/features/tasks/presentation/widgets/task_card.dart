import 'package:flutter/material.dart';
import '../../domain/entities/task_entity.dart';
import '../../../../core/constants/app_colors.dart';

class TaskCard extends StatelessWidget {
  final TaskEntity task;
  final ValueChanged<TaskStatus> onStatusChanged;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const TaskCard({
    super.key,
    required this.task,
    required this.onStatusChanged,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Status indicator ───────────────────────────────────────
              _StatusDot(status: task.status),
              const SizedBox(width: 12),

              // ── Content ────────────────────────────────────────────────
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            task.title,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              decoration: task.status == TaskStatus.archived
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        _PriorityBadge(priority: task.priority),
                      ],
                    ),
                    if (task.description != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        task.description!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.outline,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 8),
                    _ActionRow(
                      task: task,
                      onStatusChanged: onStatusChanged,
                      onDelete: onDelete,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusDot extends StatelessWidget {
  final TaskStatus status;
  const _StatusDot({required this.status});

  Color get color => switch (status) {
        TaskStatus.todo => AppColors.todo,
        TaskStatus.inProgress => AppColors.inProgress,
        TaskStatus.done => AppColors.done,
        TaskStatus.archived => AppColors.archived,
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 12,
      height: 12,
      margin: const EdgeInsets.only(top: 4),
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _PriorityBadge extends StatelessWidget {
  final int priority;
  const _PriorityBadge({required this.priority});

  Color get color {
    if (priority <= 3) return AppColors.priorityLow;
    if (priority <= 6) return AppColors.priorityMedium;
    if (priority <= 8) return AppColors.priorityHigh;
    return AppColors.priorityCritical;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Text(
        'P$priority',
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  final TaskEntity task;
  final ValueChanged<TaskStatus> onStatusChanged;
  final VoidCallback onDelete;

  const _ActionRow({
    required this.task,
    required this.onStatusChanged,
    required this.onDelete,
  });

  List<TaskStatus> get _availableTransitions => switch (task.status) {
        TaskStatus.todo => [TaskStatus.inProgress],
        TaskStatus.inProgress => [TaskStatus.todo, TaskStatus.done],
        TaskStatus.done => [TaskStatus.inProgress],
        TaskStatus.archived => [],
      };

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ..._availableTransitions.map(
          (s) => Padding(
            padding: const EdgeInsets.only(right: 8),
            child: OutlinedButton(
              onPressed: () => onStatusChanged(s),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                textStyle: const TextStyle(fontSize: 12),
              ),
              child: Text(_label(s)),
            ),
          ),
        ),
        const Spacer(),
        if (task.status != TaskStatus.archived)
          IconButton(
            icon: const Icon(Icons.delete_outline, size: 18),
            onPressed: onDelete,
            color: AppColors.error,
            visualDensity: VisualDensity.compact,
          ),
      ],
    );
  }

  String _label(TaskStatus s) => switch (s) {
        TaskStatus.inProgress => 'Start',
        TaskStatus.done => 'Done',
        TaskStatus.todo => 'Reset',
        TaskStatus.archived => 'Archive',
      };
}
