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

/// Interactive click-to-pin map embedded from same-origin `map_picker.html`.
/// Clicking or dragging the pin calls [onLocationPicked] immediately.
class InteractiveMapPickerView extends StatefulWidget {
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
  State<InteractiveMapPickerView> createState() =>
      _InteractiveMapPickerViewState();
}

class _InteractiveMapPickerViewState extends State<InteractiveMapPickerView> {
  late final String _channel;
  late final String _viewType;
  web.HTMLIFrameElement? _iframe;
  late final JSFunction _messageListener;
  double? _lastSentLat;
  double? _lastSentLng;

  @override
  void initState() {
    super.initState();
    final id = _embedViewCounter++;
    _channel = 'crm-map-$id';
    _viewType = 'crm-interactive-map-$id';
    _lastSentLat = widget.lat;
    _lastSentLng = widget.lng;

    final query = <String>['channel=$_channel'];
    if (widget.lat != null && widget.lng != null) {
      query.add('lat=${widget.lat!.toStringAsFixed(6)}');
      query.add('lng=${widget.lng!.toStringAsFixed(6)}');
    }
    final src = 'map_picker.html?${query.join('&')}';

    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int _) {
      final iframe = web.HTMLIFrameElement()
        ..src = src
        ..style.border = '0'
        ..style.width = '100%'
        ..style.height = '100%'
        ..allowFullscreen = true;
      _iframe = iframe;
      return iframe;
    });

    _messageListener = ((web.MessageEvent event) {
      try {
        final raw = event.data.dartify();
        if (raw is Map &&
            raw['type'] == 'crm-map-pick' &&
            raw['channel'] == _channel) {
          final lat = (raw['lat'] as num?)?.toDouble();
          final lng = (raw['lng'] as num?)?.toDouble();
          if (lat != null && lng != null && mounted) {
            _lastSentLat = lat;
            _lastSentLng = lng;
            widget.onLocationPicked(lat, lng);
          }
        }
      } catch (_) {
        // Ignore unrelated postMessage payloads.
      }
    }).toJS;

    web.window.addEventListener('message', _messageListener);
  }

  @override
  void didUpdateWidget(covariant InteractiveMapPickerView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final lat = widget.lat;
    final lng = widget.lng;
    if (lat != null &&
        lng != null &&
        (lat != _lastSentLat || lng != _lastSentLng)) {
      _lastSentLat = lat;
      _lastSentLng = lng;
      final payload = <String, Object>{
        'type': 'crm-map-set',
        'channel': _channel,
        'lat': lat,
        'lng': lng,
      }.jsify();
      _iframe?.contentWindow?.postMessage(payload, '*'.toJS);
    }
  }

  @override
  void dispose() {
    web.window.removeEventListener('message', _messageListener);
    _iframe = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return HtmlElementView(key: ValueKey(_viewType), viewType: _viewType);
  }
}
