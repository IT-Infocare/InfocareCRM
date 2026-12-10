import 'dart:async';
import 'dart:js_interop';
import 'dart:ui_web' as ui_web;
import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;

int _embedViewCounter = 0;

Future<({double lat, double lng})?> getCurrentBrowserPosition() {
  final completer = Completer<({double lat, double lng})?>();
  try {
    web.window.navigator.geolocation.getCurrentPosition(
      ((web.GeolocationPosition pos) {
        if (!completer.isCompleted) {
          completer.complete((
            lat: pos.coords.latitude.toDouble(),
            lng: pos.coords.longitude.toDouble(),
          ));
        }
      }).toJS,
      ((web.GeolocationPositionError _) {
        if (!completer.isCompleted) completer.complete(null);
      }).toJS,
      web.PositionOptions(
        enableHighAccuracy: true,
        timeout: 10000,
        maximumAge: 60000,
      ),
    );
  } catch (_) {
    if (!completer.isCompleted) completer.complete(null);
  }
  return completer.future;
}

Widget buildGoogleMapsEmbedView(String embedUrl) {
  final viewType = 'gmaps-embed-${_embedViewCounter++}-${embedUrl.hashCode}';
  ui_web.platformViewRegistry.registerViewFactory(viewType, (int _) {
    final iframe = web.HTMLIFrameElement()
      ..src = embedUrl
      ..style.border = '0'
      ..style.width = '100%'
      ..style.height = '100%'
      ..loading = 'lazy'
      ..allowFullscreen = true;
    iframe.setAttribute('referrerpolicy', 'no-referrer-when-downgrade');
    return iframe;
  });

  return HtmlElementView(key: ValueKey(viewType), viewType: viewType);
}
