import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_review/app/app.dart';
import 'package:local_review/app/router.dart';

import '../support/fakes.dart';

void main() {
  const email = 'support@example.com';
  final contact = find.text('Liên hệ hỗ trợ');
  late FakeApi api;
  late FakeExternalApps apps;

  setUp(() {
    api = FakeApi();
    apps = FakeExternalApps();
  });

  Future<void> start(
    WidgetTester tester,
    String location, {
    String supportEmail = email,
  }) async {
    final storage = FakeSecureStorage();
    saveSession(api, storage);
    final container = createContainer(
      api,
      storage,
      apps: apps,
      supportEmail: supportEmail,
    );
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

  testWidgets('asks about a review that was hidden', (tester) async {
    api.myReview = FakeApi.review('mine', author: api.user, status: 'HIDDEN');
    await start(tester, '/explore/place/a');
    await tester.ensureVisible(contact);
    await tester.tap(contact);
    await tester.pumpAndSettle();
    final uri = apps.opened.single;
    expect(uri.scheme, 'mailto');
    expect(uri.path, email);
    expect(uri.query, contains('%20'));
    expect(uri.queryParameters, {'subject': 'Local Review Map - mine'});
  });

  testWidgets('asks about a place that was rejected', (tester) async {
    api.placeStatus = 'REJECTED';
    await start(tester, '/contribute/place/a');
    await tester.tap(contact);
    await tester.pumpAndSettle();
    expect(apps.opened.single.queryParameters['subject'], endsWith('- a'));
  });

  testWidgets('is not shown for content that is visible', (tester) async {
    api.myReview = FakeApi.review('mine', author: api.user);
    await start(tester, '/explore/place/a');
    expect(contact, findsNothing);
  });

  testWidgets('shows the address when there is no mail app', (tester) async {
    apps.unsupported = {'mailto'};
    await start(tester, '/privacy');
    await tester.tap(contact);
    await tester.pumpAndSettle();
    expect(find.textContaining(email), findsOneWidget);
  });

  testWidgets('is left out of a build without an address', (tester) async {
    await start(tester, '/privacy', supportEmail: '');
    expect(contact, findsNothing);
  });
}
