import 'package:agri_smart_guide/features/auth/presentation/auth_keys.dart';
import 'package:agri_smart_guide/app/app.dart';
import 'package:agri_smart_guide/features/notes/domain/note_repository.dart';
import 'package:agri_smart_guide/features/tasks/domain/task_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_test_dependencies.dart';
import 'fake_auth_service.dart';

Future<void> pumpAuthApp(
  WidgetTester tester,
  FakeAuthService auth,
  String initialRoute, {
  TaskRepository? taskRepository,
  NoteRepository? noteRepository,
}) async {
  await tester.pumpWidget(
    AgriSmartGuideApp(
      initialRoute: initialRoute,
      dependencies: testAppDependencies(
        authService: auth,
        taskRepository: taskRepository,
        noteRepository: noteRepository,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> enterAuthText(WidgetTester tester, Key key, String text) async {
  await tester.ensureVisible(find.byKey(key));
  await tester.enterText(find.byKey(key), text);
  await tester.pump();
}

Future<void> tapAuthButton(WidgetTester tester, Key key) async {
  if (key == AuthKeys.logout && find.byKey(key).evaluate().isEmpty) {
    await tester.tap(find.text('Više'));
    await tester.pumpAndSettle();
  }
  await tester.ensureVisible(find.byKey(key));
  await tester.pump();
  await tester.tap(find.byKey(key));
  await tester.pump();
}
