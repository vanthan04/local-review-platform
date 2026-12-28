typedef GeoPoint = ({double latitude, double longitude});

/// `west` is greater than `east` when the area crosses the 180th meridian.
typedef GeoArea = ({double north, double south, double east, double west});

const GeoPoint hoChiMinhCity = (latitude: 10.7769, longitude: 106.7009);

/// Maps can report 181 for -179 after scrolling around the world.
double normalizeLongitude(double value) => (value + 180) % 360 - 180;

extension GeoAreaSize on GeoArea {
  double get height => north - south;
  double get width => east - west + (west > east ? 360 : 0);
  GeoPoint get center => (
    latitude: (north + south) / 2,
    longitude: normalizeLongitude(west + width / 2),
  );
}
