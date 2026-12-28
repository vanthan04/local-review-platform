import 'package:flutter_test/flutter_test.dart';
import 'package:local_review_map/core/uuid.dart';
import 'package:local_review_map/features/places/domain/coordinates.dart';

void main() {
  test('reads the formats that map apps copy', () {
    const expected = (latitude: 10.7769, longitude: 106.7009);
    for (final text in [
      '10.7769, 106.7009',
      ' 10.7769,106.7009 ',
      '(10.7769, 106.7009)',
      '10.7769 106.7009',
    ]) {
      expect(parseCoordinates(text), expected, reason: text);
    }
    expect(parseCoordinates('-33.5, -70'), (latitude: -33.5, longitude: -70.0));
  });

  test('rejects anything else', () {
    for (final text in ['', '10.7769', '91, 0', '0, 181', 'a, b', '1, 2, 3']) {
      expect(parseCoordinates(text), isNull, reason: text);
    }
  });

  test('random UUIDs have the version 4 format and differ', () {
    final uuids = List.generate(100, (_) => randomUuid());
    expect(uuids.toSet(), hasLength(100));
    final format = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    );
    expect(uuids, everyElement(matches(format)));
  });
}
