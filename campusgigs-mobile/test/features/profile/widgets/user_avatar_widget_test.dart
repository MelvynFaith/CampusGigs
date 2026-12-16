import 'package:campusgigs_mobile/core/widgets/cg_avatar.dart';
import 'package:campusgigs_mobile/features/profile/presentation/widgets/user_avatar_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('UserAvatarWidget renders avatar, username, and score', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: UserAvatarWidget(
            imageUrl: null,
            username: 'alex',
            reputationScore: 4.6,
          ),
        ),
      ),
    );

    expect(find.byType(CgAvatar), findsOneWidget);
    expect(find.text('A'), findsOneWidget);
    expect(find.text('alex'), findsOneWidget);
    expect(find.text('4.6'), findsOneWidget);
  });
}
