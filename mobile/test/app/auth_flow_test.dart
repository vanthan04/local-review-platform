import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_review_map/app/app.dart';
import 'package:local_review_map/features/auth/presentation/auth_controller.dart';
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

  Future<void> start(WidgetTester tester) async {
    container = createContainer(api, storage);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const LocalReviewApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openTab(WidgetTester tester, String label) async {
    await tester.tap(find.widgetWithText(NavigationDestination, label));
    await tester.pumpAndSettle();
  }

  Future<void> enter(WidgetTester tester, String label, String text) =>
      tester.enterText(find.widgetWithText(TextFormField, label), text);

  Future<void> submit(WidgetTester tester, String label) async {
    final button = find.widgetWithText(FilledButton, label);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  Finder title(String text) => find.widgetWithText(AppBar, text);

  testWidgets('exploring needs no account, other tabs ask to sign in', (
    tester,
  ) async {
    await start(tester);
    final search = find.widgetWithText(TextField, 'Tìm địa điểm');
    expect(search.hitTestable(), findsOneWidget);
    for (final tab in ['Đã lưu', 'Đóng góp', 'Cá nhân']) {
      await openTab(tester, tab);
      expect(title('Đăng nhập'), findsOneWidget);
      await tester.tap(find.byTooltip('Về trang khám phá'));
      await tester.pumpAndSettle();
      expect(search.hitTestable(), findsOneWidget);
    }
  });

  testWidgets('login returns to the requested tab, logout ends the session', (
    tester,
  ) async {
    await start(tester);
    await openTab(tester, 'Đã lưu');
    await submit(tester, 'Đăng nhập');
    expect(find.text('Email không hợp lệ'), findsOneWidget);
    expect(api.requests, isNot(contains('POST /api/v1/auth/login')));

    await enter(tester, 'Email', FakeApi.email);
    await enter(tester, 'Mật khẩu', 'wrong');
    await submit(tester, 'Đăng nhập');
    expect(find.text('Email hoặc mật khẩu không đúng.'), findsOneWidget);

    await enter(tester, 'Mật khẩu', 'password-1');
    await submit(tester, 'Đăng nhập');
    expect(title('Đã lưu'), findsOneWidget);

    await openTab(tester, 'Cá nhân');
    expect(find.text('@lan'), findsOneWidget);
    await tester.tap(find.text('Đăng xuất'));
    await tester.pumpAndSettle();
    expect(title('Đăng nhập'), findsOneWidget);
    expect(storage.values, isEmpty);
  });

  testWidgets('registration keeps the input when the email is taken', (
    tester,
  ) async {
    await start(tester);
    await openTab(tester, 'Cá nhân');
    await tester.tap(find.text('Tạo tài khoản'));
    await tester.pumpAndSettle();
    await enter(tester, 'Tên hiển thị', 'Minh');
    await enter(tester, 'Tên người dùng', 'Minh_01');
    await enter(tester, 'Email', FakeApi.email);
    await enter(tester, 'Mật khẩu', 'password-2');
    await submit(tester, 'Tạo tài khoản');
    expect(find.text('Email này đã có tài khoản.'), findsOneWidget);

    await enter(tester, 'Email', 'minh@example.com');
    await submit(tester, 'Tạo tài khoản');
    expect(title('Cá nhân'), findsOneWidget);
    expect(find.text('@minh_01'), findsOneWidget);
  });

  testWidgets('password reset with a code from the email', (tester) async {
    await start(tester);
    await openTab(tester, 'Cá nhân');
    await tester.tap(find.text('Quên mật khẩu?'));
    await tester.pumpAndSettle();
    await enter(tester, 'Email', FakeApi.email);
    await submit(tester, 'Gửi mã');
    await enter(tester, 'Mã đặt lại', 'wrong');
    await enter(tester, 'Mật khẩu mới', 'password-new');
    await submit(tester, 'Đổi mật khẩu');
    expect(find.text('Mã không đúng hoặc đã hết hạn.'), findsOneWidget);
    await enter(tester, 'Mã đặt lại', 'code-1');
    await submit(tester, 'Đổi mật khẩu');
    expect(title('Đăng nhập'), findsOneWidget);
    expect(api.password, 'password-new');
  });

  testWidgets('edits the profile', (tester) async {
    saveSession(api, storage);
    await start(tester);
    await openTab(tester, 'Cá nhân');
    await tester.tap(find.text('Sửa hồ sơ'));
    await tester.pumpAndSettle();
    await enter(tester, 'Tên hiển thị', 'Lan Anh');
    await enter(tester, 'Giới thiệu', 'Thích cà phê');
    await submit(tester, 'Lưu');
    expect(title('Cá nhân'), findsOneWidget);
    expect(find.text('Lan Anh'), findsOneWidget);
    expect(find.text('Thích cà phê'), findsOneWidget);
  });

  testWidgets('a late answer does not bring back a user who signed out', (
    tester,
  ) async {
    saveSession(api, storage);
    await start(tester);
    await openTab(tester, 'Cá nhân');
    await tester.tap(find.text('Sửa hồ sơ'));
    await tester.pumpAndSettle();
    final answer = Completer<void>();
    api.profileDelay = answer.future;
    await tester.tap(find.widgetWithText(FilledButton, 'Lưu'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(api.requests.last, 'PATCH /api/v1/users/me');
    unawaited(container.read(authControllerProvider.notifier).logout());
    await tester.pump();
    answer.complete();
    await tester.pumpAndSettle();
    expect(container.read(authControllerProvider).value, isNull);
    expect(title('Đăng nhập'), findsOneWidget);
  });

  testWidgets('pulling down loads the profile again', (tester) async {
    saveSession(api, storage);
    await start(tester);
    await openTab(tester, 'Cá nhân');
    api.user = {...api.user, 'displayName': 'Lan Mới'};
    await tester.fling(find.text('@lan'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Lan Mới'), findsOneWidget);

    api.offline = true;
    await tester.fling(find.text('@lan'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(find.textContaining('Không kết nối được'), findsOneWidget);
    expect(find.text('Lan Mới'), findsOneWidget);
  });

  testWidgets('offers a retry when a saved session cannot be checked', (
    tester,
  ) async {
    saveSession(api, storage);
    api.offline = true;
    await start(tester);
    await openTab(tester, 'Cá nhân');
    expect(find.textContaining('Không kết nối được máy chủ'), findsOneWidget);
    api.offline = false;
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.text('@lan'), findsOneWidget);
  });
}
