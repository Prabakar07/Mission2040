import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dietplanner/Challenges/CompletedScreen.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart' as geo;
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:intl/intl.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as MapBox;
import 'package:path_provider/path_provider.dart';
import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';
import 'package:slide_to_act/slide_to_act.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:battery_plus/battery_plus.dart';
import 'package:fl_chart/fl_chart.dart';

import '../Services/Services.dart';
import 'HistoryPage.dart';

@pragma('vm:entry-point')
void startRunningTaskCallback() {
  FlutterForegroundTask.setTaskHandler(RunningTaskHandler());
}

// Foreground task handler
class RunningTaskHandler extends TaskHandler {
  StreamSubscription<geo.Position>? _positionStream;
  List<geo.Position> _geoRoute = [];
  double _totalDistance = 0.0;
  double _maxSpeed = 0.0;
  DateTime? _startTime;
  SendPort? _sendPort;
  bool _isPaused = false;
  final Battery _battery = Battery();

  // RunningTaskHandler({StreamSubscription<geo.Position>? positionStream}) {
  //   _positionStream = positionStream;
  // }
  RunningTaskHandler();

  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    _startTime = DateTime.now();
    // _sendPort = starter.sendPort;
    if (_positionStream == null) {
      _startTracking();
    } else {
      _positionStream!.resume();
    }
    _monitorBattery();
  }

  Future<void> _monitorBattery() async {
    _battery.onBatteryStateChanged.listen((BatteryState state) async {
      if (state == BatteryState.discharging) {
        final batteryLevel = await _battery.batteryLevel;
        if (batteryLevel < 20 && _positionStream != null) {
          _positionStream!.cancel();
          _startTracking(lowAccuracy: true);
        }
      }
    });
  }

  @override
  Future<void> onEvent(DateTime timestamp) async {
    if (!_isPaused) {
      final data = {
        'distance': _totalDistance,
        'maxSpeed': _maxSpeed,
        'isPaused': _isPaused,
        'route': _geoRoute.map((p) => p.toJson()).toList(),
      };
      _sendPort?.send(jsonEncode(data));
      await _persistData();
    }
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
    await _persistData();
  }

  void _startTracking({bool lowAccuracy = false}) {
    _positionStream = geo.Geolocator.getPositionStream(
      locationSettings: geo.LocationSettings(
        accuracy: lowAccuracy ? geo.LocationAccuracy.high : geo.LocationAccuracy.bestForNavigation,
        distanceFilter: 2,
      ),
    ).listen((position) {
      if (_isPaused) return;
      if (_geoRoute.isNotEmpty) {
        final last = _geoRoute.last;
        final distance = geo.Geolocator.distanceBetween(
          last.latitude,
          last.longitude,
          position.latitude,
          position.longitude,
        );

        if (distance > 100 || position.accuracy > 10) return;

        _totalDistance += distance;
        if (position.speed > _maxSpeed) _maxSpeed = position.speed;
      }
      _geoRoute.add(position);
    }, onError: (e) {
      _sendPort?.send(jsonEncode({'error': e.toString()}));
    });
  }

  Future<void> _persistData() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/background_run.json');
      await file.writeAsString(jsonEncode({
        'distance': _totalDistance,
        'maxSpeed': _maxSpeed,
        'route': _geoRoute.map((p) => p.toJson()).toList(),
        'startTime': _startTime?.toIso8601String(),
      }));
    } catch (e) {
      _sendPort?.send(jsonEncode({'error': 'Failed to persist data: $e'}));
    }
  }

  void pauseTracking() {
    _isPaused = true;
    _positionStream?.pause();
  }

  void resumeTracking() {
    _isPaused = false;
    _positionStream?.resume();
  }
}

class RunningTrackerScreen extends StatefulWidget {
  const RunningTrackerScreen({super.key});

  @override
  State createState() => _RunningTrackerScreenState();
}

class _RunningTrackerScreenState extends State<RunningTrackerScreen> with WidgetsBindingObserver {
  String? _lastSavedTempId;
  MapBox.MapboxMap? _mapboxMap;
  MapBox.PolylineAnnotationManager? _polylineManager;
  bool _tracking = false;
  List<geo.Position> _geoRoute = [];
  List<MapBox.Position> _mapboxRoute = [];
  StreamSubscription<geo.Position>? _positionStream;

  // Core metrics
  Stopwatch _stopwatch = Stopwatch();
  Timer? _timer;
  double _totalDistance = 0.0;
  double _currentSpeed = 0.0;
  double _maxSpeed = 0.0;
  int _steps = 0;
  late Stream<StepCount> _stepCountStream;
  late StreamSubscription<StepCount> _stepCountSubscription;

  // Elevation tracking
  double _currentElevation = 0.0;
  double _minElevation = double.infinity;
  double _maxElevation = double.negativeInfinity;
  double _elevationGain = 0.0;
  double _elevationLoss = 0.0;

  // UI State
  String? _countdownText;
  bool _showCountdown = false;
  bool _isFinished = false;
  bool isSaving = false;
  bool _isPaused = false;
  double currentLat = 0.0;
  double currentLong = 0.0;
  bool _locationLoaded = false;
  ScreenshotController _screenshotController = ScreenshotController();
  Uint8List? _startMarkerImage;
  Uint8List? _movingMarkerImage;
  Uint8List? _endMarkerImage;
  bool _supportsSteps = false;
  DateTime? _startTime;
  DateTime? _endTime;

  // Marker Management
  MapBox.PointAnnotationManager? _pointAnnotationManager;
  MapBox.PointAnnotation? _startMarker;
  MapBox.PointAnnotation? _movingMarker;
  MapBox.PointAnnotation? _endMarker;
  bool _highAccuracyEnabled = true;

  MapBox.Position? _startPosition;
  MapBox.Position? _endPosition;

  // UI Constants
  final Color _primaryColor = Colors.green;
  final Color _primaryColor1 = Colors.green;
  final Color _secondaryColor = Color(0xFF1A1A1A);

  // Map styles
  bool _showMapStyles = false;
  bool _is3DMode = false;
  double _currentPitch = 37.0;

  List<MapStyle> _mapStyles = [
    MapStyle(name: 'Street', styleUri: 'mapbox://styles/mapbox/streets-v12'),
    MapStyle(name: 'Satellite', styleUri: 'mapbox://styles/mapbox/satellite-v9'),
    MapStyle(name: 'Dark', styleUri: 'mapbox://styles/mapbox/dark-v11'),
    MapStyle(name: 'Light', styleUri: 'mapbox://styles/mapbox/light-v11'),
    MapStyle(name: 'Outdoors', styleUri: 'mapbox://styles/mapbox/outdoors-v12'),
  ];

  MapStyle _selectedMapStyle = MapStyle(name: 'Dark', styleUri: 'mapbox://styles/mapbox/dark-v11');

  bool isGPSEnabled = false;
  String mapScreenshot = "";
  final GlobalKey mapKey = GlobalKey();

  // Background tracking
  Battery _battery = Battery();
  int _batteryLevel = 100;
  bool _isInBackground = false;
  bool _backgroundTrackingActive = false;
  SendPort? _sendPort;
  Map<String, dynamic>? _backgroundTrackingData;
  DateTime? _lastPolylineUpdate;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initForegroundTask();
    _checkAndRequestPermissions();
    _loadMarkerImages();
    _checkStepSupport();
    _initStepCounter();
    _monitorBattery();
    _checkInterruptedSession();
  }

  void _initForegroundTask() {
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'running_tracker_channel',
        channelName: 'Running Tracker',
        channelDescription: 'Tracks your running route in background',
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
    setState(() {
      _isInBackground = state == AppLifecycleState.paused;
    });
    if (_isInBackground && _tracking && !_backgroundTrackingActive && !_isPaused) {
      print('App paused: Starting background service');
      _startBackgroundService();
    } else if (state == AppLifecycleState.resumed && _backgroundTrackingActive) {
      print('App resumed: Stopping background service');
      _stopBackgroundService();
      if (_mapboxRoute.isNotEmpty && mounted) {
        _updatePolyline();
        if (_startPosition != null && _tracking) {
          _initStartMarker1(_startPosition!);
        }
        if (_isFinished && _endPosition != null) {
          _createEndMarker(_endPosition!);
        }
        _focusOnLatestPosition();
      }
    }
  }

  Future<void> _focusOnLatestPosition() async {
    if (_mapboxMap == null || !_locationLoaded) return;

    try {
      bool isStyleLoaded = await _mapboxMap!.style.isStyleLoaded();
      int attempts = 0;
      while (!isStyleLoaded && attempts < 5) {
        print('Map style not loaded for focusing, retrying... (Attempt ${attempts + 1})');
        await Future.delayed(Duration(milliseconds: 500));
        isStyleLoaded = await _mapboxMap!.style.isStyleLoaded();
        attempts++;
      }

      if (!isStyleLoaded) {
        print('Failed to load map style for focusing');
        return;
      }

      MapBox.Position targetPosition;
      double bearing = 0.0;
      if (_geoRoute.isNotEmpty) {
        final latestPosition = _geoRoute.last;
        targetPosition = MapBox.Position(latestPosition.longitude, latestPosition.latitude);
        bearing = latestPosition.heading ?? 0.0;
      } else if (currentLat != 0.0 && currentLong != 0.0) {
        targetPosition = MapBox.Position(currentLong, currentLat);
      } else {
        print('No valid position to focus on');
        return;
      }

      await _mapboxMap!.easeTo(
        MapBox.CameraOptions(
          center: MapBox.Point(coordinates: targetPosition),
          zoom: 19.0,
          bearing: bearing,
          pitch: _currentPitch,
        ),
        MapBox.MapAnimationOptions(duration: 1000),
      );
      print('Map focused on position: ${targetPosition.lat}, ${targetPosition.lng}');
    } catch (e) {
      print('Error focusing map on latest position: $e');
    }
  }

  Future<void> _startBackgroundService() async {
    if (!await FlutterForegroundTask.isRunningService) {
      final receivePort = FlutterForegroundTask.receivePort;
      final success = await FlutterForegroundTask.startService(
        notificationTitle: 'Run Tracking Active',
        notificationText: 'Tracking your running route',
        // callback: () => RunningTaskHandler(positionStream: _positionStream),
        callback: startRunningTaskCallback,  // Fixed: Use top-level function
      );

      if (success ==true && receivePort != null) {
        receivePort.listen((message) {
          if (message is String) {
            try {
              final data = jsonDecode(message);
              if (data['error'] != null) {
                print('Background error: ${data['error']}');
                // ScaffoldMessenger.of(context).showSnackBar(
                //   SnackBar(content: Text('Background tracking error: ${data['error']}')),
                // );
              } else {
                setState(() {
                  _backgroundTrackingData = data;
                  _totalDistance = data['distance'] ?? _totalDistance;
                  _maxSpeed = data['maxSpeed'] ?? _maxSpeed;
                  _isPaused = data['isPaused'] ?? _isPaused;
                  if (data['route'] != null) {
                    _geoRoute = (data['route'] as List).map((e) => geo.Position.fromMap(e)).toList();
                    _mapboxRoute = _geoRoute.map((p) => MapBox.Position(p.longitude, p.latitude)).toList();
                  }
                });
                if (_mapboxRoute.isNotEmpty && !_isInBackground) {
                  _updatePolyline();
                }
              }
            } catch (e) {
              print('Error parsing background data: $e');
            }
          } else if (message is SendPort) {
            _sendPort = message;
          }
        });
        setState(() => _backgroundTrackingActive = true);
      } else {
        // ScaffoldMessenger.of(context).showSnackBar(
        //   SnackBar(content: Text('Failed to start background tracking')),
        // );
      }
    }
  }

  Future<void> _stopBackgroundService() async {
    if (await FlutterForegroundTask.isRunningService) {
      await FlutterForegroundTask.stopService();
      setState(() => _backgroundTrackingActive = false);
      if (_sendPort != null) {
        _sendPort!.send(jsonEncode({'action': 'stop'}));
      }
      await _loadBackgroundData();
    }
  }

  Future<void> _loadBackgroundData() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/background_run.json');
      if (await file.exists()) {
        final data = jsonDecode(await file.readAsString());
        setState(() {
          _totalDistance = data['distance'] ?? _totalDistance;
          _maxSpeed = data['maxSpeed'] ?? _maxSpeed;
          _startTime ??= data['startTime'] != null ? DateTime.parse(data['startTime']) : _startTime;
          if (data['route'] != null) {
            _geoRoute = (data['route'] as List).map((e) => geo.Position.fromMap(e)).toList();
            _mapboxRoute = _geoRoute.map((p) => MapBox.Position(p.longitude, p.latitude)).toList();
          }
        });
        await file.delete();
        if (_mapboxRoute.isNotEmpty) {
          await _updatePolyline();
          if (_startPosition != null) {
            await _initStartMarker1(_startPosition!);
          }
        }
      }
    } catch (e) {
      print('Error loading background data: $e');
    }
  }

  Future<void> _checkInterruptedSession() async {
    await _loadBackgroundData();
    if (_geoRoute.isNotEmpty && !_tracking) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Found an interrupted run session. Resume?'),
          action: SnackBarAction(
            label: 'Resume',
            onPressed: () {
              setState(() {
                _tracking = true;
                _isPaused = false;
                _stopwatch.start();
              });
              _startPositionStream();
              if (_startPosition == null && _geoRoute.isNotEmpty) {
                _startPosition = MapBox.Position(_geoRoute.first.longitude, _geoRoute.first.latitude);
                _initStartMarker1(_startPosition!);
              }
            },
          ),
        ),
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _positionStream?.cancel();
    _timer?.cancel();
    _stepCountSubscription.cancel();
    if (_backgroundTrackingActive) _stopBackgroundService();
    super.dispose();
  }

  Future<bool> _checkAndRequestPermissions() async {

    bool serviceEnabled = await geo.Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please enable location services')),
      );
      return false;
    }

    PermissionStatus status = await Permission.location.status;
    print('Background location status: $status');  // Add this for debugging
    if (status.isDenied || status.isPermanentlyDenied) {
      status = await Permission.location.request();
      if (status.isDenied) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Location permission denied')),
        );
        return false;
      } else if (status.isPermanentlyDenied) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Location permission permanently denied. Please enable it in settings.'),
            action: SnackBarAction(
              label: 'Settings',
              onPressed: () => openAppSettings(),
            ),
          ),
        );
        return false;
      }
    }

    status = await Permission.locationAlways.status;
    if (status.isDenied || status.isPermanentlyDenied) {
      status = await Permission.locationAlways.request();
      if (status.isDenied || status.isPermanentlyDenied) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Background location permission denied')),
        );
      }
    }

    if (Platform.isAndroid) {
      final batteryStatus = await Permission.ignoreBatteryOptimizations.status;
      if (!batteryStatus.isGranted) {
        await Permission.ignoreBatteryOptimizations.request();
      }
    }

    try {
      final position = await geo.Geolocator.getCurrentPosition(
        desiredAccuracy: geo.LocationAccuracy.best,
        timeLimit: Duration(seconds: 10),
      );
      setState(() {
        currentLat = position.latitude;
        currentLong = position.longitude;
        _locationLoaded = true;
        isGPSEnabled = true;
      });
      _flyToCurrentLocation();
      return true;
    } catch (e) {
      print('Error getting current location: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to get location: $e')),
      );
      setState(() => isGPSEnabled = false);
      return false;
    }
  }

  Future<void> _loadMarkerImages() async {
    try {
      final ByteData startBytes = await rootBundle.load('assets/green.png');
      _startMarkerImage = startBytes.buffer.asUint8List();
      print('Loaded start marker image');
      final ByteData movingBytes = await rootBundle.load('assets/nav.png');
      _movingMarkerImage = movingBytes.buffer.asUint8List();
      print('Loaded moving marker image');
      final ByteData endBytes = await rootBundle.load('assets/logo.jpg');
      _endMarkerImage = endBytes.buffer.asUint8List();
      print('Loaded end marker image');
    } catch (e) {
      print("Error loading marker images: $e");
      try {
        final ByteData defaultBytes = await rootBundle.load('assets/default_marker.png');
        _endMarkerImage ??= defaultBytes.buffer.asUint8List();
        _startMarkerImage ??= defaultBytes.buffer.asUint8List();
        _movingMarkerImage ??= defaultBytes.buffer.asUint8List();
        print("Loaded default marker image as fallback");
      } catch (fallbackError) {
        print("Error loading default marker: $fallbackError");
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to load marker images')),
          );
        }
        // Allow marker creation with default styling
        _endMarkerImage = null;
      }
    }
  }

  Future<void> _initStepCounter() async {
    _stepCountStream = Pedometer.stepCountStream;
    _stepCountSubscription = _stepCountStream.listen(
          (StepCount event) {
        if (!_backgroundTrackingActive && !_isPaused) {
          setState(() => _steps = event.steps);
        }
      },
      onError: (error) {
        print("Step counter error: $error");
        setState(() => _supportsSteps = false);
      },
    );
  }

  Future<void> _checkStepSupport() async {
    try {
      final stream = Pedometer.stepCountStream;
      final subscription = stream.listen((_) {});
      await Future.delayed(Duration(milliseconds: 100));
      subscription.cancel();
      setState(() => _supportsSteps = true);
    } catch (e) {
      setState(() => _supportsSteps = false);
    }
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

  Future<void> _addMarkerImagesToStyle() async {
    if (_mapboxMap == null) return;

    try {
      if (_startMarkerImage != null && !(await _mapboxMap!.style.hasStyleImage('start-marker'))) {
        await _mapboxMap!.style.addStyleImage(
          'start-marker',
          1.0,
          MapBox.MbxImage(width: 40, height: 40, data: _startMarkerImage!),
          false,
          [],
          [],
          null,
        );
      }
      if (_movingMarkerImage != null && !(await _mapboxMap!.style.hasStyleImage('moving-marker'))) {
        await _mapboxMap!.style.addStyleImage(
          'moving-marker',
          1.0,
          MapBox.MbxImage(width: 40, height: 40, data: _movingMarkerImage!),
          false,
          [],
          [],
          null,
        );
      }
      if (_endMarkerImage != null && !(await _mapboxMap!.style.hasStyleImage('end-marker'))) {
        await _mapboxMap!.style.addStyleImage(
          'end-marker',
          1.0,
          MapBox.MbxImage(width: 40, height: 40, data: _endMarkerImage!),
          false,
          [],
          [],
          null,
        );
      }
    } catch (e) {
      print('Error adding marker images to style: $e');
    }
  }

  Future<void> _initStartMarker1(MapBox.Position position) async {
    if (_mapboxMap == null || _startMarkerImage == null || !mounted) {
      print('Cannot initialize start marker: map=${_mapboxMap != null}, image=${_startMarkerImage != null}, mounted=$mounted');
      return;
    }

    try {
      bool isStyleLoaded = await _mapboxMap!.style.isStyleLoaded();
      int attempts = 0;
      while (!isStyleLoaded && attempts < 5) {
        print('Waiting for style to load... Attempt ${attempts + 1}');
        await Future.delayed(Duration(milliseconds: 1000));
        isStyleLoaded = await _mapboxMap!.style.isStyleLoaded();
        attempts++;
      }
      if (!isStyleLoaded) {
        print('Map style not loaded, cannot create start marker');
        return;
      }

      _polylineManager ??= await _mapboxMap!.annotations.createPolylineAnnotationManager(
        id: 'polyline-layer',
      );
      _pointAnnotationManager ??= await _mapboxMap!.annotations.createPointAnnotationManager(
        id: 'point-annotations-layer',
        below: 'top',
      );

      if (position.lat == 0.0 || position.lng == 0.0) {
        print('Invalid start position: (${position.lng}, ${position.lat}), skipping marker creation');
        return;
      }

      if (_startMarker != null) {
        await _pointAnnotationManager?.delete(_startMarker!);
        _startMarker = null;
      }

      await _addMarkerImagesToStyle();
      _startMarker = await _pointAnnotationManager?.create(
        MapBox.PointAnnotationOptions(
          geometry: MapBox.Point(coordinates: position),
          image: _startMarkerImage!,
          iconSize: 0.6,
          iconOffset: [0.0, -20.0],
        ),
      );
      print('Start marker initialized at (${position.lng}, ${position.lat})');
    } catch (e) {
      print('Error initializing start marker: $e');
      _startMarker = null;
    }
  }

  Future<void> _updateMovingMarker(MapBox.Position position, double? heading) async {
    if (_pointAnnotationManager == null || _movingMarker == null) return;

    try {
      _movingMarker!.geometry = MapBox.Point(coordinates: position);
      if (heading != null) _movingMarker!.iconRotate = heading;
      await _pointAnnotationManager!.update(_movingMarker!);
    } catch (e) {
      print('Error updating moving marker: $e');
    }
  }

  Future<void> _createEndMarker(MapBox.Position position) async {
    if (_mapboxMap == null || !mounted) {
      print('Cannot initialize end marker: map=${_mapboxMap != null}, mounted=$mounted');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Cannot create end marker: Map not ready')),
        );
      }
      return;
    }

    try {
      // Wait for map style to load
      bool isStyleLoaded = await _mapboxMap!.style.isStyleLoaded();
      if (!isStyleLoaded) {
        print('Map style not loaded, waiting...');
        await Future.delayed(Duration(milliseconds: 500));
        isStyleLoaded = await _mapboxMap!.style.isStyleLoaded();
        if (!isStyleLoaded) {
          print('Map style still not loaded');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Map not ready, end marker not created')),
            );
          }
          return;
        }
      }

      // Initialize point annotation manager if null
      _pointAnnotationManager ??= await _mapboxMap!.annotations.createPointAnnotationManager(
        id: 'point-annotations-layer',
        // No 'below' parameter to ensure marker is on top
      );
      print('PointAnnotationManager initialized with id: point-annotations-layer');

      // Validate position
      if (position.lat == 0.0 || position.lng == 0.0) {
        print('Invalid end position: (${position.lng}, ${position.lat})');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Invalid end position, marker not created')),
          );
        }
        return;
      }

      // Remove existing end marker
      if (_endMarker != null) {
        try {
          await _pointAnnotationManager?.delete(_endMarker!);
          _endMarker = null;
          print('Existing end marker deleted');
        } catch (e) {
          print('Error deleting existing end marker: $e');
        }
      }

      print('Creating end marker at (${position.lng}, ${position.lat})');

      // Create end marker with fallback styling
      final options = MapBox.PointAnnotationOptions(
        geometry: MapBox.Point(coordinates: position),
        iconSize: 1.5, // Increased size for visibility
        // iconOffset: [0.0, -20.0],
        image: _endMarkerImage, // Use image if available, else default marker
        // Fallback styling for default marker
        iconColor: _endMarkerImage == null ? Colors.red.value : null, // Red for visibility if no image
        symbolSortKey: 1000.0, // High sort key to render on top
      );

      _endMarker = await _pointAnnotationManager!.create(options);
      print('End marker created successfully at (${position.lng}, ${position.lat})');

      // Force map refresh
      await _mapboxMap!.triggerRepaint();
      print('Map repainted to ensure marker visibility');

      // Adjust camera to focus on end marker
      await _mapboxMap!.easeTo(
        MapBox.CameraOptions(
          center: MapBox.Point(coordinates: position),
          zoom: 19.0,
          pitch: _currentPitch,
          bearing: 0.0, // Reset bearing for clear view
        ),
        MapBox.MapAnimationOptions(duration: 1000),
      );
      print('Camera eased to (${position.lng}, ${position.lat})');
    } catch (e, stackTrace) {
      print('Error creating end marker: $e\n$stackTrace');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to create end marker: $e')),
        );
      }
      _endMarker = null;
    }
  }

  Future<void> _startTracking() async {
    if (!await _checkAndRequestPermissions()) return;

    setState(() {
      _showCountdown = true;
      _countdownText = '3';
    });

    for (int i = 3; i >= 1; i--) {
      await Future.delayed(Duration(seconds: 1));
      setState(() => _countdownText = '$i');
    }

    setState(() {
      _showCountdown = false;
      _countdownText = 'Go';
    });
    await Future.delayed(Duration(seconds: 1));

    setState(() {
      _showCountdown = false;
      _tracking = true;
      _isPaused = false;
      _isFinished = false;
      _totalDistance = 0.0;
      _currentSpeed = 0.0;
      _maxSpeed = 0.0;
      _steps = 0;
      _currentElevation = 0.0;
      _minElevation = double.infinity;
      _maxElevation = double.negativeInfinity;
      _geoRoute.clear();
      _mapboxRoute.clear();
      _startMarker = null;
      _movingMarker = null;
      _startPosition = null;
      _endPosition = null;
      _endMarker = null;
      _stopwatch.reset();
      _stopwatch.start();
      _startTime = DateTime.now();
    });

    _polylineManager ??= await _mapboxMap?.annotations.createPolylineAnnotationManager();
    _pointAnnotationManager ??= await _mapboxMap?.annotations.createPointAnnotationManager();
    _timer = Timer.periodic(Duration(seconds: 1), (_) => setState(() {}));

    if (_isInBackground) await _startBackgroundService();
    _startPositionStream();
  }

  void _startPositionStream() {
    _positionStream?.cancel();
    _positionStream = geo.Geolocator.getPositionStream(
      locationSettings: geo.AndroidSettings(
        accuracy: _highAccuracyEnabled ? geo.LocationAccuracy.bestForNavigation : geo.LocationAccuracy.high,
        distanceFilter: _isInBackground ? 4 : 2,
        intervalDuration: Duration(seconds: _isInBackground ? 2 : 1),
        foregroundNotificationConfig: geo.ForegroundNotificationConfig(
          notificationTitle: 'Tracking Your Run',
          notificationText: _isInBackground ? 'Running in background' : 'Tracking in progress',
          enableWakeLock: true,
          notificationIcon: geo.AndroidResource(name: 'ic_launcher', defType: 'mipmap'),
        ),
      ),
    ).listen((position) {
      _handlePositionUpdate(position);

      if (_startPosition == null && position.latitude != 0.0 && position.longitude != 0.0) {
        _startPosition = MapBox.Position(position.longitude, position.latitude);
        _initStartMarker1(_startPosition!);
      }
    }, onError: (e) {
      print('Position stream error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Location update error: $e')),
      );
    });
  }

  void _handlePositionUpdate(geo.Position position) async {
    if (_isPaused || !_isValidPosition(position)) return;

    if (_geoRoute.isNotEmpty) {
      final last = _geoRoute.last;
      final distance = geo.Geolocator.distanceBetween(
        last.latitude,
        last.longitude,
        position.latitude,
        position.longitude,
      );
      if (distance < 2) return;
    }

    _geoRoute.add(position);
    await _updateElevationData(position.altitude);
    final mapboxPosition = MapBox.Position(position.longitude, position.latitude);
    _mapboxRoute.add(mapboxPosition);

    setState(() {
      currentLat = position.latitude;
      currentLong = position.longitude;
    });

    await _updateMovingMarker(mapboxPosition, position.heading);
    await _updatePolyline();

    if (_geoRoute.length > 1) {
      final last = _geoRoute[_geoRoute.length - 2];
      final segmentDistance = geo.Geolocator.distanceBetween(
        last.latitude,
        last.longitude,
        position.latitude,
        position.longitude,
      );
      _totalDistance += segmentDistance;

      if (position.speed > 0) {
        _currentSpeed = position.speed;
        if (_currentSpeed > _maxSpeed) _maxSpeed = _currentSpeed;
      } else {
        final timeDiff = position.timestamp?.difference(last.timestamp ?? DateTime.now())?.inSeconds ?? 1;
        _currentSpeed = segmentDistance / timeDiff;
      }
    }

    if (!_isInBackground) {
      await _mapboxMap?.easeTo(
        MapBox.CameraOptions(
          center: MapBox.Point(coordinates: mapboxPosition),
          zoom: 19.0,
          bearing: position.heading ?? 0,
          pitch: _currentPitch,
        ),
        MapBox.MapAnimationOptions(duration: 1000),
      );
    }

    if (_isInBackground && _sendPort != null) {
      _sendPort!.send(jsonEncode({
        'position': position.toJson(),
        'distance': _totalDistance,
        'maxSpeed': _maxSpeed,
        'isPaused': _isPaused,
      }));
    }

    setState(() {});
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
    return distance <= 70 && newPosition.accuracy <= 10;
  }

  Future<void> _pauseTracking() async {
    setState(() {
      _isPaused = true;
      _stopwatch.stop();
      _positionStream?.pause();
      _stepCountSubscription.pause();
    });

    if (_backgroundTrackingActive && _sendPort != null) {
      _sendPort!.send(jsonEncode({'action': 'pause', 'isPaused': true}));
    }
  }

  Future<void> _resumeTracking() async {
    setState(() {
      _isPaused = false;
      _stopwatch.start();
      _positionStream?.resume();
      _stepCountSubscription.resume();
    });

    if (_backgroundTrackingActive && _sendPort != null) {
      _sendPort!.send(jsonEncode({'action': 'resume', 'isPaused': false}));
    }
  }

  Future<void> _saveRun() async {
    final directory = await getApplicationDocumentsDirectory();
    final file = File('${directory.path}/runs.json');
    final now = DateTime.now();
    _endTime = now;
    final String tempId = now.millisecondsSinceEpoch.toString();
    _lastSavedTempId = tempId;

    final runData = {
      'temp_id': tempId,
      'startTime': DateFormat('HH:mm:ss').format(_startTime!),
      'endTime': DateFormat('HH:mm:ss').format(_endTime!),
      'date': _startTime?.toIso8601String(),
      'duration': _stopwatch.elapsedMilliseconds,
      'distance': _totalDistance,
      'maxSpeed': _maxSpeed,
      'steps': _steps,
      'elevation': {
        'current': _currentElevation,
        'min': _minElevation,
        'max': _maxElevation,
        'gain': _elevationGain,
        'loss': _elevationLoss,
      },
      'route': _geoRoute.map((p) => {
        'lat': p.latitude,
        'lon': p.longitude,
        'time': p.timestamp?.toIso8601String(),
        'speed': p.speed,
        'altitude': p.altitude,
      }).toList(),
    };

    List<dynamic> runs = [];
    if (await file.exists()) {
      runs = json.decode(await file.readAsString());
    }
    runs.add(runData);
    await file.writeAsString(json.encode(runs));
  }

  Future<void> _shareRun() async {
    try {
      final image = await _screenshotController.capture();
      if (image == null) return;

      final directory = await getTemporaryDirectory();
      final imagePath = await File('${directory.path}/run_summary.png').create();
      await imagePath.writeAsBytes(image);

      final textContent = '''
🏃‍♂️ Run Summary
⏱️ Duration: $_formattedDuration
📏 Distance: ${(_totalDistance / 1000).toStringAsFixed(2)} km
⚡ Avg Pace: $_formattedPace/km
🚀 Max Speed: ${_maxSpeed.toStringAsFixed(1)} km/h
📈 Elevation Gain: ${_elevationGain.toStringAsFixed(1)} m
#Mission2040
''';

      await Share.shareXFiles(
        [XFile(imagePath.path)],
        text: textContent,
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to share: $e')),
      );
    }
  }

  Future<void> _finishTracking() async {
    if (_backgroundTrackingActive) await _stopBackgroundService();
    if (!mounted) return;

    // Get last valid position
    geo.Position lastPosition;
    if (_geoRoute.isNotEmpty) {
      lastPosition = _geoRoute.last;
      print('Last position from route: (${lastPosition.longitude}, ${lastPosition.latitude})');
    } else {
      try {
        lastPosition = await geo.Geolocator.getCurrentPosition(
          desiredAccuracy: geo.LocationAccuracy.high,
          timeLimit: Duration(seconds: 5),
        );
        print('Fetched current position: (${lastPosition.longitude}, ${lastPosition.latitude})');
      } catch (e) {
        print('Error getting current position: $e');
        lastPosition = geo.Position(
          latitude: currentLat != 0.0 ? currentLat : 0.0,
          longitude: currentLong != 0.0 ? currentLong : 0.0,
          timestamp: DateTime.now(),
          accuracy: 0,
          altitude: 0,
          heading: 0,
          speed: 0,
          speedAccuracy: 0,
          altitudeAccuracy: 0.0,
          headingAccuracy: 0.0,
        );
        print('Using fallback position: (${lastPosition.longitude}, ${lastPosition.latitude})');
      }
    }

    if (lastPosition.latitude == 0.0 && lastPosition.longitude == 0.0) {
      print('No valid end position available');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No valid end position available')),
        );
      }
      setState(() {
        isSaving = false;
        _tracking = false;
        _isPaused = false;
        _isFinished = true;
      });
      return;
    }

    setState(() {
      isSaving = true;
      _endPosition = MapBox.Position(lastPosition.longitude, lastPosition.latitude);
    });

    // Create end marker
    await _createEndMarker(_endPosition!);

    if (_endMarker == null) {
      print('End marker creation failed');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to create end marker')),
        );
      }
    }

    _stopwatch.stop();
    _positionStream?.cancel();
    // Safely cancel step count subscription
    try {
      if (_stepCountSubscription != null && !_stepCountSubscription.isPaused) {
        await _stepCountSubscription.cancel();
        print('Step count subscription canceled');
      }
    } catch (e) {
      print('Error canceling step count subscription: $e');
    }
    await _saveRun();
    await picFormData();

    if (!mounted) return;
    setState(() {
      isSaving = false;
      _tracking = false;
      _isPaused = false;
      _isFinished = true;
    });
  }

  void _resetTracking() {
    _stopwatch.reset();
    _positionStream?.cancel();
    _stepCountSubscription.cancel();
    _timer?.cancel();

    setState(() {
      _tracking = false;
      _isPaused = false;
      _isFinished = false;
      _totalDistance = 0.0;
      _currentSpeed = 0.0;
      _maxSpeed = 0.0;
      _steps = 0;
      _currentElevation = 0.0;
      _minElevation = double.infinity;
      _maxElevation = double.negativeInfinity;
      _geoRoute.clear();
      _mapboxRoute.clear();
      _startTime = null;
      _startMarker = null;
      _movingMarker = null;
      _endMarker = null;
      _startPosition = null;
      _endPosition = null;
    });

    try {
      _pointAnnotationManager?.deleteAll();
      _polylineManager?.deleteAll();
    } catch (e) {
      print('Error resetting annotations: $e');
    }
  }

  String get _formattedDuration {
    final duration = _stopwatch.elapsed;
    final hours = duration.inHours.toString().padLeft(2, '0');
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return "$hours:$minutes:$seconds";
  }

  String get _formattedPace {
    if (_currentSpeed == 0.0 || _currentSpeed.isNaN || _currentSpeed < 0.5) {
      return "--:--";
    }
    final secondsPerKm = 1000 / _currentSpeed;
    final minutes = (secondsPerKm / 60).floor();
    final seconds = (secondsPerKm % 60).round();
    return "$minutes:${seconds.toString().padLeft(2, '0')}";
  }

  Future<Uint8List?> captureMap(GlobalKey mapKey) async {
    try {
      RenderRepaintBoundary? boundary = mapKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return null;
      ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      ByteData? byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } catch (e) {
      print('Error capturing map: $e');
      return null;
    }
  }

  // Future<void> picFormData() async {
  //   try {
  //     final Uint8List? mapImage = await captureMap(mapKey);
  //     if (mapImage == null) return;
  //
  //     var url = Uri.parse('${Services.baseURL}running/imageupload');
  //     var request = http.MultipartRequest('POST', url);
  //     var multipartFile = http.MultipartFile.fromBytes(
  //       'image',
  //       mapImage,
  //       filename: 'screenshot.png',
  //       contentType: MediaType('image', 'png'),
  //     );
  //     request.files.add(multipartFile);
  //
  //     var response = await request.send();
  //     if (response.statusCode == 200) {
  //       var responseBody = await response.stream.bytesToString();
  //       var jsonResponse = jsonDecode(responseBody);
  //       if (jsonResponse['ImageUploaded'] != null) {
  //         setState(() {
  //           mapScreenshot = jsonResponse['ImageUploaded'];
  //         });
  //       }
  //     } else {
  //       print('Upload failed with status: ${response.statusCode}');
  //     }
  //   } catch (e) {
  //     print('Exception during upload: $e');
  //   }
  // }

  Future<String?> saveImageLocally(Uint8List imageBytes, String localId) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/$localId.png');
      await file.writeAsBytes(imageBytes);
      return file.path;
    } catch (e) {
      print("❌ Failed to save image locally: $e");
      return null;
    }
  }

  // Future<void> picFormData() async {
  //   try {
  //     final Uint8List? mapImage = await captureMap(mapKey);
  //     if (mapImage == null) return;
  //
  //     // ✅ Check network
  //     final connectivity = await Connectivity().checkConnectivity();
  //     if (connectivity == ConnectivityResult.none) {
  //       // OFFLINE → Save image locally and set local path
  //       final localId = DateTime.now().millisecondsSinceEpoch.toString();
  //       final localPath = await saveImageLocally(mapImage, localId);
  //       if (localPath != null) {
  //         setState(() {
  //           mapScreenshot = localPath; // store file path instead of URL
  //         });
  //         print("📦 Saved map screenshot locally at $localPath (offline)");
  //       }
  //       return; // stop here, no upload
  //     }
  //
  //     // ✅ ONLINE → Upload immediately
  //     var url = Uri.parse('${Services.baseURL}running/imageupload');
  //     var request = http.MultipartRequest('POST', url);
  //     var multipartFile = http.MultipartFile.fromBytes(
  //       'image',
  //       mapImage,
  //       filename: 'screenshot.png',
  //       contentType: MediaType('image', 'png'),
  //     );
  //     request.files.add(multipartFile);
  //
  //     var response = await request.send();
  //     if (response.statusCode == 200) {
  //       var responseBody = await response.stream.bytesToString();
  //       var jsonResponse = jsonDecode(responseBody);
  //       if (jsonResponse['ImageUploaded'] != null) {
  //         setState(() {
  //           mapScreenshot = jsonResponse['ImageUploaded']; // store URL
  //         });
  //         print("✅ Map screenshot uploaded: $mapScreenshot");
  //       }
  //     } else {
  //       print('❌ Upload failed with status: ${response.statusCode}');
  //     }
  //   } catch (e) {
  //     print('❌ Exception during upload: $e');
  //   }
  // }s

  Future<void> picFormData() async {
    try {
      print("📸 Capturing map...");
      final Uint8List? mapImage = await captureMap(mapKey);
      print("mapImage is ${mapImage?.lengthInBytes ?? 0} bytes");

      if (mapImage == null) {
        mapScreenshot = "";
        return;
      }

      final localId = DateTime.now().millisecondsSinceEpoch.toString();

      // Check connectivity
      final connectivity = await Connectivity().checkConnectivity();
      if (connectivity == ConnectivityResult.none) {
        // Offline → save locally
        final localPath = await saveImageLocally(mapImage, localId);
        mapScreenshot = localPath ?? "";
        print("📦 Saved map screenshot locally at $mapScreenshot (offline)");
        return;
      }

      // Try upload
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
        var jsonResponse = jsonDecode(responseBody);
        mapScreenshot = jsonResponse['ImageUploaded'] ?? "";

        if (mapScreenshot.isEmpty) {
          // server didn’t return URL → fallback
          final localPath = await saveImageLocally(mapImage, localId);
          mapScreenshot = localPath ?? "";
          print("⚠️ Upload returned empty, saved locally: $mapScreenshot");
        } else {
          print("✅ Map screenshot uploaded: $mapScreenshot");
        }
      } else {
        // Upload failed → fallback
        final localPath = await saveImageLocally(mapImage, localId);
        mapScreenshot = localPath ?? "";
        print("❌ Upload failed (${response.statusCode}), saved locally: $mapScreenshot");
      }
    } catch (e) {
      // Exception → fallback
      final localId = DateTime.now().millisecondsSinceEpoch.toString();
      final localPath = await saveImageLocally(
        await captureMap(mapKey) ?? Uint8List(0),
        localId,
      );
      mapScreenshot = localPath ?? "";
      print("❌ Exception during upload: $e — saved locally: $mapScreenshot");
    }
  }

  void _showMapStylesBottomSheet() {
    setState(() => _showMapStyles = true);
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
            Text('Map Styles', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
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
                          color: _selectedMapStyle.styleUri == style.styleUri ? _primaryColor : Colors.grey.shade300,
                          width: 2,
                        ),
                      ),
                      child: Column(
                        children: [
                          Container(
                            height: 80,
                            decoration: BoxDecoration(
                              color: Colors.grey,
                              borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
                            ),
                            child: Center(
                              child: Text(
                                style.name.substring(0, 1),
                                style: TextStyle(color: Theme.of(context).primaryColor, fontSize: 32, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(style.name, style: TextStyle(color: Theme.of(context).primaryColor, fontSize: 14)),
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
    ).then((_) => setState(() => _showMapStyles = false));
  }

  void _toggle3DView() {
    setState(() {
      _is3DMode = !_is3DMode;
      _currentPitch = _is3DMode ? 60.0 : 0.0;
    });
    _mapboxMap?.easeTo(
      MapBox.CameraOptions(pitch: _currentPitch),
      MapBox.MapAnimationOptions(duration: 500),
    );
  }

  void _flyToCurrentLocation() {
    if (!_locationLoaded || currentLat == 0.0 || currentLong == 0.0) return;
    _mapboxMap?.flyTo(
      MapBox.CameraOptions(
        center: MapBox.Point(coordinates: MapBox.Position(currentLong, currentLat)),
        zoom: 19.0,
        bearing: 0,
        pitch: _currentPitch,
      ),
      MapBox.MapAnimationOptions(duration: 1000),
    );
  }

  Widget _buildMapControlButton(IconData icon, VoidCallback onTap, {bool isActive = false}) {
    return Container(
      margin: EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.black.withOpacity(0.7),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            padding: EdgeInsets.all(10),
            child: Icon(icon, color: isActive ? _primaryColor : Colors.white, size: 24),
          ),
        ),
      ),
    );
  }

  Future<void> _updatePolyline() async {
    if (_polylineManager == null || _mapboxRoute.isEmpty || _mapboxMap == null) return;
    final now = DateTime.now();
    if (_lastPolylineUpdate != null && now.difference(_lastPolylineUpdate!).inMilliseconds < 1000) {
      return;
    }
    _lastPolylineUpdate = now;

    try {
      bool isStyleLoaded = await _mapboxMap!.style.isStyleLoaded();
      int attempts = 0;
      while (!isStyleLoaded && attempts < 5) {
        await Future.delayed(Duration(milliseconds: 1000));
        isStyleLoaded = await _mapboxMap!.style.isStyleLoaded();
        attempts++;
      }
      if (!isStyleLoaded) return;

      await _polylineManager?.deleteAll();
      await _polylineManager?.create(
        MapBox.PolylineAnnotationOptions(
          geometry: MapBox.LineString(coordinates: _mapboxRoute),
          lineColor: _primaryColor1.value,
          lineWidth: 14.0,
          lineOpacity: 0.9,
          lineJoin: MapBox.LineJoin.ROUND,
          lineBlur: 0.1,
          lineBorderWidth: 1.0,
          lineBorderColor: Colors.white.value,
        ),
      );
    } catch (e) {
      print('Error updating polyline: $e');
    }
  }

  void _changeMapStyle(String styleUri) {
    final previousStyleUri = _selectedMapStyle.styleUri;
    if (!mounted) return;

    setState(() {
      _selectedMapStyle = _mapStyles.firstWhere((style) => style.styleUri == styleUri);
    });

    _mapboxMap?.loadStyleURI(styleUri).then((_) async {
      if (!mounted || _mapboxMap == null) {
        print('Widget not mounted or map not initialized, aborting style change');
        return;
      }

      try {
        bool isStyleLoaded = await _mapboxMap!.style.isStyleLoaded();
        int attempts = 0;
        const maxAttempts = 5;
        const retryDelay = Duration(milliseconds: 1000);

        while (!isStyleLoaded && attempts < maxAttempts) {
          print('Waiting for style to load... Attempt ${attempts + 1}');
          await Future.delayed(retryDelay);
          isStyleLoaded = await _mapboxMap!.style.isStyleLoaded();
          attempts++;
        }

        if (!isStyleLoaded) {
          print('Failed to load map style: $styleUri after $maxAttempts attempts');
          if (mounted) {
            setState(() {
              _selectedMapStyle = _mapStyles.firstWhere((style) => style.styleUri == previousStyleUri);
            });
            await _mapboxMap?.loadStyleURI(previousStyleUri);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Failed to load map style. Reverted to previous style.')),
            );
          }
          return;
        }

        try {
          await _polylineManager?.deleteAll();
          await _pointAnnotationManager?.deleteAll();
          _polylineManager = null;
          _pointAnnotationManager = null;
          _startMarker = null;
          _movingMarker = null;
          _endMarker = null;
        } catch (e) {
          print('Error clearing annotations: $e');
        }

        try {
          _polylineManager = await _mapboxMap!.annotations.createPolylineAnnotationManager();
          _pointAnnotationManager = await _mapboxMap!.annotations.createPointAnnotationManager();
        } catch (e) {
          print('Error reinitializing annotation managers: $e');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Error reinitializing map annotations.')),
            );
          }
          return;
        }

        await _addMarkerImagesToStyle();

        if (_locationLoaded && _startPosition != null && _startPosition!.lat != 0.0 && _startPosition!.lng != 0.0) {
          try {
            await _initStartMarker1(_startPosition!);
          } catch (e) {
            print('Error reinitializing start marker: $e');
          }
        } else if (_locationLoaded && currentLat != 0.0 && currentLong != 0.0) {
          _startPosition = MapBox.Position(currentLong, currentLat);
          try {
            await _initStartMarker1(_startPosition!);
          } catch (e) {
            print('Error initializing start marker with current position: $e');
          }
        }

        if (_mapboxRoute.isNotEmpty && _mapboxRoute.every((pos) => pos.lat != 0.0 && pos.lng != 0.0)) {
          try {
            await _updatePolyline();
          } catch (e) {
            print('Error updating polyline: $e');
          }
        }

        if (_isFinished && _endPosition != null && _endPosition!.lat != 0.0 && _endPosition!.lng != 0.0) {
          try {
            await _createEndMarker(_endPosition!);
          } catch (e) {
            print('Error reinitializing end marker: $e');
          }
        }

        await _mapboxMap!.location.updateSettings(
          MapBox.LocationComponentSettings(
            enabled: true,
            pulsingEnabled: true,
            pulsingColor: _primaryColor.value,
            pulsingMaxRadius: 40.0,
            showAccuracyRing: true,
            accuracyRingColor: _primaryColor.withOpacity(0.3).value,
            accuracyRingBorderColor: _primaryColor.value,
            puckBearingEnabled: true,
          ),
        );
        print('Map style changed to $styleUri, polyline and markers reinitialized successfully');
      } catch (e) {
        print('Error changing map style: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error changing map style: $e')),
          );
        }
      }
    }).catchError((e) {
      print('Error loading map style: $e');
      if (mounted) {
        setState(() {
          _selectedMapStyle = _mapStyles.firstWhere((style) => style.styleUri == previousStyleUri);
        });
        _mapboxMap?.loadStyleURI(previousStyleUri);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load map style: $e')),
        );
      }
    });
  }

  void _showMetricsBottomSheet() {
    if (_geoRoute.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No route data available yet')),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        builder: (context, scrollController) => Container(
          decoration: BoxDecoration(
            color: _secondaryColor,
            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: SingleChildScrollView(
            controller: scrollController,
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.grey[600],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Text(
                    'Run Statistics',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  SizedBox(height: 16),
                  _buildElevationChart(),
                  SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatCard('Elevation Gain', '+${_elevationGain.toStringAsFixed(1)} m', Icons.arrow_upward),
                      _buildStatCard('Elevation Loss', '-${_elevationLoss.toStringAsFixed(1)} m', Icons.arrow_downward),
                    ],
                  ),
                  SizedBox(height: 16),
                  _buildPaceChart(),
                  SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatCard('Avg Pace', _formattedPace, Icons.speed),
                      _buildStatCard('Max Speed', '${(_maxSpeed * 3.6).toStringAsFixed(1)} km/h', Icons.bolt),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon) {
    return Container(
      width: MediaQuery.of(context).size.width * 0.45,
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: _primaryColor, size: 24),
              SizedBox(width: 8),
              Text(title, style: TextStyle(color: Colors.grey[400], fontSize: 12)),
            ],
          ),
          SizedBox(height: 4),
          Text(value, style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildElevationChart() {
    double safeInterval = (_maxElevation - _minElevation) / 4;
    if (safeInterval <= 0) safeInterval = 1;
    return Container(
      height: 200,
      padding: EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(12),
      ),
      child: LineChart(
        LineChartData(
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: safeInterval,
          ),
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 40,
                getTitlesWidget: (value, meta) => Text(
                  '${value.toInt()}m',
                  style: TextStyle(color: Colors.grey[400], fontSize: 12),
                ),
              ),
            ),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(show: false),
          lineBarsData: [
            LineChartBarData(
              spots: _geoRoute.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value.altitude)).toList(),
              isCurved: true,
              color: _primaryColor,
              barWidth: 3,
              isStrokeCapRound: true,
              belowBarData: BarAreaData(
                show: true,
                color: _primaryColor.withOpacity(0.2),
              ),
              dotData: FlDotData(show: false),
            ),
          ],
          minY: _minElevation - 10,
          maxY: _maxElevation + 10,
        ),
      ),
    );
  }

  Widget _buildPaceChart() {
    return Container(
      height: 200,
      padding: EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(12),
      ),
      child: LineChart(
        LineChartData(
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
          ),
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 40,
                getTitlesWidget: (value, meta) {
                  final minutes = value.toInt();
                  final seconds = ((value - minutes) * 60).toInt();
                  return Text(
                    '$minutes:${seconds.toString().padLeft(2, '0')}',
                    style: TextStyle(color: Colors.grey[400], fontSize: 12),
                  );
                },
              ),
            ),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(show: false),
          lineBarsData: [
            LineChartBarData(
              spots: _geoRoute.asMap().entries.map((e) {
                final speed = e.value.speed ?? 0;
                final pace = speed > 0 ? (1000 / speed) / 60 : 0;
                return FlSpot(e.key.toDouble(), double.parse(pace.toString()));
              }).toList(),
              isCurved: true,
              color: Colors.blue,
              barWidth: 3,
              isStrokeCapRound: true,
              belowBarData: BarAreaData(
                show: true,
                color: Colors.blue.withOpacity(0.2),
              ),
              dotData: FlDotData(show: false),
            ),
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
        backgroundColor: _secondaryColor,
        appBar: AppBar(
          backgroundColor: Colors.black,
          elevation: 0,
          title: Text(
            " 🏃‍ Running Tracker",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          centerTitle: true,
          leading: IconButton(
            icon: Icon(CupertinoIcons.back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          actions: [
            Padding(
              padding: EdgeInsets.only(right: 16),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.history, color: Colors.white),
                    onPressed: () => Get.to(() => RunHistoryScreen()),
                  ),
                ],
              ),
            ),
          ],
        ),
        body: Screenshot(
          controller: _screenshotController,
          child: Stack(
            children: [
              Column(
                children: [
                  Container(
                    height: MediaQuery.of(context).size.height * 0.60,
                    child: Stack(
                      children: [
                        RepaintBoundary(
                          key: mapKey,
                          child: MapBox.MapWidget(
                            key: ValueKey("mapWidget_${_selectedMapStyle.styleUri}"),
                            cameraOptions: MapBox.CameraOptions(
                              center: MapBox.Point(
                                coordinates: MapBox.Position(
                                  _locationLoaded ? currentLong : 0.0,
                                  _locationLoaded ? currentLat : 0.0,
                                ),
                              ),
                              zoom: 19.0,
                              pitch: _currentPitch,
                            ),
                            styleUri: _selectedMapStyle.styleUri,
                            onMapCreated: (controller) async {
                              _mapboxMap = controller;
                              try {
                                bool isStyleLoaded = await _mapboxMap!.style.isStyleLoaded();
                                int attempts = 0;
                                while (!isStyleLoaded && attempts < 5) {
                                  await Future.delayed(Duration(milliseconds: 1000));
                                  isStyleLoaded = await _mapboxMap!.style.isStyleLoaded();
                                  attempts++;
                                }

                                if (!isStyleLoaded) return;

                                await _addMarkerImagesToStyle();
                                _polylineManager = await _mapboxMap!.annotations.createPolylineAnnotationManager();
                                _pointAnnotationManager = await _mapboxMap!.annotations.createPointAnnotationManager();

                                if (_locationLoaded) {
                                  _flyToCurrentLocation();
                                  if (_startPosition != null) await _initStartMarker1(_startPosition!);
                                  if (_endPosition != null) await _createEndMarker(_endPosition!);
                                }

                                if (_tracking && _mapboxRoute.isNotEmpty) {
                                  await _updatePolyline();
                                }

                                await _mapboxMap!.location.updateSettings(
                                  MapBox.LocationComponentSettings(
                                    enabled: true,
                                    pulsingEnabled: true,
                                    pulsingColor: _primaryColor.value,
                                    pulsingMaxRadius: 37.0,
                                    showAccuracyRing: true,
                                    accuracyRingColor: _primaryColor.withOpacity(0.3).value,
                                    accuracyRingBorderColor: _primaryColor.value,
                                    puckBearingEnabled: true,
                                    puckBearing: MapBox.PuckBearing.HEADING,
                                  ),
                                );
                              } catch (e) {
                                print('Error in onMapCreated: $e');
                              }
                            },
                          ),
                        ),
                        Positioned(
                          bottom: 8,
                          right: 8,
                          child: Container(
                            padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.5),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Image.asset('assets/logo.jpg', height: 18, width: 18, fit: BoxFit.contain),
                                SizedBox(width: 6),
                                Text("#Mission2040", style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Container(
                      padding: EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: _secondaryColor,
                        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                      ),
                      child: isSaving
                          ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(color: _primaryColor),
                          SizedBox(height: 16),
                          Text('Saving Run...', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                        ],
                      )
                          : Column(
                        children: [
                          if (!_tracking && !_isFinished)
                            Expanded(
                              child: Center(
                                child: SlideAction(
                                  text: "Swipe to Start",
                                  textStyle: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                                  outerColor: _primaryColor,
                                  innerColor: Colors.white,
                                  elevation: 0,
                                  sliderButtonIcon: Icon(Icons.play_arrow, color: _primaryColor, size: 24),
                                  borderRadius: 12,
                                  onSubmit: _startTracking,
                                ),
                              ),
                            ),
                          if (_tracking || _isFinished)
                            Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    _buildMetricCard('Time', _formattedDuration, Icons.timer, large: true),
                                    _buildMetricCard('Distance', '${(_totalDistance / 1000).toStringAsFixed(2)} km', Icons.directions_run),
                                  ],
                                ),
                                SizedBox(height: 12),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    _buildMetricCard('Pace', '$_formattedPace/km', Icons.speed),
                                    _buildMetricCard('Elevation', '${_currentElevation.toStringAsFixed(1)} m', Icons.terrain),
                                  ],
                                ),
                                if (_tracking)
                                  Padding(
                                    padding: EdgeInsets.only(top: 16),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                      children: [
                                        _buildActionButton(
                                          icon: Icons.restart_alt,
                                          color: Colors.grey[600]!,
                                          onPressed: _resetTracking,
                                          label: 'Reset',
                                        ),
                                        _buildActionButton(
                                          icon: _isPaused ? Icons.play_arrow : Icons.pause,
                                          color: _primaryColor,
                                          onPressed: _isPaused ? _resumeTracking : _pauseTracking,
                                          label: _isPaused ? 'Resume' : 'Pause',
                                        ),
                                        _buildActionButton(
                                          icon: Icons.stop,
                                          color: Colors.red,
                                          onPressed: _finishTracking,
                                          label: 'Stop',
                                        ),
                                      ],
                                    ),
                                  ),
                                if (_isFinished)
                                  Padding(
                                    padding: EdgeInsets.only(top: 16),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                      children: [
                                        _buildActionButton(
                                          icon: Icons.bar_chart,
                                          color: _primaryColor,
                                          onPressed: _showMetricsBottomSheet,
                                          label: 'Stats',
                                        ),
                                        SizedBox(width: 8),
                                        _buildActionButton(
                                          icon: Icons.share,
                                          color: _primaryColor,
                                          onPressed: _shareRun,
                                          label: 'Share',
                                        ),
                                        Expanded(
                                          child: Padding(
                                            padding: EdgeInsets.symmetric(horizontal: 8),
                                            child: SlideAction(
                                              height: 60,
                                              text: "Finish Run",
                                              textStyle: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                                              outerColor: _primaryColor,
                                              innerColor: Colors.white,
                                              elevation: 0,
                                              sliderButtonIcon: Padding(
                                                padding: const EdgeInsets.all(0.0),
                                                child: Icon(Icons.check, color: _primaryColor, size: 16),
                                              ),
                                              borderRadius: 12,
                                              onSubmit: () {
                                                final now = DateTime.now();
                                                final formattedTime = DateFormat('HH:mm:ss').format(_endTime!);
                                                final date = now.toIso8601String().split('T')[0];

                                                print("Data passing to completed page");
                                                print("Data"+ mapScreenshot);
                                                Navigator.pushReplacement(
                                                  context,
                                                  MaterialPageRoute(
                                                    builder: (context) => ChallengeCompletedPage(
                                                      name: "Running",
                                                      top: "0",
                                                      temp_id: _lastSavedTempId ?? "",
                                                      current: (_totalDistance / 1000).toStringAsFixed(2),
                                                      runningId: "",
                                                      date: date,
                                                      startTime: DateFormat('HH:mm:ss').format(_startTime!),
                                                      steps: _steps.toString(),
                                                      endTime: formattedTime,
                                                      socialMediaLink: "https://picsum.photos/1200",
                                                      image: mapScreenshot,
                                                      map: _geoRoute.map((p) => {
                                                        'lat': p.latitude,
                                                        'lon': p.longitude,
                                                        'time': p.timestamp?.toIso8601String(),
                                                        'speed': p.speed,
                                                        'altitude': p.altitude,
                                                      }).toList(),
                                                    ),
                                                  ),
                                                );
                                              },
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              Positioned(
                right: 16,
                bottom: MediaQuery.of(context).size.height * 0.35,
                child: Column(
                  children: [
                    _buildMapControlButton(Icons.layers, _showMapStylesBottomSheet),
                    _buildMapControlButton(
                      _is3DMode ? Icons.threed_rotation : Icons.threed_rotation_outlined,
                      _toggle3DView,
                      isActive: _is3DMode,
                    ),
                    _buildMapControlButton(Icons.my_location, _flyToCurrentLocation),
                  ],
                ),
              ),
              if (_showCountdown)
                Center(
                  child: Container(
                    padding: EdgeInsets.all(32),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.7),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      _countdownText!,
                      style: TextStyle(fontSize: 80, color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetricCard(String title, String value, IconData icon, {bool large = false}) {
    return Container(
      width: large ? MediaQuery.of(context).size.width * 0.45 : MediaQuery.of(context).size.width * 0.45,
      padding: EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: _primaryColor, size: large ? 18 : 18),
              SizedBox(width: 8),
              Text(title, style: TextStyle(color: Colors.grey[400], fontSize: 12)),
            ],
          ),
          SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(color: Colors.white, fontSize: large ? 20 : 20, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
    required String label,
  }) {
    return Column(
      children: [
        Material(
          color: Colors.black.withOpacity(0.7),
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onPressed,
            child: Container(
              padding: EdgeInsets.all(12),
              child: Icon(icon, color: color, size: 24),
            ),
          ),
        ),
        SizedBox(height: 4),
        Text(label, style: TextStyle(color: color, fontSize: 12)),
      ],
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
      'altitudeAccuracy': altitudeAccuracy,
      'headingAccuracy': headingAccuracy,
    };
  }

  static geo.Position fromMap(Map<String, dynamic> map) {
    return geo.Position(
      latitude: map['latitude'],
      longitude: map['longitude'],
      timestamp: map['timestamp'] != null ? DateTime.parse(map['timestamp']) : DateTime.now(),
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



