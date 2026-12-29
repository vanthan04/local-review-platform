import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_review_map/app/app.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_map.dart';
import '../support/fakes.dart';

void main() {
  late FakeApi api;
  late FakeSecureStorage storage;
  late FakePhotoPicker picker;
  late FakeMap map;

  setUp(() {
    api = FakeApi();
    storage = FakeSecureStorage();
    picker = FakePhotoPicker();
    map = FakeMap();
    saveSession(api, storage);
  });

  Future<void> start(WidgetTester tester, String tab) async {
    final container = createContainer(
      api,
      storage,
      photoPicker: picker,
      map: map,
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const LocalReviewApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(NavigationDestination, tab));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> openForm(WidgetTester tester) async {
    await start(tester, 'Đóng góp');
    await tap(tester, find.text('Thêm địa điểm'));
  }

  Future<void> enter(WidgetTester tester, String label, String text) =>
      tester.enterText(find.widgetWithText(TextFormField, label), text);

  Future<void> fill(WidgetTester tester) async {
    await enter(tester, 'Tên địa điểm', ' Cà Phê Đen ');
    await tap(tester, find.byType(DropdownButtonFormField<String>));
    await tester.tap(find.text('Quán cà phê').last);
    await tester.pumpAndSettle();
    await enter(tester, 'Địa chỉ', '1 Đường Ví Dụ');
    await tap(tester, find.text('Chọn vị trí trên bản đồ'));
    map.camera = (center: (latitude: 10.5, longitude: 106.5), zoom: 17);
    await tap(tester, find.text('Dùng vị trí này'));
    expect(find.text('Đã chọn: 10.50000, 106.50000'), findsOneWidget);
  }

  final submit = find.widgetWithText(FilledButton, 'Gửi địa điểm');

  /// The submit button keeps spinning behind the dialog, so nothing settles.
  Future<void> submitUntilDialog(WidgetTester tester) async {
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('submits a place with photos', (tester) async {
    picker.photos = [pngBytes, pngBytes];
    await openForm(tester);
    await fill(tester);
    await tap(tester, find.text('Thêm ảnh'));
    expect(find.byType(Image), findsNWidgets(2));
    await tap(tester, submit);

    expect(find.textContaining('“Cà Phê Đen” đang chờ duyệt'), findsOneWidget);
    final place = api.submittedPlaces.single;
    expect(place, containsPair('name', 'Cà Phê Đen'));
    expect(place, containsPair('categoryId', 'cafe'));
    expect(place, containsPair('latitude', 10.5));
    expect(place, containsPair('longitude', 106.5));
    expect(place, containsPair('description', null));
    expect(place['mediaIds'], ['media-1', 'media-2']);
    for (final headers in api.uploadHeaders) {
      expect(headers['content-type'], 'image/png');
      expect(headers['content-length'], '${pngBytes.length}');
      expect(headers, isNot(contains('Authorization')));
    }

    await tap(tester, find.text('Xong'));
    expect(find.widgetWithText(AppBar, 'Đóng góp'), findsOneWidget);
  });

  testWidgets('checks the fields before sending', (tester) async {
    await openForm(tester);
    await tap(tester, submit);
    expect(find.text('Tên cần ít nhất 2 ký tự'), findsOneWidget);
    expect(find.text('Không được để trống'), findsOneWidget);
    expect(find.text('Địa chỉ cần ít nhất 5 ký tự'), findsOneWidget);
    expect(find.text('Hãy chọn vị trí trên bản đồ'), findsOneWidget);
    expect(api.requests, isNot(contains('POST /api/v1/places')));
  });

  testWidgets('asks for a closer look before accepting a pin', (tester) async {
    await openForm(tester);
    await tap(tester, find.text('Chọn vị trí trên bản đồ'));
    expect(map.config.initialCamera.zoom, 14);
    await tap(tester, find.text('Dùng vị trí này'));
    expect(find.textContaining('Hãy đặt ghim chính xác hơn'), findsOneWidget);
    expect(map.camera!.zoom, 16);
    await tap(tester, find.text('Dùng vị trí này'));
    expect(find.text('Đổi vị trí'), findsOneWidget);
  });

  testWidgets('keeps the form after a lost connection and repeats the same '
      'request', (tester) async {
    await openForm(tester);
    await fill(tester);
    api.offline = true;
    await tap(tester, submit);
    expect(find.textContaining('Không kết nối được'), findsOneWidget);
    api.offline = false;
    await tap(tester, submit);
    expect(find.text('Đã gửi'), findsOneWidget);
    expect(api.submittedPlaces.single['clientRequestId'], isNotEmpty);
  });

  testWidgets('says when changes came after a submission that was saved', (
    tester,
  ) async {
    await openForm(tester);
    await fill(tester);
    api.losePlaceAnswer = true;
    await tap(tester, submit);
    expect(find.textContaining('Không kết nối được'), findsOneWidget);
    await enter(tester, 'Tên địa điểm', 'Cà Phê Trắng');
    await tester.pumpAndSettle();
    await tap(tester, submit);
    expect(api.submittedPlaces.single['name'], 'Cà Phê Đen');
    expect(find.textContaining('chưa được lưu'), findsOneWidget);
    expect(find.textContaining('Cà Phê Trắng'), findsNothing);
  });

  testWidgets('asks for a reason when a similar place exists', (tester) async {
    api.duplicates = [
      {
        'id': 'old',
        'name': 'Cà Phê Đen Đá',
        'address': 'Quận 1',
        'distanceMeters': 18,
      },
    ];
    await openForm(tester);
    await fill(tester);
    await submitUntilDialog(tester);
    expect(find.textContaining('Cách 18 m'), findsOneWidget);

    await tester.tap(find.text('Không gửi'));
    await tester.pumpAndSettle();
    expect(api.submittedPlaces, isEmpty);
    expect(submit, findsOneWidget);

    await submitUntilDialog(tester);
    await tester.tap(find.text('Vẫn gửi'));
    await tester.pump();
    expect(find.text('Hãy viết ít nhất 5 ký tự'), findsOneWidget);
    await enter(tester, 'Địa điểm của bạn khác thế nào?', 'Quán ở tầng hai');
    await tester.tap(find.text('Vẫn gửi'));
    await tester.pumpAndSettle();
    expect(find.text('Đã gửi'), findsOneWidget);
    expect(api.submittedPlaces.single['duplicateAcknowledgement'], {
      'candidateIds': ['old'],
      'reason': 'Quán ở tầng hai',
    });
  });

  testWidgets('opens a similar place and returns to the filled form', (
    tester,
  ) async {
    api.duplicates = [
      {
        'id': 'a',
        'name': 'Cà Phê Đen Đá',
        'address': 'Quận 1',
        'distanceMeters': 18,
      },
    ];
    await openForm(tester);
    await fill(tester);
    await submitUntilDialog(tester);
    await tester.tap(find.text('Cà Phê Đen Đá'));
    await tester.pumpAndSettle();
    expect(find.text('Chi tiết'), findsOneWidget);
    expect(find.text('Quán A'), findsOneWidget);
    expect(api.submittedPlaces, isEmpty);

    await tap(tester, find.byType(BackButton));
    expect(find.text(' Cà Phê Đen '), findsOneWidget);
    await submitUntilDialog(tester);
    expect(find.text('Cà Phê Đen Đá'), findsOneWidget);
  });

  testWidgets('a failed photo can be retried or removed', (tester) async {
    picker.photos = [pngBytes];
    api.storageFails = true;
    await openForm(tester);
    await fill(tester);
    await tap(tester, find.text('Thêm ảnh'));
    await tap(tester, submit);
    expect(find.textContaining('Có ảnh chưa tải lên được'), findsOneWidget);
    expect(api.submittedPlaces, isEmpty);

    api.storageFails = false;
    await tap(tester, find.byTooltip('Tải lại ảnh'));
    expect(find.byTooltip('Tải lại ảnh'), findsNothing);

    picker.photos = [Uint8List.fromList('GIF89a'.codeUnits)];
    await tap(tester, find.text('Thêm ảnh'));
    expect(find.textContaining('Ảnh phải là JPEG'), findsOneWidget);
    await tap(tester, find.byTooltip('Bỏ ảnh').last);
    await tap(tester, submit);
    expect(api.submittedPlaces.single['mediaIds'], hasLength(1));
  });

  testWidgets('categories can be loaded again after a failure', (tester) async {
    api.categoriesFail = true;
    await openForm(tester);
    expect(submit, findsNothing);
    api.categoriesFail = false;
    await tap(tester, find.text('Thử lại'));
    expect(submit, findsOneWidget);
  });

  testWidgets('the form fits a small screen with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    picker.photos = List.filled(5, pngBytes);
    await openForm(tester);
    await tap(tester, find.text('Thêm ảnh'));
    expect(find.byType(Image), findsNWidgets(5));
    expect(find.text('Thêm ảnh'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('changes and removes the avatar', (tester) async {
    picker.photos = [pngBytes];
    await start(tester, 'Cá nhân');
    await tap(tester, find.text('Sửa hồ sơ'));
    await tap(tester, find.text('Chọn ảnh đại diện mới'));
    await tap(tester, find.widgetWithText(FilledButton, 'Lưu'));
    expect(api.user['avatarMediaId'], 'media-1');

    await tap(tester, find.text('Sửa hồ sơ'));
    await tap(tester, find.text('Xóa ảnh đại diện'));
    await tap(tester, find.widgetWithText(FilledButton, 'Lưu'));
    expect(api.user['avatarMediaId'], isNull);
    expect(api.user['displayName'], 'Lan');
  });
}
