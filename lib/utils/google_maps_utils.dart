class SelectedMapLocation {
  final String? locationName;
  final double? latitude;
  final double? longitude;

  const SelectedMapLocation({
    this.locationName,
    this.latitude,
    this.longitude,
  });

  bool get hasCoordinates => latitude != null && longitude != null;

  String get formattedCoordinates => hasCoordinates
      ? '${latitude!.toStringAsFixed(6)}, ${longitude!.toStringAsFixed(6)}'
      : '';
}

class GoogleMapsUtils {
  static bool _isValidLatLng(double? lat, double? lng) {
    return lat != null &&
        lng != null &&
        lat >= -90 &&
        lat <= 90 &&
        lng >= -180 &&
        lng <= 180;
  }

  /// Extracts coordinates (and place name if present) from:
  /// - Google Maps URLs with `!3d<lat>!4d<lng>`
  /// - Google Maps URLs with `@<lat>,<lng>`
  /// - Google Maps URLs with `q=`, `query=`, `ll=`, or `center=<lat>,<lng>`
  /// - Plain `lat, lng` or `lat lng` text
  static SelectedMapLocation? parseLocationInput(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return null;

    String? placeName;
    final placeMatch = RegExp(r'/maps/place/([^/@?#]+)').firstMatch(text);
    if (placeMatch != null) {
      try {
        final decoded = Uri.decodeComponent(
          placeMatch.group(1)!.replaceAll('+', ' '),
        ).trim();
        if (decoded.isNotEmpty) placeName = decoded;
      } catch (_) {}
    }

    // 1. Exact pin marker in Google Maps URLs: !3d25.390607!4d55.422953
    final pinMatches = RegExp(
      r'!3d(-?\d{1,3}(?:\.\d+)?)!4d(-?\d{1,3}(?:\.\d+)?)',
    ).allMatches(text).toList();
    if (pinMatches.isNotEmpty) {
      final last = pinMatches.last;
      final lat = double.tryParse(last.group(1)!);
      final lng = double.tryParse(last.group(2)!);
      if (_isValidLatLng(lat, lng)) {
        return SelectedMapLocation(
          locationName: placeName,
          latitude: lat,
          longitude: lng,
        );
      }
    }

    // 2. Viewport / center coordinates in Google Maps URLs: @25.390607,55.422953
    final atMatch = RegExp(
      r'@(-?\d{1,3}\.\d+),(-?\d{1,3}\.\d+)',
    ).firstMatch(text);
    if (atMatch != null) {
      final lat = double.tryParse(atMatch.group(1)!);
      final lng = double.tryParse(atMatch.group(2)!);
      if (_isValidLatLng(lat, lng)) {
        return SelectedMapLocation(
          locationName: placeName,
          latitude: lat,
          longitude: lng,
        );
      }
    }

    // 3. Query parameters: ?q=lat,lng / ?query=lat,lng / ?ll=lat,lng / ?center=lat,lng
    final uri = Uri.tryParse(text);
    if (uri != null && uri.hasQuery) {
      for (final key in ['q', 'query', 'll', 'center', 'destination']) {
        final val = uri.queryParameters[key];
        if (val != null && val.trim().isNotEmpty) {
          final qCoord = _matchPlainCoords(val);
          if (qCoord != null) {
            return SelectedMapLocation(
              locationName: placeName,
              latitude: qCoord.latitude,
              longitude: qCoord.longitude,
            );
          }
          placeName ??= val.trim();
        }
      }
    }

    // 4. Plain "lat, lng" or "lat lng"
    final plain = _matchPlainCoords(text);
    if (plain != null) {
      return SelectedMapLocation(
        locationName: placeName,
        latitude: plain.latitude,
        longitude: plain.longitude,
      );
    }

    if (placeName != null) {
      return SelectedMapLocation(locationName: placeName);
    }
    return null;
  }

  static SelectedMapLocation? _matchPlainCoords(String text) {
    final m = RegExp(
      r'(-?\d{1,3}\.\d+)[,\s]+(-?\d{1,3}\.\d+)',
    ).firstMatch(text);
    if (m == null) return null;
    final lat = double.tryParse(m.group(1)!);
    final lng = double.tryParse(m.group(2)!);
    if (!_isValidLatLng(lat, lng)) return null;
    return SelectedMapLocation(latitude: lat, longitude: lng);
  }

  /// Opens Google Maps in a browser tab centered on coordinates or search query.
  static String buildGoogleMapsUrl({
    double? lat,
    double? lng,
    String? query,
  }) {
    if (_isValidLatLng(lat, lng)) {
      return 'https://www.google.com/maps/search/?api=1&query=${lat!.toStringAsFixed(6)},${lng!.toStringAsFixed(6)}';
    }
    final q = (query ?? '').trim();
    if (q.isNotEmpty) {
      return 'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(q)}';
    }
    return 'https://www.google.com/maps/@25.2048,55.2708,11z';
  }

  /// Embeddable Google Maps preview URL (works without a Google Maps JS API key).
  static String buildGoogleMapsEmbedUrl({
    double? lat,
    double? lng,
    String? query,
    int zoom = 15,
  }) {
    if (_isValidLatLng(lat, lng)) {
      return 'https://maps.google.com/maps?q=${lat!.toStringAsFixed(6)},${lng!.toStringAsFixed(6)}&z=$zoom&output=embed';
    }
    final q = (query ?? '').trim();
    if (q.isNotEmpty) {
      return 'https://maps.google.com/maps?q=${Uri.encodeComponent(q)}&z=13&output=embed';
    }
    return 'https://maps.google.com/maps?q=Dubai,UAE&z=10&output=embed';
  }
}
