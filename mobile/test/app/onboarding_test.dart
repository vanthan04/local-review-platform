import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_review_map/app/app.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_map.dart';
import '../support/fakes.dart';

void main() {
  late FakeSecureStorage storage;
  late FakeLocationService location;

  setUp(() {
    storage = FakeSecureStorage()..firstStart = true;
    location = FakeLocationService();
  });

  Future<void> start(WidgetTester tester) async {
    final container = createContainer(FakeApi(), storage, location: location);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        key: UniqueKey(),
        container: container,
        child: const LocalReviewApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  final explore = find.widgetWithText(NavigationDestination, 'Khám phá');

  testWidgets('introduces the app once', (tester) async {
    await start(tester);
    expect(find.text('Khám phá quanh bạn'), findsOneWidget);
    expect(explore, findsNothing);
    await tester.tap(find.text('Tiếp'));
    await tester.pumpAndSettle();
    expect(find.text('Đánh giá từ cộng đồng'), findsOneWidget);
    await tester.tap(find.text('Tiếp'));
    await tester.pumpAndSettle();
    expect(find.text('Thêm nơi còn thiếu'), findsOneWidget);
    await tester.tap(find.text('Bắt đầu'));
    await tester.pumpAndSettle();
    expect(explore, findsOneWidget);
    expect(location.requests, 0);

    await start(tester);
    expect(find.text('Bỏ qua'), findsNothing);
    expect(explore, findsOneWidget);
  });

  testWidgets('can be skipped', (tester) async {
    await start(tester);
    await tester.tap(find.text('Bỏ qua'));
    await tester.pumpAndSettle();
    expect(explore, findsOneWidget);
    expect(storage.values['onboarding'], isNotNull);
  });

  testWidgets('fits a small screen with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await start(tester);
    for (final button in ['Tiếp', 'Tiếp', 'Bắt đầu']) {
      await tester.tap(find.text(button));
      await tester.pumpAndSettle();
    }
    expect(explore, findsOneWidget);
  });
}
