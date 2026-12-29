import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_review_map/app/app.dart';
import 'package:local_review_map/app/router.dart';
import 'package:local_review_map/features/map/domain/geo.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_map.dart';
import '../support/fakes.dart';

void main() {
  late FakeApi api;
  late FakeMap map;
  late ProviderContainer container;

  Map<String, dynamic> place(String id, {int distance = 350}) => {
    'id': id,
    'name': 'Quán ${id.toUpperCase()}',
    'address': '1 Đường Ví Dụ',
    'category': {'id': 'cafe', 'name': 'Quán cà phê'},
    'averageRating': 0,
    'reviewCount': 0,
    'distanceMeters': distance,
    'thumbnailUrl': null,
  };

  setUp(() {
    api = FakeApi()
      ..listPages = [
        [place('a'), place('b', distance: 1540)],
      ];
    map = FakeMap();
  });

  Future<void> start(WidgetTester tester) async {
    container = createContainer(api, FakeSecureStorage(), map: map);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const LocalReviewApp(),
      ),
    );
    await tester.pumpAndSettle();
    const GeoArea city = (north: 10.8, south: 10.6, east: 106.8, west: 106.6);
    map.config.onAreaChanged!(city);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> openList(WidgetTester tester) =>
      tap(tester, find.byTooltip('Xem danh sách'));

  Future<void> search(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
  }

  testWidgets('switches between map and list', (tester) async {
    await start(tester);
    expect(api.listQueries, isEmpty);
    await openList(tester);
    expect(find.text('Quán A'), findsOneWidget);
    expect(find.text('350 m · 1 Đường Ví Dụ'), findsOneWidget);
    expect(find.text('1,5 km · 1 Đường Ví Dụ'), findsOneWidget);
    final query = api.listQueries.single;
    expect(query['sort'], 'nearest');
    expect(double.parse(query['latitude']!), closeTo(10.7, 1e-9));
    expect(double.parse(query['longitude']!), closeTo(106.7, 1e-9));
    expect(query, hasLength(3));

    await tap(tester, find.byTooltip('Xem bản đồ'));
    expect(find.text('Quán A'), findsNothing);
  });

  testWidgets('typing opens the list and filters the map', (tester) async {
    await start(tester);
    await tester.enterText(find.byType(TextField), 'ph');
    await tester.pump(const Duration(milliseconds: 200));
    await search(tester, ' phở ');
    expect(find.text('Quán A'), findsOneWidget);
    expect(api.listQueries.map((q) => q['q']), ['phở']);
    expect(api.mapQueries.map((q) => q['q']), [null, 'phở']);

    await tap(tester, find.byTooltip('Xóa nội dung tìm'));
    expect(api.listQueries.last.containsKey('q'), isFalse);
    expect(find.byTooltip('Xem bản đồ'), findsOneWidget);
  });

  testWidgets('a category filters the map and the list', (tester) async {
    await start(tester);
    map.config.onMarkerTap!('a');
    await tester.pumpAndSettle();
    await tap(tester, find.widgetWithText(ChoiceChip, 'Quán cà phê'));
    expect(map.config.selected?.id, isNull);
    expect(api.mapQueries.last['categoryId'], 'cafe');
    expect(find.textContaining('Không có địa điểm phù hợp'), findsOneWidget);
    await openList(tester);
    expect(api.listQueries.last['categoryId'], 'cafe');
    await tap(tester, find.widgetWithText(ChoiceChip, 'Tất cả'));
    expect(api.listQueries.last.containsKey('categoryId'), isFalse);
  });

  testWidgets('applies sort, distance and rating, and clears them', (
    tester,
  ) async {
    await start(tester);
    await openList(tester);
    await tap(tester, find.byTooltip('Bộ lọc'));
    for (final label in ['Mới nhất', '5 km', 'Từ 4 ★']) {
      await tap(tester, find.widgetWithText(ChoiceChip, label));
    }
    expect(api.listQueries, hasLength(1), reason: 'not applied yet');
    await tap(tester, find.text('Áp dụng'));
    expect(
      api.listQueries.last,
      allOf(
        containsPair('sort', 'newest'),
        containsPair('radius', '5000'),
        containsPair('minRating', '4'),
      ),
    );
    expect(api.mapQueries.last['minRating'], '4');
    expect(api.mapQueries.last.containsKey('radius'), isFalse);

    await tap(tester, find.byTooltip('Bộ lọc, đang dùng 3'));
    await tap(tester, find.text('Xóa bộ lọc'));
    await tap(tester, find.text('Áp dụng'));
    expect(find.byTooltip('Bộ lọc'), findsOneWidget);
    expect(api.listQueries.last, hasLength(3));
  });

  testWidgets('loads more only near the end, and can retry', (tester) async {
    api.listPages = [
      [for (var i = 0; i < 20; i++) place('x$i')],
      [place('last')],
    ];
    await start(tester);
    await openList(tester);
    expect(api.listQueries, hasLength(1));
    api.offline = true;
    final list = find.byType(Scrollable).last;
    await tester.scrollUntilVisible(
      find.textContaining('Không kết nối được'),
      400,
      scrollable: list,
    );
    api.offline = false;
    await tap(tester, find.text('Thử lại'));
    await tester.scrollUntilVisible(
      find.text('Quán LAST'),
      200,
      scrollable: list,
    );
    expect(api.listQueries.last['cursor'], '1');
    expect(api.listQueries, hasLength(2));
  });

  testWidgets('explains an empty list and a failed one', (tester) async {
    api.listPages = [[]];
    await start(tester);
    await search(tester, 'không có');
    expect(find.textContaining('Không tìm thấy địa điểm nào'), findsOneWidget);
    expect(find.text('Thêm địa điểm'), findsOneWidget);

    api
      ..offline = true
      ..listPages = [
        [place('a')],
      ];
    await search(tester, 'quán');
    // The map behind the list shows its own message.
    expect(
      find.textContaining('Không kết nối được').hitTestable(),
      findsOneWidget,
    );
    api.offline = false;
    await tap(tester, find.widgetWithText(FilledButton, 'Thử lại'));
    expect(find.text('Quán A'), findsOneWidget);
  });

  testWidgets('opens a place and shows it on the map', (tester) async {
    await start(tester);
    await openList(tester);
    await tap(tester, find.text('Quán A'));
    expect(find.text('Chi tiết địa điểm'), findsOneWidget);
    expect(find.text('Yên tĩnh, có chỗ để xe.'), findsOneWidget);
    expect(find.textContaining('★ 4,5 (12 đánh giá)'), findsOneWidget);

    await tap(tester, find.byType(BackButton));
    expect(find.text('Quán B'), findsOneWidget, reason: 'back in the list');

    await tap(tester, find.text('Quán A'));
    await tap(tester, find.text('Xem trên bản đồ'));
    expect(map.moves.single.center, (latitude: 10.77, longitude: 106.7));
    expect(map.config.selected?.id, 'a');
    expect(map.config.markers, isEmpty);
    expect(map.config.shownMarkers.single.id, 'a');
    await tap(tester, find.text('Xem chi tiết'));
    expect(find.text('Chi tiết địa điểm'), findsOneWidget);
  });

  testWidgets('explains a place that is gone', (tester) async {
    await start(tester);
    container.read(routerProvider).go('/explore/place/gone');
    await tester.pumpAndSettle();
    expect(find.text('Nội dung này không còn nữa.'), findsOneWidget);
  });

  testWidgets('offers to load the categories again', (tester) async {
    api.categoriesFail = true;
    await start(tester);
    api.categoriesFail = false;
    await tap(tester, find.text('Danh mục: Thử lại'));
    expect(find.widgetWithText(ChoiceChip, 'Quán cà phê'), findsOneWidget);
  });

  testWidgets('fits a small screen with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await start(tester);
    await openList(tester);
    await tap(tester, find.byTooltip('Bộ lọc'));
    await tap(tester, find.text('Áp dụng'));
    await tap(tester, find.text('Quán A'));
    expect(tester.takeException(), isNull);
  });
}
