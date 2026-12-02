import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:socialnetwork/core/constants/app_theme.dart';
import 'package:socialnetwork/core/utilities/app_dialog_action_row.dart';
import 'package:socialnetwork/modules/gamification/model/gamification_models.dart';
import 'package:socialnetwork/modules/gamification/utilities/gamification_dialogs.dart';

void main() {
  testWidgets('dialog action row fits two actions on a narrow screen',
      (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 260,
              child: AppDialogActionRow(
                cancelLabel: 'Hủy',
                actionLabel: 'Gửi dự đoán',
                onCancel: () {},
                onAction: () {},
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Hủy'), findsOneWidget);
    expect(find.text('Gửi dự đoán'), findsOneWidget);
  });

  testWidgets('game 1 dialog fits a long course name on a narrow screen',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: Game1Dialog(
            classes: <PredictionCourseClass>[
              PredictionCourseClass(
                id: 1,
                classCode: '171152',
                semester: '20261',
                subjectId: 1,
                subjectName:
                    'Phát triển ứng dụng đa nền tảng và dịch vụ trực tuyến',
                lecturerName: 'Giảng viên kiểm thử',
                alreadyPredicted: false,
              ),
            ],
          ),
        ),
      ),
    );

    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Đoán số người tham gia'), findsOneWidget);
    expect(find.text('Gửi dự đoán'), findsOneWidget);
  });
}
