import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:local_review_map/app/app.dart';
import 'package:local_review_map/app/router.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_map.dart';
import '../support/fakes.dart';

void main() {
  late FakeApi api;
  late FakeMap map;
  late FakePhotoPicker picker;
  late GoRouter router;

  setUp(() {
    api = FakeApi();
    map = FakeMap();
    picker = FakePhotoPicker();
  });

  /// Opens the details of place `a`.
  Future<void> start(WidgetTester tester, {bool signedIn = true}) async {
    final storage = FakeSecureStorage();
    if (signedIn) saveSession(api, storage);
    final container = createContainer(
      api,
      storage,
      map: map,
      photoPicker: picker,
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const LocalReviewApp(),
      ),
    );
    router = container.read(routerProvider)..go('/explore/place/a');
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  final write = find.widgetWithText(FilledButton, 'Viết đánh giá');
  final submit = find.widgetWithText(FilledButton, 'Gửi đánh giá');

  testWidgets('writes a review with a photo', (tester) async {
    picker.photos = [pngBytes];
    await start(tester);
    expect(find.text('Chưa có đánh giá nào.'), findsOneWidget);
    await tap(tester, write);
    await tap(tester, submit);
    expect(find.text('Hãy chọn số sao'), findsOneWidget);
    expect(api.sentReviews, isEmpty);

    await tap(tester, find.byTooltip('5 sao'));
    await tester.enterText(find.byType(TextFormField), '  Rất ngon ');
    await tap(tester, find.text('Thêm ảnh'));
    await tap(tester, submit);
    final (method, data) = api.sentReviews.single;
    expect(method, 'POST');
    expect(data, {
      'rating': 5,
      'content': 'Rất ngon',
      'mediaIds': ['media-1'],
    });

    expect(find.text('Chi tiết địa điểm'), findsOneWidget);
    expect(find.textContaining('★ 4,6 (13 đánh giá)'), findsOneWidget);
    await tester.ensureVisible(find.text('Đánh giá của bạn'));
    expect(find.text('Rất ngon'), findsOneWidget, reason: 'shown only once');
    expect(find.text('28/12/2026'), findsOneWidget);
    expect(write, findsNothing);
  });

  testWidgets('the list behind shows the new rating', (tester) async {
    api.listPages = [
      [
        {
          'id': 'a',
          'name': 'Quán A',
          'address': '1 Đường Ví Dụ',
          'category': {'id': 'cafe', 'name': 'Quán cà phê'},
          'averageRating': 0,
          'reviewCount': 0,
          'distanceMeters': 350,
          'thumbnailUrl': null,
        },
      ],
    ];
    await start(tester);
    await tap(tester, find.byType(BackButton));
    await tap(tester, find.byTooltip('Xem danh sách'));
    expect(find.textContaining('Chưa có đánh giá'), findsOneWidget);
    await tap(tester, find.text('Quán A'));
    await tap(tester, write);
    await tap(tester, find.byTooltip('5 sao'));
    await tap(tester, submit);
    await tap(tester, find.byType(BackButton));
    expect(find.textContaining('★ 4,6 (13 đánh giá)'), findsOneWidget);
    expect(api.listQueries, hasLength(1));
  });

  testWidgets('asks to sign in, then returns to the review', (tester) async {
    await start(tester, signedIn: false);
    expect(api.requests, isNot(contains('GET /api/v1/places/a/reviews/mine')));
    await tap(tester, write);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      FakeApi.email,
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Mật khẩu'),
      'password-1',
    );
    await tap(tester, find.widgetWithText(FilledButton, 'Đăng nhập'));
    await tap(tester, find.byTooltip('3 sao'));
    await tap(tester, submit);
    expect(api.sentReviews.single.$2['rating'], 3);
    expect(find.text('Chi tiết địa điểm'), findsOneWidget);

    await tap(tester, find.text('Xem trên bản đồ'));
    expect(map.moves.single.center, (latitude: 10.77, longitude: 106.7));
    expect(map.config.selected?.id, 'a');
  });

  testWidgets('asks to sign in when the session ends on the form', (
    tester,
  ) async {
    await start(tester);
    // Opened from the map, as users do.
    router.go('/explore');
    await tester.pumpAndSettle();
    unawaited(router.push('/explore/place/a'));
    await tester.pumpAndSettle();
    await tap(tester, write);
    await tap(tester, find.byTooltip('5 sao'));
    api.endSession();
    await tap(tester, submit);
    expect(find.widgetWithText(AppBar, 'Đăng nhập'), findsOneWidget);
    expect(router.state.uri.queryParameters, {
      'from': '/explore/place/a/review',
    });
  });

  testWidgets('recovers after a start without a connection', (tester) async {
    api.offline = true;
    await start(tester);
    api.offline = false;
    await tap(tester, find.text('Thử lại'));
    expect(find.text('Quán A'), findsOneWidget);
    expect(write, findsNothing);

    // Not the login screen: the session is still valid.
    await tap(
      tester,
      find.byWidgetPredicate((widget) => widget is PopupMenuButton),
    );
    await tap(tester, find.text('Báo cáo địa điểm'));
    expect(find.widgetWithText(AppBar, 'Đăng nhập'), findsNothing);
    await tap(tester, find.byType(BackButton));
    await tap(tester, write);
    expect(submit, findsOneWidget);
  });

  testWidgets('sending again after a lost answer changes the same review', (
    tester,
  ) async {
    api.loseReviewAnswer = true;
    await start(tester);
    await tap(tester, write);
    await tap(tester, find.byTooltip('5 sao'));
    await tester.enterText(find.byType(TextFormField), 'Ngon');
    await tap(tester, submit);
    expect(find.textContaining('Không kết nối được'), findsOneWidget);
    await tap(tester, submit);
    expect(find.textContaining('đã đánh giá địa điểm này'), findsOneWidget);
    expect(find.text('Ngon'), findsOneWidget);
    await tap(tester, find.widgetWithText(FilledButton, 'Lưu'));
    expect(api.sentReviews.map((r) => r.$1), ['POST', 'PATCH']);
    expect(find.text('Chi tiết địa điểm'), findsOneWidget);
  });

  testWidgets('edits a review and keeps the photos that stay', (tester) async {
    api.myReview = FakeApi.review(
      'mine',
      author: api.user,
      data: {
        'rating': 2,
        'content': 'Cũ',
        'mediaIds': ['old-1', 'old-2'],
      },
    );
    picker.photos = [pngBytes];
    await start(tester);
    await tap(tester, find.text('Sửa đánh giá'));
    await tap(tester, find.byTooltip('4 sao'));
    await tester.enterText(find.byType(TextFormField), '');
    await tap(tester, find.byTooltip('Bỏ ảnh').first);
    await tap(tester, find.text('Thêm ảnh'));
    await tap(tester, find.widgetWithText(FilledButton, 'Lưu'));
    final (method, data) = api.sentReviews.single;
    expect(method, 'PATCH');
    expect(data, {
      'rating': 4,
      'content': null,
      'mediaIds': ['old-2', 'media-1'],
    });
    expect(find.text('Đã lưu đánh giá.'), findsOneWidget);
  });

  testWidgets('deletes a review only after confirming', (tester) async {
    api.myReview = FakeApi.review('mine', author: api.user);
    await start(tester);
    final delete = find.widgetWithText(TextButton, 'Xóa đánh giá');
    await tap(tester, delete);
    await tap(tester, find.text('Giữ lại'));
    expect(api.myReview, isNotNull);

    await tap(tester, delete);
    api.offline = true;
    await tap(tester, delete.last);
    expect(find.textContaining('Không kết nối được'), findsOneWidget);
    api.offline = false;
    expect(find.text('Đánh giá của bạn'), findsOneWidget);

    await tap(tester, delete);
    await tap(tester, delete.last);
    expect(api.myReview, isNull);
    expect(write, findsOneWidget);
  });

  testWidgets('a hidden review can be deleted but not edited', (tester) async {
    api.myReview = FakeApi.review('mine', author: api.user, status: 'HIDDEN');
    await start(tester);
    expect(find.textContaining('không còn hiển thị'), findsOneWidget);
    expect(find.text('Sửa đánh giá'), findsNothing);
    expect(find.text('Xóa đánh giá'), findsOneWidget);
  });

  for (final (code, message) in [
    ('SELF_REVIEW_NOT_ALLOWED', 'do mình thêm'),
    ('REVIEW_ALREADY_EXISTS', 'không thể viết đánh giá mới'),
  ]) {
    testWidgets('explains why writing is not possible: $code', (tester) async {
      api.reviewBlockedBy = code;
      await start(tester);
      expect(find.textContaining(message), findsOneWidget);
      expect(write, findsNothing);
    });
  }

  testWidgets('sorts and loads more reviews', (tester) async {
    api.reviewPages = [
      [for (var i = 0; i < 20; i++) FakeApi.review('$i')],
      [FakeApi.review('last')],
    ];
    await start(tester);
    expect(api.reviewQueries, [
      {'sort': 'newest'},
    ]);
    await tap(tester, find.widgetWithText(ChoiceChip, 'Điểm thấp'));
    expect(api.reviewQueries.last, {'sort': 'lowest'});
    await tester.scrollUntilVisible(
      find.text('Khách last'),
      400,
      scrollable: find.byType(Scrollable).last,
    );
    expect(api.reviewQueries.last, {'sort': 'lowest', 'cursor': '1'});
  });

  testWidgets('fits a small screen with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    api
      ..myReview = FakeApi.review('mine', author: api.user)
      ..reviewPages = [
        [FakeApi.review('1')],
      ];
    await start(tester);
    await tester.scrollUntilVisible(
      find.text('Khách 1'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.scrollUntilVisible(
      find.text('Sửa đánh giá'),
      -200,
      scrollable: find.byType(Scrollable).last,
    );
    await tap(tester, find.text('Sửa đánh giá'));
    await tap(tester, find.byTooltip('5 sao'));
    expect(tester.takeException(), isNull);
  });
}
