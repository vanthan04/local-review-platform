import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_review_map/app/app.dart';
import 'package:local_review_map/app/router.dart';
import 'package:local_review_map/features/places/domain/place.dart';
import 'package:local_review_map/features/places/domain/place_links.dart';

import '../support/fakes.dart';

void main() {
  late FakeApi api;
  late FakeExternalApps apps;

  setUp(() {
    api = FakeApi();
    apps = FakeExternalApps();
  });

  // Looking at a place needs no account.
  Future<void> start(WidgetTester tester) async {
    final container = createContainer(api, FakeSecureStorage(), apps: apps);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const LocalReviewApp(),
      ),
    );
    container.read(routerProvider).go('/explore/place/a');
    await tester.pumpAndSettle();
  }

  final openMap = find.text('Mở bằng ứng dụng bản đồ');
  const webMap =
      'https://www.google.com/maps/search/?api=1&query=10.77%2C106.7';

  testWidgets('shares the name, address and position', (tester) async {
    await start(tester);
    await tester.tap(find.byTooltip('Chia sẻ địa điểm'));
    await tester.pumpAndSettle();
    expect(apps.shared, ['Quán A\n1 Đường Ví Dụ\n$webMap']);
  });

  testWidgets('does not share a place that others cannot see', (tester) async {
    api.placeStatus = 'PENDING';
    await start(tester);
    expect(find.text('Quán A'), findsOneWidget);
    expect(find.byTooltip('Chia sẻ địa điểm'), findsNothing);
  });

  testWidgets('opens a map app, or else the browser', (tester) async {
    await start(tester);
    await tester.ensureVisible(openMap);
    await tester.tap(openMap);
    await tester.pumpAndSettle();
    expect(apps.opened.single.scheme, 'geo');

    apps
      ..opened.clear()
      ..unsupported = {'geo'};
    await tester.tap(openMap);
    await tester.pumpAndSettle();
    expect(apps.opened.last.toString(), webMap);

    apps.unsupported = {'geo', 'https'};
    await tester.tap(openMap);
    await tester.pumpAndSettle();
    expect(find.text('Không mở được ứng dụng bản đồ nào.'), findsOneWidget);
  });

  test('links keep special characters of the name', () {
    const place = Place(
      id: 'a',
      name: 'Phở & Bún #1',
      address: '1 Đường Ví Dụ',
      categoryName: 'Quán ăn',
      averageRating: 0,
      reviewCount: 0,
      imageUrls: [],
      position: (latitude: 10.77, longitude: 106.7),
      status: PlaceStatus.published,
    );
    final apple = mapAppLinks(place, TargetPlatform.iOS).first;
    expect(apple.host, 'maps.apple.com');
    expect(apple.queryParameters, {'ll': '10.77,106.7', 'q': 'Phở & Bún #1'});
    final android = mapAppLinks(place, TargetPlatform.android).first;
    expect(android.path, '10.77,106.7');
    expect(android.queryParameters, {'q': '10.77,106.7(Phở & Bún #1)'});
    expect(android.hasFragment, isFalse);
  });
}
