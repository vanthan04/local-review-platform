/// Reads "10.7769, 106.7009", the format that map apps copy. Returns null
/// when the text is not a position on Earth.
({double latitude, double longitude})? parseCoordinates(String text) {
  final match = RegExp(
    r'^\(?(-?\d{1,2}(?:\.\d+)?)\s*[,;\s]\s*(-?\d{1,3}(?:\.\d+)?)\)?$',
  ).firstMatch(text.trim());
  if (match == null) return null;
  final latitude = double.parse(match[1]!);
  final longitude = double.parse(match[2]!);
  if (latitude.abs() > 90 || longitude.abs() > 180) return null;
  return (latitude: latitude, longitude: longitude);
}
