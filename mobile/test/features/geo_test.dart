import 'package:flutter_test/flutter_test.dart';
import 'package:local_review_map/core/uuid.dart';
import 'package:local_review_map/features/map/domain/geo.dart';

void main() {
  test('longitudes stay between -180 and 180', () {
    expect(normalizeLongitude(106.5), closeTo(106.5, 1e-9));
    expect(normalizeLongitude(181), closeTo(-179, 1e-9));
    expect(normalizeLongitude(-181), closeTo(179, 1e-9));
    expect(normalizeLongitude(466.5), closeTo(106.5, 1e-9));
  });

  test('the width of an area includes the 180th meridian', () {
    const GeoArea area = (north: 1, south: -1, west: 179, east: -179);
    expect(area.width, 2);
    expect(area.height, 2);
    expect(area.center.longitude.abs(), 180);
    const GeoArea city = (north: 10.8, south: 10.6, west: 106.6, east: 106.8);
    expect(city.center.latitude, closeTo(10.7, 1e-9));
    expect(city.center.longitude, closeTo(106.7, 1e-9));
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
