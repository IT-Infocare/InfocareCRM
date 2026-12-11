import 'package:flutter_test/flutter_test.dart';
import 'package:infocare_crm/utils/date_utils.dart';
import 'package:infocare_crm/utils/google_maps_utils.dart';

void main() {
  group('AppDateUtils form formatting', () {
    test('formatFormDate formats as DD.MM.YYYY', () {
      expect(AppDateUtils.formatFormDate(DateTime(2026, 12, 10)), '10.12.2026');
      expect(AppDateUtils.formatFormDate(DateTime(2026, 1, 5)), '05.01.2026');
      expect(AppDateUtils.formatFormDate(null), '-');
    });

    test('formatFormDateTime formats as DD.MM.YYYY hh:mm a', () {
      expect(
        AppDateUtils.formatFormDateTime(DateTime(2026, 12, 10, 14, 30)),
        '10.12.2026 02:30 PM',
      );
      expect(AppDateUtils.formatFormDateTime(null), '-');
    });

    test('formatDate defaults to DD.MM.YYYY', () {
      expect(AppDateUtils.formatDate(DateTime(2026, 10, 23)), '23.10.2026');
      expect(AppDateUtils.formatDate(null), '-');
    });
  });

  group('GoogleMapsUtils', () {
    test('parses Google Maps place URL with !3d and !4d pin coords', () {
      final res = GoogleMapsUtils.parseLocationInput(
        'https://www.google.com/maps/place/Al+Mirgab,+Sharjah/@25.390100,55.421000,17z/data=!3m1!4b1!4m6!3m5!1s0x0!8m2!3d25.390607!4d55.422953',
      );
      expect(res, isNotNull);
      expect(res!.locationName, 'Al Mirgab, Sharjah');
      expect(res.latitude, closeTo(25.390607, 0.000001));
      expect(res.longitude, closeTo(55.422953, 0.000001));
    });

    test('parses Google Maps @lat,lng URL', () {
      final res = GoogleMapsUtils.parseLocationInput(
        'https://www.google.com/maps/@25.204849,55.270783,15z',
      );
      expect(res, isNotNull);
      expect(res!.latitude, closeTo(25.204849, 0.000001));
      expect(res.longitude, closeTo(55.270783, 0.000001));
    });

    test('parses query param ?q=lat,lng URL', () {
      final res = GoogleMapsUtils.parseLocationInput(
        'https://maps.google.com/?q=25.390607,55.422953',
      );
      expect(res, isNotNull);
      expect(res!.formattedCoordinates, '25.390607, 55.422953');
    });

    test('parses plain coordinates and rejects out-of-range values', () {
      final ok = GoogleMapsUtils.parseLocationInput('25.390607, 55.422953');
      expect(ok?.hasCoordinates, isTrue);
      expect(ok?.formattedCoordinates, '25.390607, 55.422953');

      expect(GoogleMapsUtils.parseLocationInput('95.123, 55.422'), isNull);
    });

    test('builds valid Google Maps and embed URLs', () {
      expect(
        GoogleMapsUtils.buildGoogleMapsUrl(lat: 25.390607, lng: 55.422953),
        'https://www.google.com/maps/search/?api=1&query=25.390607,55.422953',
      );
      expect(
        GoogleMapsUtils.buildGoogleMapsEmbedUrl(lat: 25.390607, lng: 55.422953),
        'https://maps.google.com/maps?q=25.390607,55.422953&z=15&output=embed',
      );
    });
  });
}
