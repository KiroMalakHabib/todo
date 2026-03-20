import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_task_manager/core/errors/failures.dart';
import 'package:smart_task_manager/core/theme/app_theme.dart';
import 'package:smart_task_manager/features/tasks/data/repositories/task_repository_impl.dart';
import 'package:smart_task_manager/features/tasks/domain/entities/task_entity.dart';
import 'package:smart_task_manager/features/tasks/domain/repositories/task_repository.dart';
import 'package:smart_task_manager/features/tasks/presentation/screens/task_list_screen.dart';
import 'package:smart_task_manager/l10n/app_localizations.dart';

// ── Mock ──────────────────────────────────────────────────────────────────────

class MockTaskRepository extends Mock implements TaskRepository {}

// ── Helpers ───────────────────────────────────────────────────────────────────

TaskEntity makeTask({
  String id = 'task-1',
  String title = 'Test Task',
  TaskStatus status = TaskStatus.todo,
  int priority = 3,
}) {
  final now = DateTime.now();
  return TaskEntity(
    id: id,
    title: title,
    status: status,
    priority: priority,
    createdAt: now,
    updatedAt: now,
  );
}

/// Wraps [child] in a minimal testable app with routing + theming.
/// No Firebase, no real auth — completely isolated.
Widget buildTestApp(Widget child, {List<Override> overrides = const []}) {
  final router = GoRouter(
    initialLocation: '/tasks',
    routes: [
      GoRoute(path: '/tasks', builder: (_, __) => child),
      GoRoute(
        path: '/tasks/new',
        builder: (_, __) => const Scaffold(body: Text('Create')),
      ),
      GoRoute(
        path: '/tasks/:id',
        builder: (_, s) =>
            Scaffold(body: Text('Detail ${s.pathParameters['id']}')),
      ),
      GoRoute(
        path: '/settings',
        builder: (_, __) => const Scaffold(body: Text('Settings')),
      ),
    ],
  );

  return ProviderScope(
    overrides: overrides,
    child: MaterialApp.router(
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      routerConfig: router,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en')],
    ),
  );
}

// ── Tests ─────────────────────────────────────────────────────────────────────

void main() {
  late MockTaskRepository mockRepo;

  setUp(() {
    mockRepo = MockTaskRepository();
    registerFallbackValue(TaskStatus.todo);
  });

  group('TaskListScreen', () {
    testWidgets('shows circular progress while loading', (tester) async {
      // Never-completing Completer keeps notifier in loading state with no pending timer
      when(() => mockRepo.getTasks(status: any(named: 'status')))
          .thenAnswer((_) => Completer<Either<Failure, List<TaskEntity>>>().future);

      await tester.pumpWidget(buildTestApp(
        const TaskListScreen(),
        overrides: [taskRepositoryProvider.overrideWithValue(mockRepo)],
      ));

      await tester.pump(); // first frame — notifier is loading
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('shows empty view when no tasks', (tester) async {
      when(() => mockRepo.getTasks(status: any(named: 'status')))
          .thenAnswer((_) async => Right(<TaskEntity>[]));

      await tester.pumpWidget(buildTestApp(
        const TaskListScreen(),
        overrides: [taskRepositoryProvider.overrideWithValue(mockRepo)],
      ));
      await tester.pumpAndSettle();

      expect(find.text('No tasks yet.\nTap + to create one!'), findsOneWidget);
    });

    testWidgets('renders task card titles', (tester) async {
      final tasks = [
        makeTask(title: 'Alpha Task'),
        makeTask(id: 'task-2', title: 'Beta Task', status: TaskStatus.inProgress),
      ];
      when(() => mockRepo.getTasks(status: any(named: 'status')))
          .thenAnswer((_) async => Right(tasks));

      await tester.pumpWidget(buildTestApp(
        const TaskListScreen(),
        overrides: [taskRepositoryProvider.overrideWithValue(mockRepo)],
      ));
      await tester.pumpAndSettle();

      expect(find.text('Alpha Task'), findsOneWidget);
      expect(find.text('Beta Task'), findsOneWidget);
    });

    testWidgets('shows error view with retry button on failure', (tester) async {
      when(() => mockRepo.getTasks(status: any(named: 'status')))
          .thenAnswer(
              (_) async => Left(const NetworkFailure('Connection refused')));

      await tester.pumpWidget(buildTestApp(
        const TaskListScreen(),
        overrides: [taskRepositoryProvider.overrideWithValue(mockRepo)],
      ));
      await tester.pumpAndSettle();

      expect(find.text('Retry'), findsOneWidget);
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
    });

    testWidgets('FAB navigates to create task screen', (tester) async {
      when(() => mockRepo.getTasks(status: any(named: 'status')))
          .thenAnswer((_) async => Right(<TaskEntity>[]));

      await tester.pumpWidget(buildTestApp(
        const TaskListScreen(),
        overrides: [taskRepositoryProvider.overrideWithValue(mockRepo)],
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      expect(find.text('Create'), findsOneWidget);
    });

    testWidgets('status filter chips are all rendered', (tester) async {
      when(() => mockRepo.getTasks(status: any(named: 'status')))
          .thenAnswer((_) async => Right(<TaskEntity>[]));

      await tester.pumpWidget(buildTestApp(
        const TaskListScreen(),
        overrides: [taskRepositoryProvider.overrideWithValue(mockRepo)],
      ));
      await tester.pumpAndSettle();

      expect(find.text('All'), findsOneWidget);
      expect(find.text('Todo'), findsOneWidget);
      expect(find.text('In Progress'), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);
    });
  });
}
