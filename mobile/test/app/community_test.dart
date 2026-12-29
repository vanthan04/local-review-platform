import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_review_map/app/app.dart';
import 'package:local_review_map/app/router.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_map.dart';
import '../support/fakes.dart';

/// Whatever the type of its values, unlike [CommonFinders.byType].
final menu = find.byWidgetPredicate((widget) => widget is PopupMenuButton);

void main() {
  late FakeApi api;
  late FakeMap map;

  setUp(() {
    api = FakeApi();
    map = FakeMap();
  });

  Future<void> start(
    WidgetTester tester,
    String location, {
    bool signedIn = true,
  }) async {
    final storage = FakeSecureStorage();
    if (signedIn) saveSession(api, storage);
    final container = createContainer(api, storage, map: map);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const LocalReviewApp(),
      ),
    );
    container.read(routerProvider).go(location);
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, String action) async {
    await tap(tester, menu.hitTestable());
    await tap(tester, find.text(action));
  }

  Future<void> signIn(WidgetTester tester) async {
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      FakeApi.email,
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Mật khẩu'),
      'password-1',
    );
    await tap(tester, find.widgetWithText(FilledButton, 'Đăng nhập'));
  }

  Finder tab(String label) => find.widgetWithText(NavigationDestination, label);
  final save = find.byTooltip('Lưu địa điểm');
  final unsave = find.byTooltip('Bỏ lưu');

  group('saved places', () {
    testWidgets('saves a place, lists it and removes it', (tester) async {
      await start(tester, '/saved');
      expect(find.textContaining('sẽ xuất hiện ở đây'), findsOneWidget);
      await tap(tester, find.text('Tìm địa điểm để lưu'));
      expect(find.widgetWithText(TextField, 'Tìm địa điểm'), findsOneWidget);

      await start(tester, '/explore/place/a');
      await tap(tester, save);
      expect(api.saved, isTrue);
      await tap(tester, tab('Đã lưu'));
      await tap(tester, find.text('Quán A'));
      expect(find.text('Chi tiết địa điểm'), findsOneWidget);
      await tap(tester, unsave);
      expect(api.saved, isFalse);
      await tap(tester, find.byType(BackButton));
      expect(find.textContaining('sẽ xuất hiện ở đây'), findsOneWidget);
    });

    testWidgets('takes the change back when it fails', (tester) async {
      await start(tester, '/explore/place/a');
      api.offline = true;
      await tap(tester, save);
      expect(find.textContaining('Không kết nối được'), findsOneWidget);
      expect(save, findsOneWidget);
      expect(unsave, findsNothing);
    });

    testWidgets('a visitor signs in and returns to the place', (tester) async {
      await start(tester, '/explore/place/a', signedIn: false);
      expect(api.requests, isNot(contains('GET /api/v1/places/a/favorite')));
      await tap(tester, save);
      await signIn(tester);
      expect(find.text('Chi tiết địa điểm'), findsOneWidget);
      await tap(tester, save);
      expect(api.saved, isTrue);
    });
  });

  group('contributions', () {
    testWidgets('lists own places with their status', (tester) async {
      api.myPlacePages = [
        [
          FakeApi.placeCard('a', status: 'PENDING'),
          FakeApi.placeCard('b', status: 'PUBLISHED'),
        ],
        [
          FakeApi.placeCard('c', status: 'REJECTED'),
          FakeApi.placeCard('d', status: 'ARCHIVED'),
        ],
      ];
      api.placeStatus = 'PENDING';
      await start(tester, '/contribute');
      for (final status in [
        'Đang chờ duyệt',
        'Đã đăng',
        'Không được duyệt',
        'Đã ngừng hiển thị',
      ]) {
        expect(find.text(status), findsOneWidget);
      }
      await tap(tester, find.text('Quán A'));
      expect(find.textContaining('chỉ bạn nhìn thấy'), findsOneWidget);
      expect(save, findsNothing);
      expect(menu, findsNothing);
      expect(find.text('Đánh giá'), findsNothing);
      expect(api.requests, isNot(contains('GET /api/v1/places/a/reviews')));
    });

    testWidgets('lists own reviews and marks the hidden one', (tester) async {
      api.myReviews = [
        {
          ...FakeApi.review(
            'mine',
            author: api.user,
            data: {'rating': 2, 'content': 'Chờ lâu'},
            status: 'HIDDEN',
          ),
          'place': {'id': 'a', 'name': 'Quán A'},
        },
      ];
      await start(tester, '/contribute');
      expect(find.textContaining('Thêm địa điểm'), findsWidgets);
      await tap(tester, find.widgetWithText(Tab, 'Đánh giá'));
      expect(find.text('Chờ lâu'), findsOneWidget);
      expect(find.textContaining('không còn hiển thị'), findsOneWidget);
      await tap(tester, find.text('Quán A'));
      expect(find.text('Chi tiết địa điểm'), findsOneWidget);
    });

    testWidgets('pulling down loads the list again', (tester) async {
      api.myPlacePages = [
        [FakeApi.placeCard('a', status: 'PENDING')],
      ];
      await start(tester, '/contribute');
      api.myPlacePages = [
        [FakeApi.placeCard('a', status: 'PUBLISHED')],
      ];
      await tester.fling(find.text('Quán A'), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();
      expect(find.text('Đã đăng'), findsOneWidget);
      expect(find.text('Đang chờ duyệt'), findsNothing);
    });

    testWidgets('offers a retry when loading fails', (tester) async {
      await start(tester, '/explore');
      api.offline = true;
      await tap(tester, tab('Đóng góp'));
      expect(find.textContaining('Không kết nối được'), findsOneWidget);
      api.offline = false;
      api.myPlacePages = [
        [FakeApi.placeCard('a', status: 'PENDING')],
      ];
      await tap(tester, find.text('Thử lại'));
      expect(find.text('Quán A'), findsOneWidget);
    });
  });

  group('reports', () {
    final submit = find.widgetWithText(FilledButton, 'Gửi báo cáo');

    Future<void> chooseReason(WidgetTester tester, String reason) async {
      await tap(tester, find.text('Lý do'));
      await tap(tester, find.text(reason).last);
    }

    testWidgets('reports a place', (tester) async {
      await start(tester, '/explore/place/a');
      await choose(tester, 'Báo cáo địa điểm');
      await tap(tester, submit);
      expect(find.text('Không được để trống'), findsOneWidget);
      expect(api.sentReports, isEmpty);
      await chooseReason(tester, 'Đã đóng cửa hoặc không còn');
      await tap(tester, submit);
      final (path, data) = api.sentReports.single;
      expect(path, 'places/a/report');
      expect(data, {'reason': 'CLOSED_OR_REMOVED', 'description': null});
      expect(find.textContaining('Đã gửi báo cáo'), findsOneWidget);
      expect(find.text('Chi tiết địa điểm'), findsOneWidget);
    });

    testWidgets('another reason needs an explanation', (tester) async {
      api.reviewPages = [
        [FakeApi.review('1')],
      ];
      await start(tester, '/explore/place/a');
      await tap(tester, find.byTooltip('Báo cáo đánh giá'));
      await tap(tester, find.text('Lý do'));
      expect(find.text('Trùng địa điểm khác'), findsNothing);
      await tap(tester, find.text('Lý do khác').last);
      await tap(tester, submit);
      expect(find.text('Hãy viết ít nhất 5 ký tự'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), ' Lộ số điện thoại ');
      await tap(tester, submit);
      final (path, data) = api.sentReports.single;
      expect(path, 'reviews/1/report');
      expect(data, {'reason': 'OTHER', 'description': 'Lộ số điện thoại'});
    });

    testWidgets('says that an earlier report is waiting', (tester) async {
      api.refusal = 'REPORT_ALREADY_EXISTS';
      await start(tester, '/explore/place/a');
      await choose(tester, 'Báo cáo địa điểm');
      await chooseReason(tester, 'Quảng cáo, spam');
      await tap(tester, submit);
      expect(find.textContaining('đang chờ xem xét'), findsOneWidget);
      expect(submit, findsOneWidget);
    });
  });

  group('edit suggestions', () {
    final submit = find.widgetWithText(FilledButton, 'Gửi đề xuất');

    testWidgets('sends only what changed', (tester) async {
      await start(tester, '/explore/place/a');
      await choose(tester, 'Đề xuất sửa');
      expect(find.text('Hiện tại: Quán A'), findsOneWidget);
      await tap(tester, submit);
      expect(find.text('Bạn chưa thay đổi gì.'), findsOneWidget);
      expect(api.sentSuggestions, isEmpty);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Tên địa điểm'),
        ' Quán Mới ',
      );
      await tap(tester, submit);
      expect(api.sentSuggestions.single, {
        'changes': {'name': 'Quán Mới'},
        'note': null,
      });
      expect(find.textContaining('đang chờ duyệt'), findsOneWidget);
      await tap(tester, find.text('Xong'));
      expect(find.text('Chi tiết địa điểm'), findsOneWidget);
    });

    testWidgets('a visitor signs in and gets the form', (tester) async {
      await start(tester, '/explore/place/a', signedIn: false);
      await choose(tester, 'Đề xuất sửa');
      await signIn(tester);
      expect(submit, findsOneWidget);
    });

    testWidgets('keeps the form when an earlier one is waiting', (
      tester,
    ) async {
      api.refusal = 'EDIT_SUGGESTION_PENDING';
      await start(tester, '/explore/place/a/suggest');
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Địa chỉ'),
        '2 Đường Ví Dụ',
      );
      await tap(tester, submit);
      expect(find.textContaining('vẫn đang chờ duyệt'), findsOneWidget);
      expect(find.text('2 Đường Ví Dụ'), findsOneWidget);
    });
  });

  testWidgets('fits a small screen with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    api
      ..saved = true
      ..myPlacePages = [
        [FakeApi.placeCard('a', status: 'PENDING')],
      ];
    for (final location in [
      '/saved',
      '/contribute',
      '/explore/place/a/suggest',
      '/saved/place/a',
    ]) {
      await start(tester, location);
      expect(tester.takeException(), isNull, reason: location);
    }
    await choose(tester, 'Báo cáo địa điểm');
    await tap(tester, find.text('Lý do'));
    expect(tester.takeException(), isNull);
  });
}
