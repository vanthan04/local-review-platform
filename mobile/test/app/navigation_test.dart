import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_review_map/app/app.dart';

import '../support/fakes.dart';

void main() {
  late FakeApi api;
  late FakeSecureStorage storage;

  setUp(() {
    api = FakeApi();
    storage = FakeSecureStorage();
    saveSession(api, storage);
  });

  Future<void> start(WidgetTester tester) async {
    final container = createContainer(api, storage);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const LocalReviewApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('starts on Explore and switches tabs', (tester) async {
    await start(tester);
    final search = find.widgetWithText(TextField, 'Tìm địa điểm');
    expect(search, findsOneWidget);

    for (final label in ['Đã lưu', 'Đóng góp', 'Cá nhân']) {
      await tester.tap(find.widgetWithText(NavigationDestination, label));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, label), findsOneWidget);
    }
    await tester.tap(find.widgetWithText(NavigationDestination, 'Khám phá'));
    await tester.pumpAndSettle();
    expect(search.hitTestable(), findsOneWidget);
  });

  testWidgets('fits a small screen with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    await start(tester);
    expect(tester.takeException(), isNull);

    storage.values.clear();
    await start(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Cá nhân'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
