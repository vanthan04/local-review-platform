import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_review_map/app/app.dart';
import 'package:local_review_map/features/map/data/location_service.dart';
import 'package:local_review_map/features/map/domain/geo.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_map.dart';
import '../support/fakes.dart';

void main() {
  late FakeApi api;
  late FakeMap map;
  late FakeLocationService location;

  setUp(() {
    api = FakeApi();
    map = FakeMap();
    location = FakeLocationService();
    api.mapPlaces = [
      {'id': 'a', 'name': 'Quán A', 'latitude': 10.77, 'longitude': 106.7},
    ];
  });

  // Exploring needs no account, so no session is saved.
  Future<void> start(WidgetTester tester) async {
    final container = createContainer(
      api,
      FakeSecureStorage(),
      map: map,
      location: location,
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const LocalReviewApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  const GeoArea city = (north: 10.8, south: 10.7, east: 106.8, west: 106.6);
  GeoArea shifted(double by) =>
      (north: 10.8 + by, south: 10.7 + by, east: 106.8, west: 106.6);

  Future<void> show(WidgetTester tester, GeoArea area) async {
    map.config.onAreaChanged!(area);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
  }

  testWidgets('loads the visible area once the map stops moving', (
    tester,
  ) async {
    await start(tester);
    expect(api.mapQueries, isEmpty);
    for (var i = 0; i < 5; i++) {
      map.config.onAreaChanged!(shifted(i / 100));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await show(tester, city);
    expect(api.mapQueries, [
      {'north': '10.8', 'south': '10.7', 'east': '106.8', 'west': '106.6'},
    ]);
    expect(map.config.markers.single.id, 'a');
    expect(location.requests, 0);
    final button = tester.getCenter(find.byTooltip('Vị trí của tôi'));
    expect(button.dx, greaterThan(700), reason: 'at the right edge');
  });

  testWidgets('selecting a marker shows the place, closing clears it', (
    tester,
  ) async {
    await start(tester);
    await show(tester, city);
    map.config.onMarkerTap!('a');
    await tester.pumpAndSettle();
    expect(map.config.selected?.id, 'a');
    expect(find.text('Quán A'), findsOneWidget);
    expect(find.textContaining('★ 4,5 (12 đánh giá)'), findsOneWidget);

    await tester.tap(find.byTooltip('Đóng'));
    await tester.pumpAndSettle();
    expect(map.config.selected?.id, isNull);
    expect(find.text('Quán A'), findsNothing);

    map.config.onMarkerTap!('a');
    await tester.pumpAndSettle();
    map.config.onMapTap!();
    await tester.pumpAndSettle();
    expect(find.text('Quán A'), findsNothing);
  });

  testWidgets('keeps a selected place that is not among the markers', (
    tester,
  ) async {
    await start(tester);
    await show(tester, city);
    map.config.onMarkerTap!('a');
    api.mapPlaces = [];
    await show(tester, shifted(0.01));
    expect(map.config.markers, isEmpty);
    expect(map.config.shownMarkers.single.id, 'a');
  });

  testWidgets('keeps the position after leaving for the login screen', (
    tester,
  ) async {
    await start(tester);
    const hanoi = (center: (latitude: 21.03, longitude: 105.85), zoom: 14.0);
    map.camera = hanoi;
    await show(tester, (north: 21.1, south: 21, east: 105.9, west: 105.8));
    await tester.tap(find.widgetWithText(NavigationDestination, 'Đã lưu'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Đăng nhập'), findsOneWidget);

    // The back button of Android.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Đăng nhập'), findsNothing);
    expect(map.config.initialCamera, hanoi);
  });

  testWidgets('explains an empty, crowded or too large area', (tester) async {
    await start(tester);
    api.mapTruncated = true;
    await show(tester, city);
    expect(find.textContaining('nhiều địa điểm'), findsOneWidget);

    api
      ..mapTruncated = false
      ..mapPlaces = [];
    await show(tester, shifted(1));
    expect(find.textContaining('Chưa có địa điểm nào'), findsOneWidget);

    final requests = api.mapQueries.length;
    await show(tester, (north: 20, south: 8, east: 110, west: 100));
    expect(find.textContaining('Phóng to bản đồ'), findsOneWidget);
    expect(map.config.markers, isEmpty);
    expect(api.mapQueries, hasLength(requests));
  });

  testWidgets('keeps the markers when loading fails, and can retry', (
    tester,
  ) async {
    await start(tester);
    await show(tester, city);
    api.offline = true;
    await show(tester, shifted(0.01));
    expect(find.textContaining('Không kết nối được'), findsOneWidget);
    expect(map.config.markers, hasLength(1));
    api.offline = false;
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Không kết nối được'), findsNothing);
  });

  testWidgets('moves to the user only after they ask', (tester) async {
    await start(tester);
    location.result = (
      position: (latitude: 21, longitude: 105.8),
      problem: null,
    );
    await tester.tap(find.byTooltip('Vị trí của tôi'));
    await tester.pumpAndSettle();
    expect(map.moves.single.center, (latitude: 21.0, longitude: 105.8));
    expect(map.config.showMyLocation, isTrue);
  });

  testWidgets('a denied permission leaves the map usable', (tester) async {
    await start(tester);
    location.result = (position: null, problem: LocationProblem.deniedForever);
    await tester.tap(find.byTooltip('Vị trí của tôi'));
    await tester.pumpAndSettle();
    expect(map.moves, isEmpty);
    expect(map.config.showMyLocation, isFalse);
    await tester.tap(find.text('Mở cài đặt'));
    expect(location.opened, LocationProblem.deniedForever);
    await show(tester, city);
    expect(map.config.markers, hasLength(1));
  });

  testWidgets('the preview fits a small screen with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await start(tester);
    await show(tester, city);
    map.config.onMarkerTap!('a');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
