import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/app_theme.dart';
import '../utils/browser_geo.dart';
import '../utils/google_maps_utils.dart';

class _PlaceResult {
  final String displayName;
  final String shortName;
  final double lat;
  final double lng;

  const _PlaceResult({
    required this.displayName,
    required this.shortName,
    required this.lat,
    required this.lng,
  });
}

/// Interactive location selector dialog.
///
/// Supports:
/// 1. Clicking anywhere on the interactive map (or dragging the pin) to pin GPS & auto-fill area name
/// 2. Searching places/areas directly inside the dialog
/// 3. Capturing current device GPS coordinates via browser geolocation
/// 4. Pasting any Google Maps URL or coordinates (with 1-click Paste button)
class GoogleMapsPickerDialog extends StatefulWidget {
  final String? initialLocation;
  final String? initialCoordinates;

  const GoogleMapsPickerDialog({
    super.key,
    this.initialLocation,
    this.initialCoordinates,
  });

  @override
  State<GoogleMapsPickerDialog> createState() => _GoogleMapsPickerDialogState();
}

class _GoogleMapsPickerDialogState extends State<GoogleMapsPickerDialog> {
  final _searchController = TextEditingController();
  final _mapsLinkController = TextEditingController();
  final _locationNameController = TextEditingController();
  final _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 8),
      headers: const {'Accept': 'application/json'},
    ),
  );

  double? _lat;
  double? _lng;
  int _reverseGeocodeSeq = 0;

  bool _isSearching = false;
  bool _isLocating = false;
  bool _isResolvingAddress = false;
  String? _statusMessage;
  List<_PlaceResult> _results = [];

  @override
  void initState() {
    super.initState();
    final initialLoc = (widget.initialLocation ?? '').trim();
    final initialCoord = (widget.initialCoordinates ?? '').trim();
    _locationNameController.text = initialLoc;
    _searchController.text = initialLoc;

    final parsed =
        GoogleMapsUtils.parseLocationInput(initialCoord) ??
        GoogleMapsUtils.parseLocationInput(initialLoc);
    if (parsed != null && parsed.hasCoordinates) {
      _lat = parsed.latitude;
      _lng = parsed.longitude;
      _mapsLinkController.text = parsed.formattedCoordinates;
      if (_locationNameController.text.isEmpty &&
          (parsed.locationName ?? '').isNotEmpty) {
        _locationNameController.text = parsed.locationName!;
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _mapsLinkController.dispose();
    _locationNameController.dispose();
    _dio.close();
    super.dispose();
  }

  Future<void> _reverseGeocode(
    double lat,
    double lng, {
    bool overwriteExisting = true,
  }) async {
    final seq = ++_reverseGeocodeSeq;
    if (mounted) setState(() => _isResolvingAddress = true);
    try {
      final response = await _dio.get<dynamic>(
        'https://nominatim.openstreetmap.org/reverse',
        queryParameters: {'lat': lat, 'lon': lng, 'format': 'json'},
      );
      if (!mounted || seq != _reverseGeocodeSeq) return;
      if (response.data is Map) {
        final map = response.data as Map;
        final addr = map['address'] is Map ? map['address'] as Map : null;
        final area =
            addr?['suburb'] ??
            addr?['neighbourhood'] ??
            addr?['quarter'] ??
            addr?['city_district'] ??
            addr?['road'] ??
            addr?['amenity'] ??
            addr?['building'];
        final city =
            addr?['city'] ??
            addr?['town'] ??
            addr?['village'] ??
            addr?['state'] ??
            addr?['county'];
        final parts = <String>[
          if (area != null && area.toString().trim().isNotEmpty)
            area.toString().trim(),
          if (city != null &&
              city.toString().trim().isNotEmpty &&
              city.toString().trim().toLowerCase() !=
                  (area?.toString().trim().toLowerCase() ?? ''))
            city.toString().trim(),
        ];
        final resolved = parts.isNotEmpty
            ? parts.join(', ')
            : (map['display_name']?.toString().split(',').take(2).join(', ') ??
                  '');
        if (resolved.trim().isNotEmpty &&
            (overwriteExisting ||
                _locationNameController.text.trim().isEmpty)) {
          setState(() {
            _locationNameController.text = resolved.trim();
            _statusMessage = 'Pinned: ${resolved.trim()}';
          });
        }
      }
    } catch (_) {
      // Coordinates alone are still valid.
    } finally {
      if (mounted && seq == _reverseGeocodeSeq) {
        setState(() => _isResolvingAddress = false);
      }
    }
  }

  void _onMapPicked(double lat, double lng) {
    setState(() {
      _lat = lat;
      _lng = lng;
      _results = [];
      _mapsLinkController.text =
          '${lat.toStringAsFixed(6)}, ${lng.toStringAsFixed(6)}';
      _statusMessage =
          'Pinned on map (${lat.toStringAsFixed(6)}, ${lng.toStringAsFixed(6)})';
    });
    _reverseGeocode(lat, lng, overwriteExisting: true);
  }

  Future<void> _searchPlaces() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;

    // If user typed/pasted a Google Maps link or coordinates in search box, parse it directly.
    final direct = GoogleMapsUtils.parseLocationInput(query);
    if (direct != null && direct.hasCoordinates) {
      setState(() {
        _lat = direct.latitude;
        _lng = direct.longitude;
        if ((direct.locationName ?? '').isNotEmpty) {
          _locationNameController.text = direct.locationName!;
        }
        _mapsLinkController.text = direct.formattedCoordinates;
        _results = [];
        _statusMessage = 'Coordinates extracted from input.';
      });
      if ((direct.locationName ?? '').isEmpty) {
        _reverseGeocode(direct.latitude!, direct.longitude!, overwriteExisting: false);
      }
      return;
    }

    setState(() {
      _isSearching = true;
      _statusMessage = null;
      _results = [];
    });

    try {
      final response = await _dio.get<dynamic>(
        'https://nominatim.openstreetmap.org/search',
        queryParameters: {
          'q': query,
          'format': 'json',
          'limit': 6,
          'addressdetails': 1,
        },
      );
      final rawList = response.data is List ? response.data as List : const [];
      final parsedResults = <_PlaceResult>[];
      for (final item in rawList) {
        if (item is! Map) continue;
        final lat = double.tryParse(item['lat']?.toString() ?? '');
        final lng = double.tryParse(item['lon']?.toString() ?? '');
        final display = item['display_name']?.toString().trim() ?? '';
        if (lat == null || lng == null || display.isEmpty) continue;
        final parts = display
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();
        final shortName = parts.length >= 2
            ? '${parts[0]}, ${parts[1]}'
            : display;
        parsedResults.add(
          _PlaceResult(
            displayName: display,
            shortName: shortName,
            lat: lat,
            lng: lng,
          ),
        );
      }

      if (!mounted) return;
      setState(() {
        _results = parsedResults;
        if (parsedResults.isEmpty) {
          _statusMessage =
              'No places matched "$query". Click directly on the map below to pin the location.';
        } else {
          final first = parsedResults.first;
          _lat = first.lat;
          _lng = first.lng;
          _locationNameController.text = first.shortName;
          _mapsLinkController.text =
              '${first.lat.toStringAsFixed(6)}, ${first.lng.toStringAsFixed(6)}';
          _statusMessage = 'Found "${first.shortName}" — click map to fine-tune pin.';
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _statusMessage =
            'Search unavailable. Click directly on the map below or paste coordinates.';
      });
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  void _selectResult(_PlaceResult place) {
    setState(() {
      _lat = place.lat;
      _lng = place.lng;
      _locationNameController.text = place.shortName;
      _mapsLinkController.text =
          '${place.lat.toStringAsFixed(6)}, ${place.lng.toStringAsFixed(6)}';
      _results = [];
      _statusMessage = 'Selected: ${place.shortName}';
    });
  }

  void _onMapsLinkChanged(String raw) {
    final parsed = GoogleMapsUtils.parseLocationInput(raw);
    if (parsed == null) return;
    setState(() {
      if (parsed.hasCoordinates) {
        _lat = parsed.latitude;
        _lng = parsed.longitude;
        _statusMessage =
            'Pinned from Google Maps (${parsed.formattedCoordinates})';
      }
      if ((parsed.locationName ?? '').isNotEmpty) {
        _locationNameController.text = parsed.locationName!;
      }
    });
    if (parsed.hasCoordinates && (parsed.locationName ?? '').isEmpty) {
      _reverseGeocode(
        parsed.latitude!,
        parsed.longitude!,
        overwriteExisting: false,
      );
    }
  }

  Future<void> _pasteFromClipboard() async {
    try {
      final clip = await Clipboard.getData('text/plain');
      final text = clip?.text?.trim() ?? '';
      if (text.isEmpty) {
        if (mounted) {
          setState(() {
            _statusMessage =
                'Clipboard is empty. Copy coordinates or a Google Maps URL first.';
          });
        }
        return;
      }
      _mapsLinkController.text = text;
      final parsed = GoogleMapsUtils.parseLocationInput(text);
      if (parsed == null) {
        if (mounted) {
          setState(() {
            _statusMessage =
                'Could not find coordinates in clipboard text. Copy coordinates or full Google Maps URL (with @lat,lng).';
          });
        }
        return;
      }
      _onMapsLinkChanged(text);
    } catch (_) {
      if (mounted) {
        setState(() {
          _statusMessage = 'Press Cmd+V / Ctrl+V inside the link box to paste.';
        });
      }
    }
  }

  Future<void> _openGoogleMaps() async {
    final url = GoogleMapsUtils.buildGoogleMapsUrl(
      lat: _lat,
      lng: _lng,
      query: _searchController.text.trim().isNotEmpty
          ? _searchController.text.trim()
          : _locationNameController.text.trim(),
    );
    final uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (mounted) {
      setState(() {
        _statusMessage =
            'In Google Maps, right-click the spot to copy coordinates (or copy the URL), then click Paste below.';
      });
    }
  }

  Future<void> _useCurrentGps() async {
    setState(() {
      _isLocating = true;
      _statusMessage = null;
    });
    final pos = await getCurrentBrowserPosition();
    if (!mounted) return;
    if (pos == null) {
      setState(() {
        _isLocating = false;
        _statusMessage =
            'Could not read device GPS. Allow browser location permission or click on the map below.';
      });
      return;
    }

    setState(() {
      _lat = pos.lat;
      _lng = pos.lng;
      _mapsLinkController.text =
          '${pos.lat.toStringAsFixed(6)}, ${pos.lng.toStringAsFixed(6)}';
      _statusMessage = 'Captured current GPS location.';
    });

    await _reverseGeocode(pos.lat, pos.lng, overwriteExisting: true);
    if (mounted) setState(() => _isLocating = false);
  }

  void _confirm() {
    final locName = _locationNameController.text.trim();
    Navigator.of(context).pop(
      SelectedMapLocation(
        locationName: locName.isNotEmpty ? locName : null,
        latitude: _lat,
        longitude: _lng,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasCoords = _lat != null && _lng != null;
    final coordsDisplay = hasCoords
        ? '${_lat!.toStringAsFixed(6)}, ${_lng!.toStringAsFixed(6)}'
        : 'Not pinned yet';

    return Dialog(
      child: Container(
        width: 700,
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Row(
                      children: [
                        Icon(
                          Icons.location_on,
                          color: AppTheme.primaryTeal,
                          size: 22,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Select Location from Google Maps',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Search bar + Use Current GPS
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onSubmitted: (_) => _searchPlaces(),
                      decoration: const InputDecoration(
                        hintText:
                            'Search area or landmark (e.g. Al Mirgab, Sharjah)',
                        prefixIcon: Icon(Icons.search, size: 18),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _isSearching ? null : _searchPlaces,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                    ),
                    child: _isSearching
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Search'),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: _isLocating ? null : _useCurrentGps,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 14,
                      ),
                    ),
                    icon: _isLocating
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(
                            Icons.my_location,
                            size: 16,
                            color: AppTheme.primaryTeal,
                          ),
                    label: const Text('My GPS'),
                  ),
                ],
              ),

              if (_results.isNotEmpty) ...[
                const SizedBox(height: 10),
                Material(
                  color: AppTheme.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: const BorderSide(color: AppTheme.border),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 160),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: _results.length,
                      separatorBuilder: (_, _) =>
                          const Divider(height: 1, color: AppTheme.border),
                      itemBuilder: (_, index) {
                        final r = _results[index];
                        return ListTile(
                          dense: true,
                          leading: const Icon(
                            Icons.place_outlined,
                            size: 18,
                            color: AppTheme.primaryTeal,
                          ),
                          title: Text(
                            r.shortName,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            '${r.displayName} (${r.lat.toStringAsFixed(5)}, ${r.lng.toStringAsFixed(5)})',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11),
                          ),
                          onTap: () => _selectResult(r),
                        );
                      },
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 12),

              // Interactive click-to-pin map right inside the dialog
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  height: 300,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    border: Border.all(color: AppTheme.border),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: InteractiveMapPickerView(
                    lat: _lat,
                    lng: _lng,
                    onLocationPicked: _onMapPicked,
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Optional: Paste Google Maps URL or coordinates
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Or Paste Google Maps Link / Coordinates',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _openGoogleMaps,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: const Icon(
                      Icons.open_in_new,
                      size: 13,
                      color: AppTheme.primaryTeal,
                    ),
                    label: const Text(
                      'Open Google Maps',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _mapsLinkController,
                      onChanged: _onMapsLinkChanged,
                      decoration: const InputDecoration(
                        hintText:
                            'e.g. https://www.google.com/maps/place/... or 25.390607, 55.422953',
                        prefixIcon: Icon(Icons.link, size: 18),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: _pasteFromClipboard,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 14,
                      ),
                    ),
                    icon: const Icon(Icons.content_paste, size: 15),
                    label: const Text('Paste'),
                  ),
                ],
              ),

              if (_statusMessage != null || _isResolvingAddress) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (_isResolvingAddress) ...[
                      const SizedBox(
                        width: 12,
                        height: 12,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Expanded(
                      child: Text(
                        _isResolvingAddress
                            ? 'Looking up area name...'
                            : _statusMessage!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.primaryTeal,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ],

              const SizedBox(height: 14),

              // Final Location / Area + GPS Coordinates summary
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Location / Area Label',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 4),
                        TextField(
                          controller: _locationNameController,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            hintText: 'e.g. Al Mirgab, Sharjah',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Pinned GPS',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 13,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppTheme.border),
                          ),
                          child: Text(
                            coordsDisplay,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: hasCoords
                                  ? AppTheme.textPrimary
                                  : AppTheme.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    onPressed:
                        (_locationNameController.text.trim().isNotEmpty ||
                            hasCoords)
                        ? _confirm
                        : null,
                    icon: const Icon(Icons.check, size: 16),
                    label: const Text('Use This Location'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
