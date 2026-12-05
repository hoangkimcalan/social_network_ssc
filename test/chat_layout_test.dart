import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:socialnetwork/core/constants/app_theme.dart';
import 'package:socialnetwork/core/utilities/network_image_url.dart';
import 'package:socialnetwork/modules/chat/utilities/chat_avatar.dart';

void main() {
  test('network avatar accepts only absolute HTTP URLs', () {
    expect(
        isValidNetworkImageUrl('https://media.example.com/avatar.png'), isTrue);
    expect(isValidNetworkImageUrl('/assets/system-avatar.png'), isFalse);
    expect(isValidNetworkImageUrl('assets/system-avatar.png'), isFalse);
    expect(isValidNetworkImageUrl(null), isFalse);
  });

  testWidgets('chat avatar falls back safely for a server-relative image',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: ChatAvatar(imageUrl: '/assets/system-avatar.png'),
        ),
      ),
    );

    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.byIcon(Icons.person_rounded), findsOneWidget);
  });

  testWidgets('unread badge keeps a bounded trailing width', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: ListTile(
            title: Text('Giáº£ng viÃªn'),
            trailing: SizedBox(
              width: 32,
              height: 23,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                ),
                child: Center(child: Text('99+')),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('99+'), findsOneWidget);
  });
}
