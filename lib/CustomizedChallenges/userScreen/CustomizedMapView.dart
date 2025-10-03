import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as MapBox;

class MapViewPage extends StatefulWidget {
  final Map<String, dynamic> runData;

  const MapViewPage({
    super.key,
    required this.runData,
  });

  @override
  State<MapViewPage> createState() => _MapViewPageState();
}

class _MapViewPageState extends State<MapViewPage> {
  MapBox.MapboxMap? _mapboxMap;
  Uint8List? _startMarkerImage;
  Uint8List? _endMarkerImage;
  MapBox.PolylineAnnotationManager? _polylineManager;
  MapBox.PointAnnotationManager? _pointAnnotationManager;
  MapBox.PointAnnotation? _startMarker;
  MapBox.PointAnnotation? _endMarker;
  final DraggableScrollableController _draggableController =
  DraggableScrollableController();
  final ValueNotifier<double> _sheetSizeNotifier = ValueNotifier<double>(0.0);

  @override
  void initState() {
    super.initState();
    _draggableController.addListener(() {
      _sheetSizeNotifier.value = _draggableController.size;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _draggableController.animateTo(
        0.5,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    });
  }
  Future<String> _reverseGeocode(MapBox.Position position) async {
    final response = await http.get(
      Uri.parse(
          'https://api.mapbox.com/geocoding/v5/mapbox.places/'
              '${position.lng},${position.lat}.json?'
              'access_token=sk.eyJ1IjoiZWxldmFkbyIsImEiOiJjbWF3NmhncHcwYTZqMm1zYnBkemFiZzU4In0.g38tPTuK2UE8kh5swCp4Gg'
              '&types=address,locality,neighborhood,place'
      ),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['features']?[0]['place_name'] ?? 'Unknown location';
    }
    return 'Unknown location';
  }
  Future<void> _loadMarkerImages() async {
    try {
      // Load start marker
      final ByteData startBytes = await rootBundle.load('assets/green.png');
      _startMarkerImage = startBytes.buffer.asUint8List();

      // Load end marker
      final ByteData endBytes = await rootBundle.load('assets/logo.jpg');
      _endMarkerImage = endBytes.buffer.asUint8List();
    } catch (e) {
      print("Could not load marker images: $e");
    }
  }

  Future<void> _addMarkerImagesToStyle() async {
    if (_mapboxMap == null) return;

    try {
      if (_startMarkerImage != null) {
        final hasImage = await _mapboxMap!.style.hasStyleImage('start-marker');
        if (!hasImage) {
          await _mapboxMap!.style.addStyleImage(
            'start-marker',
            1.0,
            MapBox.MbxImage(
              width: 100,
              height: 100,
              data: _startMarkerImage!,
            ),
            false,
            [],
            [],
            null,
          );
        }
      }
      if (_endMarkerImage != null) {
        final hasImage = await _mapboxMap!.style.hasStyleImage('end-marker');
        if (!hasImage) {
          await _mapboxMap!.style.addStyleImage(
            'end-marker',
            1.0,
            MapBox.MbxImage(
              width: 100,
              height: 100,
              data: _endMarkerImage!,
            ),
            false,
            [],
            [],
            null,
          );
        }
      }
    } catch (e) {
      print("Error adding marker images: $e");
    }
  }

  Future<void> _initStartMarker(double lng, double lat) async {
    if (_startMarkerImage == null) return;

    _pointAnnotationManager ??=
    await _mapboxMap!.annotations.createPointAnnotationManager();

    if (_startMarker == null) {
      _startMarker = await _pointAnnotationManager?.create(
        MapBox.PointAnnotationOptions(
          geometry: MapBox.Point(
            coordinates: MapBox.Position(lng, lat),
          ),
          image: _startMarkerImage,
          iconSize: 0.4,
        ),
      );
    }
  }

  Future<void> _initEndMarker(double lng, double lat) async {
    if (_endMarkerImage == null) return;

    _pointAnnotationManager ??=
    await _mapboxMap!.annotations.createPointAnnotationManager();

    if (_endMarker == null) {
      _endMarker = await _pointAnnotationManager?.create(
        MapBox.PointAnnotationOptions(
          geometry: MapBox.Point(
            coordinates: MapBox.Position(lng, lat),
          ),
          image: _endMarkerImage,
          iconSize: 0.4,
        ),
      );
    }
  }

  List<Map<String, dynamic>> _parseMappingPoints() {
    try {
      if (widget.runData['mappingPoint'] is String) {
        return List<Map<String, dynamic>>.from(
            jsonDecode(widget.runData['mappingPoint']));
      }
      return List<Map<String, dynamic>>.from(widget.runData['mappingPoint']);
    } catch (e) {
      print("Error parsing mapping points: $e");
      return [];
    }
  }

  List<List<double>> _convertRouteToPoints() {
    final mappingPoints = _parseMappingPoints();
    return mappingPoints
        .map<List<double>>((point) => [point['lon'] * 1.0, point['lat'] * 1.0])
        .toList();
  }

  String _formatDuration(String startTime, String endTime) {
    try {
      final startParts = startTime.split(':');
      final endParts = endTime.split(':');

      final start = DateTime(
        2025, 1, 1,
        int.parse(startParts[0]),
        int.parse(startParts[1]),
        int.parse(startParts[2]),
      );

      final end = DateTime(
        2025, 1, 1,
        int.parse(endParts[0]),
        int.parse(endParts[1]),
        int.parse(endParts[2]),
      );

      final duration = end.difference(start);
      final hours = duration.inHours;
      final minutes = duration.inMinutes.remainder(60);
      final seconds = duration.inSeconds.remainder(60);

      if (hours > 0) {
        return '${hours}h ${minutes}m ${seconds}s';
      } else if (minutes > 0) {
        return '${minutes}m ${seconds}s';
      } else {
        return '${seconds}s';
      }
    } catch (e) {
      print("Error formatting duration: $e");
      return 'N/A';
    }
  }

  String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('MMM d, yyyy').format(date);
    } catch (e) {
      return dateStr;
    }
  }

  String _formatDistance(double distance) {
    if (distance < 1000) {
      return '${distance.toStringAsFixed(0)} m';
    } else {
      return '${(distance / 1000).toStringAsFixed(2)} km';
    }
  }

  Widget _buildMapView() {
    return MapBox.MapWidget(
      key: ValueKey('map_${widget.runData['_id']}'),
      cameraOptions: MapBox.CameraOptions(
        center: MapBox.Point(
          coordinates: MapBox.Position(
            _parseMappingPoints().first['lon'] ?? 0.0,
            _parseMappingPoints().first['lat'] ?? 0.0,
          ),
        ),
        zoom: 16.0,
      ),
      styleUri: "mapbox://styles/mapbox/dark-v11",
      onMapCreated: (MapBox.MapboxMap mapboxMap) async {
        _mapboxMap = mapboxMap;
        await _loadMarkerImages();

        final mappingPoints = _parseMappingPoints();
        if (mappingPoints.isEmpty) return;

        final double startLat = mappingPoints.first['lat'] ?? 0.0;
        final double startLon = mappingPoints.first['lon'] ?? 0.0;
        final double endLat = mappingPoints.last['lat'] ?? 0.0;
        final double endLon = mappingPoints.last['lon'] ?? 0.0;
        await _addMarkerImagesToStyle();
        await mapboxMap.gestures.updateSettings(MapBox.GesturesSettings(
          scrollEnabled: true,
          quickZoomEnabled: true,
          rotateEnabled: true,
          pitchEnabled: true,
          doubleTapToZoomInEnabled: true,
          pinchToZoomEnabled: true,
        ));
        final List<List<double>> lineCoords = _convertRouteToPoints();
        final geoJson = jsonEncode({
          "type": "Feature",
          "geometry": {
            "type": "LineString",
            "coordinates": lineCoords,
          },
        });

        await mapboxMap.style.addSource(MapBox.GeoJsonSource(
          id: 'route_source_${widget.runData['_id']}',
          data: geoJson,
        ));

        await mapboxMap.style.addLayer(MapBox.LineLayer(
          id: 'route_layer_${widget.runData['_id']}',
          sourceId: 'route_source_${widget.runData['_id']}',
          lineColor: Colors.red.value,
          lineWidth: 4,
        ));

        // Annotation managers
        _polylineManager = await mapboxMap.annotations
            .createPolylineAnnotationManager();
        _pointAnnotationManager = await mapboxMap.annotations
            .createPointAnnotationManager();

        // Add markers AFTER images are added to style
        await _initStartMarker(startLon, startLat);
        await _initEndMarker(endLon, endLat);
      },
    );
  }

  Widget _buildRunDetails() {
    final mappingPoints = _parseMappingPoints();
    final distance = widget.runData['distance'] is String
        ? double.tryParse(widget.runData['distance']) ?? 0.0
        : (widget.runData['distance'] as num?)?.toDouble() ?? 0.0;

    final duration = _formatDuration(
      widget.runData['startTime'],
      widget.runData['endTime'],
    );

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey[400],
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            SizedBox(height: 20),

            // Run details
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'DISTANCE',
                      style: TextStyle(
                        color: Colors.amber,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      _formatDistance(distance),
                      style: TextStyle(
                        color: Theme.of(context).primaryColor,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'DURATION',
                      style: TextStyle(
                        color: Colors.amber,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      duration,
                      style: TextStyle(
                        color: Theme.of(context).primaryColor,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            SizedBox(height: 20),

            // Date and time
            Row(
              children: [
                Icon(Icons.calendar_today, size: 16, color: Colors.grey),
                SizedBox(width: 8),
                Text(
                  _formatDate(widget.runData['createdAt'] ?? widget.runData['date']),
                  style: TextStyle(color: Colors.grey),
                ),
                SizedBox(width: 20),
                Icon(Icons.access_time, size: 16, color: Colors.grey),
                SizedBox(width: 8),
                Text(
                  widget.runData['startTime'],
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
            SizedBox(height: 20),

            // Start and end points
            if (mappingPoints.isNotEmpty) ...[
              FutureBuilder<String>(
                future: _reverseGeocode(MapBox.Position(
                  mappingPoints.first['lon'] ?? 0.0,
                  mappingPoints.first['lat'] ?? 0.0,
                )),
                builder: (context, startSnapshot) {
                  return FutureBuilder<String>(
                    future: _reverseGeocode(MapBox.Position(
                      mappingPoints.last['lon'] ?? 0.0,
                      mappingPoints.last['lat'] ?? 0.0,
                    )),
                    builder: (context, endSnapshot) {
                      return Column(
                        children: [
                          Row(
                            children: [
                              Icon(Icons.location_on, size: 16, color: Colors.green),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  startSnapshot.data ?? 'Loading start location...',
                                  style: TextStyle(color: Theme.of(context).primaryColor),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 10),
                          Row(
                            children: [
                              Icon(Icons.location_on, size: 16, color: Colors.red),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  endSnapshot.data ?? 'Loading end location...',
                                  style: TextStyle(color: Theme.of(context).primaryColor),
                                ),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: true,
      top: true,
      child: Scaffold(
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          leading: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.7),
                shape: BoxShape.circle,
              ),
              padding: EdgeInsets.all(8),
              child: Icon(
                Icons.arrow_back,
                color: Colors.white,
                size: 24,
              ),
            ),
          ),
          title: Text("Brief Map View"),
        ),
        body: Stack(
          children: [
            // Map view
            Positioned.fill(
              child: _buildMapView(),
            ),

            DraggableScrollableSheet(
              controller: _draggableController,
              initialChildSize: 0.3,
              minChildSize: 0.2,
              maxChildSize: 0.7,
              snap: true,
              snapSizes: [0.4, 0.7],
              builder: (context, scrollController) {
                return _buildRunDetails();
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _draggableController.dispose();
    _sheetSizeNotifier.dispose();
    super.dispose();
  }
}