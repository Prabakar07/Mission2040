import 'dart:convert';
import 'dart:io';
import 'package:app_links/app_links.dart';
import 'package:dietplanner/BottomNavigation/BottomNavigation.dart';
import 'package:dietplanner/GetX/GetXController.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:hive_flutter/adapters.dart';
import 'package:responsive_framework/responsive_wrapper.dart';
import 'package:responsive_framework/utils/scroll_behavior.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'Chat/SocketService.dart';
import 'Default/PushnotificationServices.dart';
import 'Feed/LikeCommentsNotification.dart';
import 'Feed/PostModel.dart';
import 'GetX/ThemeController.dart';
import 'GetX/ThemeData.dart';
import 'GetX/WaterIntake1.dart';
import 'Default/Certificate.dart';
import 'Services/Services.dart';
import 'Share/ShareView.dart';
import 'UI/MobileNumber.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as MapBox;
import 'package:connectivity_plus/connectivity_plus.dart';
import 'UI/ProfileSelection.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
final RouteObserver<ModalRoute<void>> routeObserver = RouteObserver<ModalRoute<void>>();

void main() async {
  HttpOverrides.global = DevHttpOverrides();
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await Hive.initFlutter();
  Hive.registerAdapter(Post1Adapter());
  await Hive.openBox<Post1>('postsBox');

  // Open your box (box = storage)
  await Hive.openBox('offline_running');
  await Hive.openBox('offline_cycling');
  await Hive.openBox('offline_others'); // For generic challenges

  // Setup sync monitor
  startNetworkMonitor();

  MapBox.MapboxOptions.setAccessToken(
    'sk.eyJ1IjoiZWxldmFkbyIsImEiOiJjbWF3NmhncHcwYTZqMm1zYnBkemFiZzU4In0.g38tPTuK2UE8kh5swCp4Gg',
  );
  await PushNotificationService.setupInteractedMessage();
  await Services.init();
  await _checkColdStartMessage();();

  Get.put(FoodController());
  Get.put(ThemeController());
  Get.put(WaterIntakeController());
  final socketService = SocketService();
  final FoodController childController =Get.put(FoodController());
  final senderId = childController.childId.value;

  socketService.connectSocket(senderId);



  Widget initialScreen;

  try {
    initialScreen = await determineInitialScreenFromLink();
  } catch (e, stack) {
    print('❌ Error during deep link startup: $e\n$stack');
    initialScreen = NovaLoginScreen();
  }
  runApp(MyApp(initialScreen: initialScreen));
  configLoading();
  await getDeviceTokenAndStore();
}

void startNetworkMonitor() {
  Connectivity().onConnectivityChanged.listen((result) {
    if (result != ConnectivityResult.none) {
      print("🌐 Network available, syncing offline data...");
      syncOfflineData('offline_running', _createRunningFromMap);
      syncOfflineData('offline_cycling', _createCyclingFromMap);
      syncOfflineData('offline_others', _createGenericChallengeFromMap);
    }
  });
}

Future<void> _checkColdStartMessage() async {
  RemoteMessage? initialMessage =
  await FirebaseMessaging.instance.getInitialMessage();

  if (initialMessage != null) {
    print("📩 Cold start notification payload: ${initialMessage.data}");
    PushNotificationService.handleMessage(initialMessage, coldStart: true);
  } else {
    print("📭 No cold start message");
  }
}

Future<void> syncOfflineData(String boxName, Future<void> Function(Map<String, dynamic>) apiMethod) async {
  final box = Hive.box(boxName);

  // Copy keys to avoid "Concurrent modification" issues
  final keys = box.keys.toList();

  for (final key in keys) {
    final raw = box.get(key);
    if (raw == null) continue;

    final data = Map<String, dynamic>.from(raw);

    try {
      await apiMethod(data);
      await box.delete(key);
      print("✅ Synced & removed item from $boxName (key: $key)");
    } catch (e) {
      print("❌ Sync failed for $boxName (key: $key): $e");
      // Stop here, retry later
      break;
    }
  }
}

Future<void> _createRunningFromMap(Map<String, dynamic> data) async {
  try {
    print("inside the offline to online function");
    print("path"+data['postImage']);
    final imagePath = data['postImage'];

    // ✅ Upload local file if needed
    if (imagePath != null && !imagePath.toString().startsWith('http')) {
      final file = File(imagePath);
      if (await file.exists()) {
        try {
          var url = Uri.parse('${Services.baseURL}running/imageupload');
          var request = http.MultipartRequest('POST', url);

          request.files.add(
            await http.MultipartFile.fromPath('image', file.path),
          );

          var response = await request.send();
          if (response.statusCode == 200) {
            final responseBody = await response.stream.bytesToString();
            final jsonResponse = jsonDecode(responseBody);

            if (jsonResponse['ImageUploaded'] != null) {
              data['postImage'] = jsonResponse['ImageUploaded']; // ✅ replace with URL
              print("✅ Uploaded image, got URL: ${data['postImage']}");
            }
          } else {
            print('❌ Image upload failed: ${response.statusCode}');
          }
        } catch (e) {
          print('❌ Exception during image upload: $e');
        }
      } else {
        print("⚠️ Local image file not found: $imagePath");
        data['postImage'] = "empty"; // fallback so API won't break
      }
    }

    // ✅ Now call your backend API
    await Services.createRunning(
      childId: data['childId'],
      parentId: data['parentId'],
      date: data['date'],
      startTime: data['startTime'],
      distance: data['distance'],
      steps: data['steps'],
      endTime: data['endTime'],
      socialMediaLink: data['socialMediaLink'],
      isPosted: data['isPosted'],
      postImage: data['postImage'], // always URL or null
      mappingPoint: data['mappingPoint'],
      localId: data['localId'],
    );

    print("✅ Running record synced successfully");
  } catch (e) {
    print("❌ Error in _createRunningFromMap: $e");
  }
}

Future<void> _createCyclingFromMap(Map<String, dynamic> data) async {
  try {

    final imagePath = data['postImage'];

    // ✅ Upload local file if needed
    if (imagePath != null && !imagePath.toString().startsWith('http')) {
      final file = File(imagePath);
      if (await file.exists()) {
        try {
          var url = Uri.parse('${Services.baseURL}running/imageupload');
          var request = http.MultipartRequest('POST', url);

          request.files.add(
            await http.MultipartFile.fromPath('image', file.path),
          );

          var response = await request.send();
          if (response.statusCode == 200) {
            final responseBody = await response.stream.bytesToString();
            final jsonResponse = jsonDecode(responseBody);

            if (jsonResponse['ImageUploaded'] != null) {
              data['postImage'] = jsonResponse['ImageUploaded']; // ✅ replace local path with URL
              print("✅ Uploaded image, got URL: ${data['postImage']}");
            }
          } else {
            print('❌ Image upload failed: ${response.statusCode}');
          }
        } catch (e) {
          print('❌ Exception during image upload: $e');
        }
      } else {
        print("⚠️ Local image file not found: $imagePath");
        data['postImage'] = "empty"; // fallback so API won't break
      }
    }

    // ✅ Now call your backend API
    await Services.createCycling(
      childId: data['childId'],
      parentId: data['parentId'],
      date: data['date'],
      startTime: data['startTime'],
      distance: data['distance'],
      steps: data['steps'],
      endTime: data['endTime'],
      socialMediaLink: data['socialMediaLink'],
      isPosted: data['isPosted'],
      postImage: data['postImage'], // always URL or null
      mappingPoint: data['mappingPoint'],
      localId: data['localId'],
    );

    print("✅ Cycling record synced successfully");
  } catch (e) {
    print("❌ Error in _createCyclingFromMap: $e");
  }
}

Future<void> _createGenericChallengeFromMap(Map<String, dynamic> data) {
  return Services.createChallenge(data);
}

Future<Widget> determineInitialScreenFromLink() async {
  try {
    final appLinks = AppLinks();
    final Uri? initialUri = await appLinks.getInitialLink();
    if (initialUri != null) {
      print("Received deep link: $initialUri");

      final segments = initialUri.pathSegments;
      final query = initialUri.queryParameters;
      print("segments"+segments.toString());
      print("query"+query.toString());

      String postId = "";
      bool isRunning = false;

      if (segments.isNotEmpty && segments.first == "share") {
        if (query.containsKey("id")) {
          postId = query["id"] ?? "";
          isRunning = query["isRunning"]?.toLowerCase() == "true";
        } else if (segments.length == 3 && segments[1].toLowerCase() == "run") {
          postId = segments[2];
          isRunning = true;
        } else if (segments.length == 2) {
          postId = segments[1];
          isRunning = false;
        }
      }

      if (postId.isNotEmpty) {
        return ShareViewPage(postId: postId, isRunning: isRunning);
      }
    }

    // Fallback to normal app flow
    if (Services.pref.containsKey("parentId") &&
        Services.pref.containsKey("mobileno") &&
        Services.pref.getString("parentId") != null &&
        Services.pref.getString("mobileno") != null) {

      String? lastChildId = Services.pref.getString("lastChildId");

      if (lastChildId != null) {
        try {
          final childrenData =
          await Services.getChildren(Services.pref.getString("mobileno")!);

          final lastChild = childrenData.firstWhereOrNull((child) => child["_id"] == lastChildId);

          if (lastChild != null) {
            final FoodController controller = Get.find();
            final WaterIntakeController waterController = Get.find();

            controller.clearChild();
            controller.clearMyFoods();
            waterController.clearWaterData();

            controller.updateChild(
              newChildId: lastChild["_id"],
              newName: lastChild["name"],
              newUsername: lastChild["username"] ?? "",
              newAge: int.tryParse(lastChild["age"].toString()) ?? 0,
              newGender: lastChild["gender"],
              newHeight: lastChild["height"].toString(),
              newWeight: lastChild["weight"].toString(),
              newBmi: lastChild["bmi"].toString(),
              newImage: lastChild["image"] ?? "",
              newWaterTarget: int.tryParse(lastChild["waterInTakeTarget"].toString()) ?? 0,
            );

            return BottomNavigation(
              age: int.tryParse(lastChild["age"].toString()) ?? 0,
              gender: lastChild["gender"] == "Female" ? "Girls" : "Boys",
              bmi: lastChild["bmi"].toString(),
              childId: lastChild["_id"].toString(),
            );
          }
        } catch (e) {
          print("Error fetching children: $e");
        }
      }

      return ProfileSelectionScreen();
    } else {
      return NovaLoginScreen();
    }
  } catch (e, stack) {
    print("❌ Error in determineInitialScreenFromLink(): $e\n$stack");
    return NovaLoginScreen();
  }
}

Future <void> getDeviceTokenAndStore() async {
  String? deviceId = "";
  try {
    FirebaseMessaging messaging = FirebaseMessaging.instance;
    await messaging.requestPermission();
    deviceId = await messaging.getToken();
    print('deviceIdToken: $deviceId');

    if (deviceId != null) {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString('device_token', deviceId);
    }
  } catch (e) {
    print('Error getting device token: $e');
  }
}

void configLoading() {
  EasyLoading.instance
    ..displayDuration = const Duration(milliseconds: 2000)
    ..indicatorType = EasyLoadingIndicatorType.chasingDots
    ..loadingStyle = EasyLoadingStyle.custom
    ..indicatorSize = 50.0
    ..radius = 12.0
    ..progressColor = Colors.green
    ..backgroundColor = Colors.black.withOpacity(0.9)
    ..indicatorColor = Colors.green
    ..textColor = Colors.white
    ..maskColor = Colors.white.withOpacity(0.1)
    ..userInteractions = true
    ..dismissOnTap = false;
}

class MyApp extends StatefulWidget {
  final Widget initialScreen;
  const MyApp({super.key, required this.initialScreen});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final AppLinks _appLinks = AppLinks();

  @override
  void initState() {
    super.initState();
    _appLinks.uriLinkStream.listen((Uri? uri) {
      if (uri != null && uri.pathSegments.isNotEmpty) {
        print("Received deep link: $uri");

        final segments = uri.pathSegments;
        final query = uri.queryParameters;

        String postId = "";
        bool isRunning = false;

        if (segments.first == "share") {
          if (query.containsKey("id")) {
            // Format: /share?id=abc123&isRunning=true
            postId = query["id"] ?? "";
            isRunning = query["isRunning"]?.toLowerCase() == "true";
          } else if (segments.length == 3 && segments[1].toLowerCase() == "run") {
            // Format: /share/run/abc123
            postId = segments[2];
            isRunning = true;
          } else if (segments.length == 2) {
            // Format: /share/abc123
            postId = segments[1];
            isRunning = false;
          }
        }

        if (postId.isNotEmpty) {
          navigatorKey.currentState?.push(
            MaterialPageRoute(
              builder: (_) => ShareViewPage(
                postId: postId,
                isRunning: isRunning ,
              ),
            ),
          );
        }
      }
    });

  }

  @override
  Widget build(BuildContext context) {
    final ThemeController themeController = Get.find();

    return Obx(() => GetMaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'Mission 2040',
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: themeController.isDarkMode.value
          ? ThemeMode.dark
          : ThemeMode.light,
      navigatorObservers: [routeObserver],
      builder: (context, child) {
        child = ResponsiveWrapper.builder(
          BouncingScrollWrapper.builder(context, child!),
          maxWidth: 1200,
          minWidth: 450,
          defaultScale: true,
          breakpoints: [
            const ResponsiveBreakpoint.resize(450, name: MOBILE),
            const ResponsiveBreakpoint.autoScale(450, name: MOBILE),
            const ResponsiveBreakpoint.resize(700, name: TABLET),
            const ResponsiveBreakpoint.autoScale(700, name: TABLET),
            const ResponsiveBreakpoint.resize(1000, name: DESKTOP),
            const ResponsiveBreakpoint.autoScale(1000, name: DESKTOP),
          ],
        );
        child = EasyLoading.init()(context, child);
        return child;
      },
      home: widget.initialScreen,
    ));
  }
}
