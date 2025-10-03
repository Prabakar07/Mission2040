import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:geolocator/geolocator.dart' as geo;
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:intl/intl.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as MapBox;
import 'package:permission_handler/permission_handler.dart';
import 'package:slide_to_act/slide_to_act.dart';
import 'package:battery_plus/battery_plus.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import '../../Services/Services.dart';
import '../CompletedScreen/CompletedScreen.dart';

// Foreground task handler for background tracking
class MapChallengeTaskHandler extends TaskHandler {
  StreamSubscription<geo.Position>? _positionStream;
  List<geo.Position> _geoRoute = [];
  double _totalDistance = 0.0;
  double _maxSpeed = 0.0;
  DateTime? _startTime;
  SendPort? _sendPort;

  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    _startTime = DateTime.now();
    _startTracking();
  }

  @override
  Future<void> onEvent(DateTime timestamp) async {
    final data = {
      'distance': _totalDistance,
      'maxSpeed': _maxSpeed,
    };
    _sendPort?.send(jsonEncode(data));
  }

  @override
  void onRepeatEvent(DateTime timestamp) {}

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {
    await _positionStream?.cancel();
    final data = {
      'distance': _totalDistance,
      'maxSpeed': _maxSpeed,
      'route': _geoRoute.map((p) => p.toJson()).toList(),
      'startTime': _startTime?.toIso8601String(),
    };
    _sendPort?.send(jsonEncode(data));
  }

  void _startTracking() {
    _positionStream = geo.Geolocator.getPositionStream(
      locationSettings: geo.LocationSettings(
        accuracy: geo.LocationAccuracy.bestForNavigation,
        distanceFilter: 10,
      ),
    ).listen((position) {
      if (_geoRoute.isNotEmpty) {
        final last = _geoRoute.last;
        final distance = geo.Geolocator.distanceBetween(
          last.latitude,
          last.longitude,
          position.latitude,
          position.longitude,
        );

        if (distance > 100 || position.accuracy > 25) return;

        _totalDistance += distance;
        if (position.speed > _maxSpeed) _maxSpeed = position.speed;
      }
      _geoRoute.add(position);
    });
  }
}

class MapPerformPage extends StatefulWidget {
  final String name;
  final String top;
  final String challengeName;
  final String categoryId;
  final String? previousBest;

  const MapPerformPage({
    super.key,
    required this.name,
    required this.top,
    required this.challengeName,
    required this.categoryId,
    this.previousBest,
  });

  @override
  State<MapPerformPage> createState() => _MapPerformPageState();
}

class _MapPerformPageState extends State<MapPerformPage>
    with WidgetsBindingObserver {
  MapBox.MapboxMap? _mapboxMap;
  MapBox.PolylineAnnotationManager? _polylineManager;
  bool _tracking = false;
  List<geo.Position> _geoRoute = [];
  List<MapBox.Position> _mapboxRoute = [];
  StreamSubscription<geo.Position>? _positionStream;

  // Tracking metrics
  Stopwatch _stopwatch = Stopwatch();
  Timer? _timer;
  double _totalDistance = 0.0;
  double _currentSpeed = 0.0;
  double _maxSpeed = 0.0;
  DateTime? _startTime;
  DateTime? _endTime;

  // Elevation tracking
  double _currentElevation = 0.0;
  double _minElevation = double.infinity;
  double _maxElevation = double.negativeInfinity;
  double _elevationGain = 0.0;
  double _elevationLoss = 0.0;

  // UI State
  bool _isFinished = false;
  bool isSaving = false;
  bool _isPaused = false;
  double currentLat = 0.0;
  double currentLong = 0.0;
  bool _locationLoaded = false;
  String mapScreenshot = "";
  final GlobalKey mapKey = GlobalKey();
  String? _lastSavedTempId;

  // Battery monitoring
  Battery _battery = Battery();
  int _batteryLevel = 100;
  bool _isInBackground = false;
  bool _backgroundTrackingActive = false;
  SendPort? _sendPort;
  bool _highAccuracyEnabled = true;
  bool _isLoading = false;

  // Map controls
  bool _is3DMode = false;
  double _currentPitch = 0.0;
  List<MapStyle> _mapStyles = [
    MapStyle(name: 'Street', styleUri: 'mapbox://styles/mapbox/streets-v12'),
    MapStyle(
        name: 'Satellite', styleUri: 'mapbox://styles/mapbox/satellite-v9'),
    MapStyle(name: 'Dark', styleUri: 'mapbox://styles/mapbox/dark-v11'),
    MapStyle(name: 'Light', styleUri: 'mapbox://styles/mapbox/light-v11'),
  ];
  MapStyle _selectedMapStyle =
  MapStyle(name: 'Dark', styleUri: 'mapbox://styles/mapbox/dark-v11');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initForegroundTask();
    _requestPermissions();
    _getCurrentLocation();
    _monitorBattery();
  }

  void _initForegroundTask() {
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'map_challenge_channel',
        channelName: 'Map Challenge Tracker',
        channelDescription: 'Tracks your map challenge in background',
        channelImportance: NotificationChannelImportance.LOW,
        priority: NotificationPriority.LOW,
      ),
      iosNotificationOptions: const IOSNotificationOptions(
        showNotification: true,
        playSound: false,
      ),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.repeat(1000),
        autoRunOnBoot: true,
        allowWakeLock: true,
        allowWifiLock: true,
      ),
    );
  }

  Future<void> _monitorBattery() async {
    _batteryLevel = await _battery.batteryLevel;
    _battery.onBatteryStateChanged.listen((BatteryState state) {
      if (state == BatteryState.discharging) {
        _battery.batteryLevel.then((level) {
          setState(() => _batteryLevel = level);
          _adjustTrackingBasedOnBattery();
        });
      }
    });
  }

  void _adjustTrackingBasedOnBattery() {
    setState(() {
      _highAccuracyEnabled = _batteryLevel > 20;
      if (_tracking) {
        _positionStream?.cancel();
        _startPositionStream();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _isInBackground = true;
      if (_tracking && !_backgroundTrackingActive) {
        _startBackgroundService();
      }
    } else if (state == AppLifecycleState.resumed) {
      _isInBackground = false;
      if (_backgroundTrackingActive) {
        _stopBackgroundService();
      }
    }
  }

  Future<void> _startBackgroundService() async {
    if (!await FlutterForegroundTask.isRunningService) {
      final receivePort = FlutterForegroundTask.receivePort;

      final success = await FlutterForegroundTask.startService(
        notificationTitle: 'Map Challenge Active',
        notificationText: 'Tracking your challenge route',
        callback: () => MapChallengeTaskHandler(),
      );

      if (success == true && receivePort != null) {
        receivePort.listen((message) {
          if (message is String) {
            try {
              final data = jsonDecode(message);
              setState(() {
                _totalDistance = data['distance'] ?? _totalDistance;
                _maxSpeed = data['maxSpeed'] ?? _maxSpeed;

                if (data['route'] != null) {
                  _geoRoute = (data['route'] as List)
                      .map((e) => geo.Position.fromMap(e))
                      .toList();
                  _mapboxRoute = _geoRoute
                      .map((p) => MapBox.Position(p.longitude, p.latitude))
                      .toList();
                }
              });
            } catch (e) {
              print('Error parsing background data: $e');
            }
          } else if (message is SendPort) {
            _sendPort = message;
          }
        });
        setState(() => _backgroundTrackingActive = true);
      }
    }
  }

  Future<void> _stopBackgroundService() async {
    await FlutterForegroundTask.stopService();
    setState(() => _backgroundTrackingActive = false);
    if (_sendPort != null) {
      _sendPort!.send(jsonEncode({
        'action': 'stop',
      }));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _positionStream?.cancel();
    _timer?.cancel();
    if (_backgroundTrackingActive) {
      _stopBackgroundService();
    }
    super.dispose();
  }

  Future<void> _requestPermissions() async {
    await Permission.location.request();
    await Permission.locationAlways.request();
    await geo.Geolocator.requestPermission();
    if (await geo.Geolocator.isLocationServiceEnabled()) {
      _getCurrentLocation();
    }

    if (Platform.isAndroid) {
      final status = await Permission.ignoreBatteryOptimizations.status;
      if (!status.isGranted) {
        await Permission.ignoreBatteryOptimizations.request();
      }
    }
  }

  void _getCurrentLocation() async {
    try {
      final position = await geo.Geolocator.getCurrentPosition(
          desiredAccuracy: geo.LocationAccuracy.best);
      setState(() {
        currentLat = position.latitude;
        currentLong = position.longitude;
        _locationLoaded = true;
      });
      _flyToCurrentLocation();
    } catch (e) {
      print("Error getting location: $e");
    }
  }

  Future<void> _startTracking() async {
    if (!await Permission.location.isGranted) {
      await _requestPermissions();
      if (!await Permission.location.isGranted) return;
    }

    setState(() {
      _tracking = true;
      _isPaused = false;
      _isFinished = false;
      _totalDistance = 0.0;
      _currentSpeed = 0.0;
      _maxSpeed = 0.0;
      _currentElevation = 0.0;
      _minElevation = double.infinity;
      _maxElevation = double.negativeInfinity;
      _elevationGain = 0.0;
      _elevationLoss = 0.0;
      _geoRoute.clear();
      _mapboxRoute.clear();
      _stopwatch.reset();
      _stopwatch.start();
      _startTime = DateTime.now();
    });

    _timer = Timer.periodic(Duration(seconds: 1), (_) => setState(() {}));
    _polylineManager =
    await _mapboxMap?.annotations.createPolylineAnnotationManager();

    if (!_backgroundTrackingActive && _isInBackground) {
      await _startBackgroundService();
    }

    _startPositionStream();
  }

  void _startPositionStream() {
    _positionStream = geo.Geolocator.getPositionStream(
      locationSettings: geo.AndroidSettings(
        accuracy: _highAccuracyEnabled
            ? geo.LocationAccuracy.bestForNavigation
            : geo.LocationAccuracy.low,
        distanceFilter: _isInBackground ? 10 : 5,
        intervalDuration: Duration(seconds: _isInBackground ? 2 : 1),
        foregroundNotificationConfig: geo.ForegroundNotificationConfig(
          notificationTitle: 'Tracking your challenge',
          notificationText: _isInBackground
              ? 'Running in background'
              : 'Tracking in progress',
          enableWakeLock: true,
          notificationIcon: geo.AndroidResource(
            name: 'ic_launcher',
            defType: 'mipmap',
          ),
        ),
      ),
    ).listen(_handlePositionUpdate);
  }

  void _handlePositionUpdate(geo.Position position) async {
    if (!_isValidPosition(position)) return;

    _geoRoute.add(position);
    await _updateElevationData(position.altitude);

    final mapboxPosition =
    MapBox.Position(position.longitude, position.latitude);
    _mapboxRoute.add(mapboxPosition);

    if (_geoRoute.length > 1) {
      final last = _geoRoute[_geoRoute.length - 2];
      final segmentDistance = geo.Geolocator.distanceBetween(
        last.latitude,
        last.longitude,
        position.latitude,
        position.longitude,
      );
      _totalDistance += segmentDistance;

      if (position.speed != null && position.speed > 0) {
        _currentSpeed = position.speed;
        if (_currentSpeed > _maxSpeed) _maxSpeed = _currentSpeed;
      } else {
        final timeDiff = position.timestamp
            ?.difference(last.timestamp ?? DateTime.now())
            ?.inSeconds ??
            1;
        _currentSpeed = segmentDistance / timeDiff;
      }

      if (_geoRoute.length % 5 == 0 && !_isInBackground) {
        await _updatePolyline();
      }
    }

    if (!_isInBackground) {
      await _mapboxMap?.easeTo(
        MapBox.CameraOptions(
          center: MapBox.Point(coordinates: mapboxPosition),
          zoom: 16.0,
          bearing: position.heading ?? 0,
          pitch: _currentPitch,
        ),
        MapBox.MapAnimationOptions(duration: 1000, startDelay: 0),
      );
    }

    if (_isInBackground && _sendPort != null) {
      _sendPort!.send(jsonEncode({
        'position': position.toJson(),
        'distance': _totalDistance,
        'maxSpeed': _maxSpeed,
      }));
    }

    setState(() {});
  }

  Future<void> _updateElevationData(double newElevation) async {
    if (_geoRoute.isEmpty) {
      setState(() {
        _currentElevation = newElevation;
        _minElevation = newElevation;
        _maxElevation = newElevation;
      });
      return;
    }

    final double previousElevation = _currentElevation;
    final double elevationChange = newElevation - previousElevation;

    setState(() {
      _currentElevation = newElevation;
      if (newElevation > _maxElevation) _maxElevation = newElevation;
      if (newElevation < _minElevation) _minElevation = newElevation;

      if (elevationChange > 0) {
        _elevationGain += elevationChange;
      } else {
        _elevationLoss += elevationChange.abs();
      }
    });
  }

  bool _isValidPosition(geo.Position newPosition) {
    if (_geoRoute.isEmpty) return true;

    final lastPosition = _geoRoute.last;
    final distance = geo.Geolocator.distanceBetween(
      lastPosition.latitude,
      lastPosition.longitude,
      newPosition.latitude,
      newPosition.longitude,
    );

    if (distance > 100) return false;
    if (newPosition.accuracy > 25) return false;

    return true;
  }

  Future<void> _updatePolyline() async {
    if (_polylineManager == null || _mapboxRoute.isEmpty) return;

    await _polylineManager?.deleteAll();
    await _polylineManager?.create(
      MapBox.PolylineAnnotationOptions(
        geometry: MapBox.LineString(coordinates: _mapboxRoute),
        lineColor: Colors.green.value,
        lineWidth: 5.0,
      ),
    );
  }

  // Future<void> _saveChallenge() async {
  //   final FoodController controller = Get.find();
  //   final String tempId = DateTime.now().millisecondsSinceEpoch.toString();
  //   _lastSavedTempId = tempId;
  //   _endTime = DateTime.now();
  //
  //   try {
  //     final result = await Services.createMapChallenge(
  //       challengeCategoryId: widget.categoryId,
  //       childId: controller.childId.value,
  //       distance: _totalDistance,
  //       startTime: _startTime?.toIso8601String(),
  //       endTime: _endTime?.toIso8601String(),
  //       mappingPoint: _geoRoute
  //           .map((p) => {
  //                 'lat': p.latitude,
  //                 'lon': p.longitude,
  //                 'time': p.timestamp?.toIso8601String(),
  //                 'speed': p.speed,
  //                 'altitude': p.altitude,
  //               })
  //           .toList(),
  //     );
  //
  //     print('Challenge saved successfully: $result');
  //   } catch (e) {
  //     print("Error saving challenge: $e");
  //     rethrow;
  //   }
  // }

  Future<Uint8List?> captureMap(GlobalKey mapKey) async {
    try {
      RenderRepaintBoundary boundary =
      mapKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
      ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      ByteData? byteData =
      await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } catch (e) {
      print('Error capturing map: $e');
      return null;
    }
  }

  Future<void> picFormData() async {
    try {
      final Uint8List? mapImage = await captureMap(mapKey);

      if (mapImage != null) {
        var url = Uri.parse('${Services.baseURL}running/imageupload');
        var request = http.MultipartRequest('POST', url);

        var multipartFile = http.MultipartFile.fromBytes(
          'image',
          mapImage,
          filename: 'screenshot.png',
          contentType: MediaType('image', 'png'),
        );

        request.files.add(multipartFile);

        var response = await request.send();

        if (response.statusCode == 200) {
          var responseBody = await response.stream.bytesToString();
          print('Response Body: $responseBody');

          var jsonResponse = jsonDecode(responseBody);
          if (jsonResponse != null && jsonResponse['ImageUploaded'] != null) {
            var imageUrl = jsonResponse['ImageUploaded'];
            setState(() {
              mapScreenshot = imageUrl;
            });
            print('Uploaded Image URL: $imageUrl');
          } else {
            print('Error: Missing "ImageUploaded" in response');
          }
        } else {
          print('Upload failed with status: ${response.statusCode}');
        }
      } else {
        print('Screenshot capture returned null');
      }
    } catch (e) {
      print('Exception during upload: $e');
    }
  }

  Future<void> _finishTracking() async {

    final String tempId = DateTime.now().millisecondsSinceEpoch.toString();
    _lastSavedTempId = tempId;
    _endTime = DateTime.now();

    if (_backgroundTrackingActive) {
      await _stopBackgroundService();
    }

    setState(() => isSaving = true);
    _stopwatch.stop();
    _positionStream?.cancel();
    await captureMap(mapKey);
    await picFormData();
    // await _saveChallenge();

    setState(() {
      isSaving = false;
      _tracking = false;
      _isFinished = true;
    });
  }

  void _resetTracking() {
    _stopwatch.reset();
    _positionStream?.cancel();
    _timer?.cancel();
    setState(() {
      _tracking = false;
      _isPaused = false;
      _isFinished = false;
      _totalDistance = 0.0;
      _currentSpeed = 0.0;
      _maxSpeed = 0.0;
      _currentElevation = 0.0;
      _minElevation = double.infinity;
      _maxElevation = double.negativeInfinity;
      _elevationGain = 0.0;
      _elevationLoss = 0.0;
      _geoRoute.clear();
      _mapboxRoute.clear();
      _startTime = null;
    });
    _polylineManager?.deleteAll();
  }

  String get _formattedDuration {
    final duration = _stopwatch.elapsed;
    final hours = duration.inHours.toString().padLeft(2, '0');
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return "$hours:$minutes:$seconds";
  }

  String get _formattedDistance {
    if (_totalDistance < 1000) {
      return "${_totalDistance.toStringAsFixed(0)} m";
    } else {
      return "${(_totalDistance / 1000).toStringAsFixed(2)} km";
    }
  }

  void _flyToCurrentLocation() {
    if (currentLat == 0.0 && currentLong == 0.0) return;

    _mapboxMap?.flyTo(
      MapBox.CameraOptions(
        center: MapBox.Point(
          coordinates: MapBox.Position(currentLong, currentLat),
        ),
        zoom: 16.0,
        bearing: 0,
        pitch: _currentPitch,
      ),
      MapBox.MapAnimationOptions(duration: 1000, startDelay: 0),
    );
  }

  void _toggle3DView() {
    setState(() {
      _is3DMode = !_is3DMode;
      _currentPitch = _is3DMode ? 60.0 : 0.0;
    });

    _mapboxMap?.easeTo(
      MapBox.CameraOptions(
        pitch: _currentPitch,
      ),
      MapBox.MapAnimationOptions(duration: 500, startDelay: 0),
    );
  }

  void _showMapStylesBottomSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: 200,
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Map Styles',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            SizedBox(height: 16),
            Expanded(
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _mapStyles.length,
                itemBuilder: (context, index) {
                  final style = _mapStyles[index];
                  return GestureDetector(
                    onTap: () {
                      _changeMapStyle(style.styleUri);
                      Navigator.pop(context);
                    },
                    child: Container(
                      width: 120,
                      margin: EdgeInsets.only(right: 16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _selectedMapStyle.styleUri == style.styleUri
                              ? Colors.green
                              : Colors.grey.shade300,
                          width: 2,
                        ),
                      ),
                      child: Column(
                        children: [
                          Container(
                            height: 80,
                            decoration: BoxDecoration(
                              color: Colors.grey,
                              borderRadius: BorderRadius.vertical(
                                  top: Radius.circular(10)),
                            ),
                            child: Center(
                              child: Text(
                                style.name.substring(0, 1),
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 32,
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(style.name, style: TextStyle(fontSize: 14)),
                          SizedBox(height: 8),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _changeMapStyle(String styleUri) {
    setState(() {
      _selectedMapStyle =
          _mapStyles.firstWhere((style) => style.styleUri == styleUri);
    });
    _mapboxMap?.loadStyleURI(styleUri);
  }

  Widget _buildMapControlButton(IconData icon, VoidCallback onTap) {
    return CircleAvatar(
      backgroundColor: Colors.black87,
      child: IconButton(
        icon: Icon(icon, color: Colors.white, size: 20),
        onPressed: onTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: true,
      top: true,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            "${widget.name} Challenge",
            style: TextStyle(color: Colors.white),
          ),
          centerTitle: true,
          backgroundColor: Colors.black,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          actions: [
            Padding(
              padding: EdgeInsets.only(right: 12),
              child: Row(
                children: [
                  Icon(Icons.battery_std,
                      color: _batteryLevel < 20 ? Colors.red : Colors.white),
                  Text('$_batteryLevel%', style: TextStyle(color: Colors.white)),
                ],
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              flex: 3,
              child: RepaintBoundary(
                key: mapKey,
                child: Stack(
                  children: [
                    MapBox.MapWidget(
                      key: ValueKey("mapWidget_${_selectedMapStyle.styleUri}"),
                      cameraOptions: MapBox.CameraOptions(
                        center: MapBox.Point(
                          coordinates: MapBox.Position(
                            _locationLoaded ? currentLong : 0.0,
                            _locationLoaded ? currentLat : 0.0,
                          ),
                        ),
                        zoom: 16.0,
                        pitch: _currentPitch,
                      ),
                      styleUri: _selectedMapStyle.styleUri,
                      onMapCreated: (controller) async {
                        _mapboxMap = controller;
                        await _mapboxMap?.location.updateSettings(
                          MapBox.LocationComponentSettings(
                            enabled: true,
                            pulsingEnabled: true,
                            pulsingColor: Colors.blue.value,
                            showAccuracyRing: true,
                            accuracyRingColor: Colors.blue.withOpacity(0.5).value,
                            accuracyRingBorderColor: Colors.blueAccent.value,
                            puckBearingEnabled: true,
                          ),
                        );
                        if (_locationLoaded) {
                          _flyToCurrentLocation();
                        }
                      },
                    ),
                    Positioned(
                      right: 10,
                      bottom: 10,
                      child: Column(
                        children: [
                          _buildMapControlButton(
                              Icons.layers, _showMapStylesBottomSheet),
                          SizedBox(height: 10),
                          _buildMapControlButton(
                              _is3DMode
                                  ? Icons.threed_rotation
                                  : Icons.threed_rotation_outlined,
                              _toggle3DView),
                          SizedBox(height: 10),
                          _buildMapControlButton(
                              Icons.my_location, _flyToCurrentLocation),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              height: 250,
              color: Colors.black87,
              padding: EdgeInsets.all(16),
              child: isSaving
                  ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text(
                      'Saving Challenge...',
                      style: TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              )
                  : _tracking
                  ? Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        children: [
                          Text("TIME",
                              style: TextStyle(
                                  color: Colors.white, fontSize: 14)),
                          Text(
                            _formattedDuration,
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      Column(
                        children: [
                          Text("DISTANCE",
                              style: TextStyle(
                                  color: Colors.white, fontSize: 14)),
                          Text(
                            _formattedDistance,
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      Column(
                        children: [
                          Text("SPEED",
                              style: TextStyle(
                                  color: Colors.white, fontSize: 14)),
                          Text(
                            "${_currentSpeed.toStringAsFixed(1)} m/s",
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("ELEVATION",
                                style: TextStyle(
                                    color: Colors.white, fontSize: 14)),
                            Text(
                              "${_currentElevation.toStringAsFixed(1)} m",
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold),
                            ),
                            Row(
                              mainAxisAlignment:
                              MainAxisAlignment.spaceEvenly,
                              children: [
                                Column(
                                  children: [
                                    Icon(Icons.arrow_upward,
                                        color: Colors.green, size: 20),
                                    Text(
                                      "+${_elevationGain.toStringAsFixed(1)}m",
                                      style: TextStyle(
                                          color: Colors.green,
                                          fontSize: 12),
                                    ),
                                  ],
                                ),
                                Column(
                                  children: [
                                    Icon(Icons.arrow_downward,
                                        color: Colors.red, size: 20),
                                    Text(
                                      "-${_elevationLoss.toStringAsFixed(1)}m",
                                      style: TextStyle(
                                          color: Colors.red,
                                          fontSize: 12),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      ElevatedButton(
                        onPressed: _resetTracking,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          padding: EdgeInsets.symmetric(
                              horizontal: 20, vertical: 12),
                        ),
                        child: Text("RESET",
                            style: TextStyle(color: Colors.white)),
                      ),
                      ElevatedButton(
                        onPressed: _finishTracking,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          padding: EdgeInsets.symmetric(
                              horizontal: 20, vertical: 12),
                        ),
                        child: Text("FINISH",
                            style: TextStyle(color: Colors.white)),
                      ),
                    ],
                  ),
                ],
              )
                  : _isFinished
                  ? Column(
                children: [
                  Text(
                    "Challenge Completed!",
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 10),
                  Text(
                    "Distance: $_formattedDistance",
                    style: TextStyle(color: Colors.white),
                  ),
                  Text(
                    "Time: $_formattedDuration",
                    style: TextStyle(color: Colors.white),
                  ),
                  SizedBox(height: 16),
                  SlideAction(
                    text: "Swipe to Save Challenge",
                    textStyle: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                    outerColor: Colors.green,
                    innerColor: Colors.white,
                    sliderButtonIcon: Icon(
                      Icons.double_arrow_rounded,
                      color: Colors.green,
                    ),
                    onSubmit: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              CustomizedChallengeCompletedPage(
                                name: widget.name,
                                current:
                                _totalDistance.toStringAsFixed(2),
                                previousBest: widget.top,
                                challengeType: 'map',
                                categoryId: widget.categoryId,
                                temp_id: _lastSavedTempId ?? "",
                                date: _startTime
                                    ?.toIso8601String()
                                    ?.split('T')[0] ??
                                    "",
                                startTime: _startTime != null
                                    ? DateFormat('HH:mm:ss')
                                    .format(_startTime!)
                                    : "",
                                endTime: _endTime != null
                                    ? DateFormat('HH:mm:ss')
                                    .format(_endTime!)
                                    : "",
                                socialMediaLink: "",
                                image: mapScreenshot,
                                map: _geoRoute
                                    .map((p) => {
                                  'lat': p.latitude,
                                  'lon': p.longitude,
                                  'time': p.timestamp
                                      ?.toIso8601String(),
                                  'speed': p.speed,
                                  'altitude': p.altitude,
                                })
                                    .toList(),
                              ),
                        ),
                      );
                    },
                  ),
                ],
              )
                  : Center(
                child: ElevatedButton(
                  onPressed: _startTracking,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    padding: EdgeInsets.symmetric(
                        horizontal: 32, vertical: 16),
                  ),
                  child: Text(
                    "START CHALLENGE",
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}

class MapStyle {
  final String name;
  final String styleUri;

  MapStyle({required this.name, required this.styleUri});
}

extension PositionSerialization on geo.Position {
  Map<String, dynamic> toJson() {
    return {
      'latitude': latitude,
      'longitude': longitude,
      'timestamp': timestamp?.toIso8601String(),
      'accuracy': accuracy,
      'altitude': altitude,
      'heading': heading,
      'speed': speed,
      'speedAccuracy': speedAccuracy,
    };
  }

  static geo.Position fromMap(Map<String, dynamic> map) {
    return geo.Position(
      latitude: map['latitude'],
      longitude: map['longitude'],
      timestamp: map['timestamp'] != null
          ? DateTime.parse(map['timestamp'])
          : DateTime.now(),
      accuracy: map['accuracy'] ?? 0,
      altitude: map['altitude'] ?? 0,
      heading: map['heading'] ?? 0,
      speed: map['speed'] ?? 0,
      speedAccuracy: map['speedAccuracy'] ?? 0,
      altitudeAccuracy: map['altitudeAccuracy'] ?? 0.0,
      headingAccuracy: map['headingAccuracy'] ?? 0.0,
    );
  }
}