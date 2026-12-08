import 'dart:convert';
import 'dart:typed_data';
import 'package:material_ui/material_ui.dart';
import 'logo_data.dart';

/// Infocare company logo, embedded in the app (see logo_data.dart).
class AppLogo extends StatelessWidget {
  final double height;
  const AppLogo({super.key, this.height = 32});

  static final Uint8List _bytes = base64Decode(kInfocareLogoBase64);

  @override
  Widget build(BuildContext context) {
    return Image.memory(
      _bytes,
      height: height,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      gaplessPlayback: true,
      semanticLabel: 'Infocare',
    );
  }
}
