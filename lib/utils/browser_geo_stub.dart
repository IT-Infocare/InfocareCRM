import 'package:material_ui/material_ui.dart';

Future<({double lat, double lng})?> getCurrentBrowserPosition() async => null;

Widget buildGoogleMapsEmbedView(String embedUrl) {
  return Container(
    color: const Color(0xFFF1F5F9),
    alignment: Alignment.center,
    child: const Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.map_outlined, size: 36, color: Color(0xFF0F766E)),
        SizedBox(height: 8),
        Text(
          'Google Maps preview available in web browser',
          style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
        ),
      ],
    ),
  );
}
