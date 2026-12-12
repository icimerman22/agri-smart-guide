import 'package:agri_smart_guide/shared/widgets/app_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('duga poruka validacije prelama se umjesto da bude odrezana', (
    tester,
  ) async {
    const message =
        'Ime smije sadržavati samo slova, razmake, crticu i apostrof.';
    final formKey = GlobalKey<FormState>();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 400,
              child: Form(
                key: formKey,
                child: AppTextField(
                  labelText: 'Ime',
                  validator: (_) => message,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    formKey.currentState!.validate();
    await tester.pump();

    final error = find.text(message);
    expect(error, findsOneWidget);
    // Before the fix the message was limited to one line and cut off.
    final paragraph = tester.renderObject<RenderParagraph>(error);
    expect(paragraph.didExceedMaxLines, isFalse);
  });
}
