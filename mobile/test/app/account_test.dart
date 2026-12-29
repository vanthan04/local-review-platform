import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_review_map/app/app.dart';
import 'package:local_review_map/app/router.dart';
import 'package:local_review_map/features/telemetry/presentation/telemetry_controller.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';

void main() {
  late FakeApi api;
  late FakeSecureStorage storage;
  late ProviderContainer container;

  setUp(() {
    api = FakeApi();
    storage = FakeSecureStorage();
  });

  Future<void> start(
    WidgetTester tester,
    String location, {
    bool signedIn = true,
  }) async {
    if (signedIn) saveSession(api, storage);
    container = createContainer(api, storage);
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

  Finder title(String text) => find.widgetWithText(AppBar, text);

  testWidgets('deletes the account after a password and a confirmation', (
    tester,
  ) async {
    await start(tester, '/profile');
    await tester.scrollUntilVisible(
      find.text('Xóa tài khoản'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tap(tester, find.text('Xóa tài khoản'));
    expect(find.textContaining('Sẽ được giữ lại'), findsOneWidget);
    final submit = find.widgetWithText(FilledButton, 'Xóa tài khoản');
    final confirm = find.widgetWithText(TextButton, 'Xóa tài khoản');
    await tap(tester, submit);
    expect(find.text('Không được để trống'), findsOneWidget);

    // The progress indicator behind the dialog never settles.
    Future<void> openDialog() async {
      await tester.tap(submit);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    await tester.enterText(find.byType(TextFormField), 'wrong');
    await openDialog();
    await tester.tap(find.text('Giữ lại'));
    await tester.pumpAndSettle();
    expect(api.requests, isNot(contains('DELETE /api/v1/users/me')));
    await openDialog();
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(find.text('Mật khẩu không đúng.'), findsOneWidget);
    expect(api.accountDeleted, isFalse);

    await tester.enterText(find.byType(TextFormField), 'password-1');
    await openDialog();
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(api.accountDeleted, isTrue);
    expect(find.text('Đã xóa tài khoản.'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Tìm địa điểm'), findsOneWidget);
    expect(storage.values, isNot(contains('auth_tokens')));

    await tap(tester, find.widgetWithText(NavigationDestination, 'Cá nhân'));
    expect(title('Đăng nhập'), findsOneWidget);
  });

  testWidgets('shows contribution counts', (tester) async {
    await start(tester, '/profile');
    for (final text in ['7', '4', '2', '12', 'Địa điểm đã gửi', 'Đã đăng']) {
      expect(find.text(text), findsOneWidget);
    }
    expect(find.text('Kiểm duyệt'), findsNothing);
  });

  testWidgets('lists activity and opens the place', (tester) async {
    Map<String, dynamic> item(String type, {int? rating}) => {
      'id': type,
      'type': type,
      'createdAt': '2026-12-28T05:00:00.000Z',
      'placeId': 'a',
      'placeName': 'Quán A',
      'rating': rating,
    };
    api.activity = [
      item('PLACE_APPROVE'),
      item('REVIEW_RECEIVED', rating: 4),
      item('REPORT_DISMISSED'),
      item('SOMETHING_NEW'),
    ];
    await start(tester, '/profile');
    await tap(tester, find.text('Hoạt động'));
    expect(find.text('“Quán A” đã được duyệt.'), findsOneWidget);
    expect(find.text('“Quán A” có đánh giá mới: 4 sao.'), findsOneWidget);
    expect(find.textContaining('đã được xem xét'), findsOneWidget);
    expect(find.text('Quán A'), findsOneWidget);
    await tap(tester, find.text('“Quán A” đã được duyệt.'));
    expect(title('Chi tiết địa điểm'), findsOneWidget);
    await tap(tester, find.byType(BackButton));
    expect(title('Hoạt động'), findsOneWidget);
  });

  group('usage data', () {
    final question = find.textContaining('thống kê sử dụng và báo lỗi ẩn danh');

    setUp(() => storage.asksForTelemetry = true);

    testWidgets('is off until the user agrees', (tester) async {
      await start(tester, '/explore', signedIn: false);
      expect(question, findsOneWidget);
      await tap(tester, find.widgetWithText(TextButton, 'Không'));
      expect(question, findsNothing);
      await start(tester, '/explore', signedIn: false);
      expect(question, findsNothing);
      expect(api.sentEvents, isEmpty);
    });

    testWidgets('sends what the user does after agreeing', (tester) async {
      await start(tester, '/explore', signedIn: false);
      await tap(tester, find.widgetWithText(TextButton, 'Đồng ý'));
      expect(question, findsNothing);
      container.read(routerProvider).go('/explore/place/a');
      await tester.pumpAndSettle();
      // Reviews that load later rebuild the screen, but count no second view.
      unawaited(container.read(telemetryProvider.notifier).flush());
      await tester.pumpAndSettle();
      expect(
        [
          for (final event in api.sentEvents.single['events'] as List)
            (event as Map<String, dynamic>)['name'],
        ],
        ['app_opened', 'place_detail_viewed'],
      );
    });

    testWidgets('can be changed by a visitor', (tester) async {
      await start(tester, '/login', signedIn: false);
      await tap(tester, find.text('Quyền riêng tư'));
      expect(find.textContaining('mã ngẫu nhiên'), findsOneWidget);
      await tap(tester, find.byType(Switch));
      expect(storage.values['telemetry'], hasLength(36));
      await tap(tester, find.byType(Switch));
      expect(storage.values['telemetry'], 'off');
    });
  });

  group('moderation', () {
    setUp(() => api.user = {...api.user, 'role': 'MODERATOR'});

    Future<void> giveReason(WidgetTester tester, String action) async {
      await tap(tester, find.text(action));
      await tap(tester, find.widgetWithText(TextButton, 'Xác nhận'));
      expect(find.text('Hãy viết ít nhất 5 ký tự'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), ' Sai quy định ');
      await tap(tester, find.widgetWithText(TextButton, 'Xác nhận'));
    }

    testWidgets('approves and rejects places', (tester) async {
      api.queues['places'] = [
        FakeApi.moderatedPlace(
          'a',
          similar: [
            {
              'id': 'x',
              'name': 'Quán Giống',
              'address': '2 Đường Ví Dụ',
              'distanceMeters': 18,
              'status': 'PUBLISHED',
            },
          ],
        ),
        FakeApi.moderatedPlace('b'),
      ];
      await start(tester, '/profile');
      await tap(tester, find.text('Kiểm duyệt'));
      expect(find.textContaining('Quán Giống'), findsOneWidget);
      expect(find.textContaining('Khác tầng'), findsOneWidget);
      await tap(tester, find.text('Duyệt').first);
      expect(find.text('Đã xử lý.'), findsOneWidget);
      expect(find.text('Quán A'), findsNothing);
      await giveReason(tester, 'Từ chối');
      expect(api.decisions.map((d) => d.$1), [
        'places/a/status',
        'places/b/status',
      ]);
      expect(api.decisions.first.$2, {
        'status': 'PUBLISHED',
        'updatedAt': '2026-12-28T05:00:00.000Z',
      });
      expect(api.decisions.last.$2, {
        'status': 'REJECTED',
        'reason': 'Sai quy định',
        'updatedAt': '2026-12-28T05:00:00.000Z',
      });
      expect(find.text('Không còn mục nào đang chờ.'), findsOneWidget);
    });

    testWidgets('explains a refused decision and loads again', (tester) async {
      api.queues['places'] = [FakeApi.moderatedPlace('a')];
      api.refusal = 'PLACE_CHANGED';
      await start(tester, '/profile/moderation');
      await tap(tester, find.text('Duyệt'));
      expect(find.textContaining('đã thay đổi từ lúc bạn mở'), findsOneWidget);
      expect(find.text('Quán A'), findsOneWidget);
      expect(
        api.requests.where((r) => r == 'GET /api/v1/moderation/places'),
        hasLength(2),
      );
    });

    testWidgets('hides a reported review and closes the report', (
      tester,
    ) async {
      Map<String, dynamic> report(String id, {required bool deleted}) => {
        'id': id,
        'reason': 'SPAM',
        'description': null,
        'reporter': {'id': 'u', 'username': 'minh', 'displayName': 'Minh'},
        'place': null,
        'review': {
          ...FakeApi.review(id, data: {'rating': 1, 'content': 'Mua $id'}),
          'place': {'id': 'a', 'name': 'Quán A'},
          'isDeleted': deleted,
        },
      };
      api.queues['reports'] = [report('r1', deleted: false)];
      await start(tester, '/profile/moderation');
      await tap(tester, find.widgetWithText(Tab, 'Báo cáo'));
      expect(find.text('Quảng cáo, spam'), findsOneWidget);
      expect(find.text('Mua r1'), findsOneWidget);
      await giveReason(tester, 'Ẩn đánh giá');
      expect(api.decisions.map((d) => (d.$1, d.$2['status'])), [
        ('reviews/r1/status', 'HIDDEN'),
        ('reports/r1', 'RESOLVED'),
      ]);

      api.queues['reports'] = [report('r2', deleted: true)];
      await start(tester, '/profile/moderation');
      await tap(tester, find.widgetWithText(Tab, 'Báo cáo'));
      expect(find.text('Ẩn đánh giá'), findsNothing);
      expect(find.textContaining('không còn hiển thị'), findsOneWidget);
      await giveReason(tester, 'Bỏ qua');
      expect(api.decisions.last.$2['status'], 'DISMISSED');
    });

    testWidgets('closes the report also after leaving the screen', (
      tester,
    ) async {
      api.queues['reports'] = [
        {
          'id': 'r1',
          'reason': 'SPAM',
          'description': null,
          'reporter': {'id': 'u', 'username': 'minh', 'displayName': 'Minh'},
          'place': FakeApi.moderatedPlace('a', status: 'PUBLISHED'),
          'review': null,
        },
      ];
      await start(tester, '/profile/moderation');
      await tap(tester, find.widgetWithText(Tab, 'Báo cáo'));
      final answer = Completer<void>();
      api.decisionDelay = answer.future;
      await tap(tester, find.text('Ngừng hiển thị'));
      await tester.enterText(find.byType(TextFormField), 'Không còn ở đây');
      await tester.tap(find.widgetWithText(TextButton, 'Xác nhận'));
      await tester.pump(const Duration(seconds: 1));
      container.read(routerProvider).go('/profile');
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(title('Kiểm duyệt'), findsNothing);
      answer.complete();
      await tester.pumpAndSettle();
      expect(api.decisions.map((d) => (d.$1, d.$2['status'])), [
        ('places/a/status', 'ARCHIVED'),
        ('reports/r1', 'RESOLVED'),
      ]);
    });

    testWidgets('compares a suggestion before approving it', (tester) async {
      api.queues['edit-suggestions'] = [
        {
          'id': 's1',
          'changes': {'name': 'Quán Mới', 'latitude': 10.5},
          'previousValues': {'name': 'Quán A', 'latitude': 10.77},
          'note': 'Đổi bảng hiệu',
          'submittedBy': {'id': 'u', 'username': 'm', 'displayName': 'Minh'},
          'place': FakeApi.moderatedPlace('a', status: 'PUBLISHED'),
        },
      ];
      await start(tester, '/profile/moderation');
      await tap(tester, find.widgetWithText(Tab, 'Đề xuất'));
      expect(find.text('Quán Mới'), findsOneWidget);
      expect(find.text('10.77000, 106.70000'), findsOneWidget);
      expect(find.text('10.50000, 106.70000'), findsOneWidget);
      await tap(tester, find.text('Duyệt'));
      final (path, data) = api.decisions.single;
      expect(path, 'edit-suggestions/s1');
      expect(data, {'status': 'APPROVED'});
    });

    testWidgets('is closed to normal users', (tester) async {
      api.user = {...api.user, 'role': 'USER'};
      await start(tester, '/profile/moderation');
      expect(find.text('Bạn không có quyền làm việc này.'), findsOneWidget);
      expect(
        api.requests.where((route) => route.contains('moderation')),
        isEmpty,
      );
    });
  });

  testWidgets('fits a small screen with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    storage.asksForTelemetry = true;
    api
      ..user = {...api.user, 'role': 'MODERATOR'}
      ..queues['places'] = [FakeApi.moderatedPlace('a')];
    for (final location in [
      '/explore',
      '/profile',
      '/profile/delete',
      '/profile/activity',
      '/profile/moderation',
      '/privacy',
    ]) {
      await start(tester, location);
      expect(tester.takeException(), isNull, reason: location);
    }
  });
}
