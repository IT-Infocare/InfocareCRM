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
          'Interactive map available in web browser',
          style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
        ),
      ],
    ),
  );
}

class InteractiveMapPickerView extends StatelessWidget {
  final double? lat;
  final double? lng;
  final void Function(double lat, double lng) onLocationPicked;

  const InteractiveMapPickerView({
    super.key,
    required this.lat,
    required this.lng,
    required this.onLocationPicked,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF1F5F9),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.location_on, size: 36, color: Color(0xFF0F766E)),
          const SizedBox(height: 8),
          Text(
            lat != null && lng != null
                ? 'Pinned: ${lat!.toStringAsFixed(6)}, ${lng!.toStringAsFixed(6)}'
                : 'Interactive map available in web browser',
            style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }
}
