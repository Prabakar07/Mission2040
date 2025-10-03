// import 'dart:convert';
// import 'dart:io';
// import 'package:dietplanner/Chat/chatScreen_test.dart';
// import 'package:dietplanner/Screens/WaterIntake.dart';
// import 'package:dietplanner/viewersProfile/viewersProfilePage.dart';
// import 'package:firebase_core/firebase_core.dart';
// import 'package:firebase_messaging/firebase_messaging.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_local_notifications/flutter_local_notifications.dart';
// import 'package:get/get.dart';
// import 'package:get/get_core/src/get_main.dart';
// import '../BottomNavigation/BottomNavigation.dart';
// import '../Feed/LikeCommentsNotification.dart';
// import '../GetX/GetXController.dart';
// import '../Screens/homeScreen.dart';
// import '../main.dart';
//
// class PushNotificationService {
//   static final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
//       FlutterLocalNotificationsPlugin();
//   final FoodController foodController = Get.put(FoodController());
//
//   PushNotificationService._();
//
//   static Future<void> setupInteractedMessage() async {
//     // Initialize Firebase
//     try {
//       Platform.isAndroid
//           ? await Firebase.initializeApp(
//               options: FirebaseOptions(
//                   apiKey: 'AIzaSyA-nppxulItcDbcMYw2gzHnCXPtfyOyjwE',
//                   appId: '1:445624875469:android:8334c71657a6fb6cb36c84',
//                   messagingSenderId: '445624875469',
//                   projectId: 'mission2040'))
//           : await Firebase.initializeApp();
//     } catch (e) {
//       print("Firebase initialization error: $e");
//     }
//
//     // Request permissions and set presentation options
//     await FirebaseMessaging.instance.requestPermission();
//     await FirebaseMessaging.instance
//         .setForegroundNotificationPresentationOptions(
//       alert: true,
//       badge: true,
//       sound: true,
//     );
//
//     // Create notification channel for Android
//     const AndroidNotificationChannel channel = AndroidNotificationChannel(
//       'high_importance_channel',
//       'High Importance Notifications',
//       importance: Importance.max,
//       enableVibration: true,
//       playSound: true,
//     );
//
//     await flutterLocalNotificationsPlugin
//         .resolvePlatformSpecificImplementation<
//             AndroidFlutterLocalNotificationsPlugin>()
//         ?.createNotificationChannel(channel);
//
//     // Initialize local notifications
//     const InitializationSettings initSettings = InitializationSettings(
//       android: AndroidInitializationSettings('@mipmap/ic_launcher'),
//     );
//
//     flutterLocalNotificationsPlugin.initialize(
//       initSettings,
//       onDidReceiveNotificationResponse: (response) async {
//         try {
//           if (response.payload != null && response.payload!.isNotEmpty) {
//             print("📌 Notification tapped with payload: ${response.payload}");
//             final data = jsonDecode(response.payload!) as Map<String, dynamic>;
//             _handleNavigation(data);
//           }
//         } catch (e) {
//           print("⚠️ Error handling notification response: $e");
//           _navigateToDefault();
//         }
//       },
//     );
//
//     // Handle initial message when app is launched from terminated state
//     FirebaseMessaging.instance
//         .getInitialMessage()
//         .then((RemoteMessage? message) async {
//       if (message != null) {
//         print(
//             "📌 App launched from terminated state with message: ${message.data}");
//         // Add delay to ensure app is fully initialized
//         await Future.delayed(const Duration(seconds: 1));
//         _handleNavigation(message.data);
//       }
//     });
//
//     // Handle when app is in background but not terminated
//     FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
//       print("📌 Message opened from background: ${message.data}");
//       _handleNavigation(message.data);
//     });
//
//     // Handle foreground messages
//     FirebaseMessaging.onMessage.listen((RemoteMessage message) {
//       print("📌 Foreground message received: ${message.data}");
//       RemoteNotification? notification = message.notification;
//       AndroidNotification? android = message.notification?.android;
//
//       if (notification != null && android != null) {
//         flutterLocalNotificationsPlugin.show(
//           notification.hashCode,
//           notification.title,
//           notification.body,
//           NotificationDetails(
//             android: AndroidNotificationDetails(
//               channel.id,
//               channel.name,
//               icon: android.smallIcon,
//               priority: Priority.high,
//             ),
//           ),
//           payload: jsonEncode(message.data),
//         );
//       }
//     });
//
//     // Get the token for testing
//     String? token = await FirebaseMessaging.instance.getToken();
//     print("FCM Token: $token");
//   }
//
//   static void _handleNavigation(Map<String, dynamic> data) {
//     try {
//       print("🔍 Handling notification data: $data");
//       print("📋 Available keys in data: ${data.keys.join(', ')}");
//
//       // Ensure navigation happens in the main isolate
//       WidgetsBinding.instance.addPostFrameCallback((_) {
//         _navigateBasedOnData(data);
//       });
//     } catch (e) {
//       print("⚠️ Error in navigation handling: $e");
//       _navigateToDefault();
//     }
//   }
//
//   static void _navigateBasedOnData(Map<String, dynamic> data) {
//     final key = data['key']?.toString().trim() ?? '';
//     final targetPage = data['targetPage']?.toString().trim() ?? '';
//     final type = data['type']?.toString().trim() ?? '';
//
//     if (key == 'NewFollowing' &&
//         targetPage == 'FollowerProfile' &&
//         data['_id'] != null &&
//         data['_id'].toString().isNotEmpty) {
//       print("👤 Navigating to ViewersProfilePage with userId: ${data['_id']}");
//       navigatorKey.currentState?.pushAndRemoveUntil(
//         MaterialPageRoute(
//           builder: (_) => ViewersProfilePage(
//             userId: data['_id'].toString(),
//             profileDetails: {},
//           ),
//         ),
//         (route) => false,
//       );
//     } else if (key == 'Liked Post' &&
//         targetPage == 'GetByIdPost' &&
//         data['_id'] != null &&
//         data['_id'].toString().isNotEmpty) {
//       print("🚀 Navigating to SinglePostViewPage with postId: ${data['_id']}");
//       navigatorKey.currentState?.pushAndRemoveUntil(
//         MaterialPageRoute(
//           builder: (_) => SinglePostViewPage(
//             postId: data['_id'].toString(),
//             isRunning: data['isRunning']?.toString().toLowerCase() == 'true',
//           ),
//         ),
//         (route) => false,
//       );
//     } else if (key == 'Commented on Post' &&
//         targetPage == 'GetByIdPost' &&
//         data['_id'] != null &&
//         data['_id'].toString().isNotEmpty) {
//       print(
//           "🚀 Navigating to SinglePostViewPage with postId: ${data['_id']} and opening comments");
//       navigatorKey.currentState?.pushAndRemoveUntil(
//         MaterialPageRoute(
//           builder: (_) => SinglePostViewPage(
//             postId: data['_id'].toString(),
//             isRunning: data['isRunning']?.toString().toLowerCase() == 'true',
//             showCommentsOnOpen: true,
//           ),
//         ),
//         (route) => false,
//       );
//     } else if (key == 'Water Page') {
//       print("💧 Navigating to WaterIntakePage");
//       navigatorKey.currentState?.pushAndRemoveUntil(
//         MaterialPageRoute(builder: (_) => WaterIntakePage()),
//         (route) => false,
//       );
//     } else if (type == "chat" &&
//         data['recipientId'] != null &&
//         data['senderId'] != null) {
//       print(
//           "💬 Navigating to ChatTest with recipientId: ${data['recipientId']}");
//
//       navigatorKey.currentState?.pushAndRemoveUntil(
//         MaterialPageRoute(
//           builder: (_) => ChatTest(
//             recipientId: data['senderId'].toString(),
//             imgepath: data['imgepath']?.toString() ?? "",
//             name: data['senderName']?.toString() ?? "Chat",
//           ),
//         ),
//         (route) => false,
//       );
//     } else {
//       print("ℹ️ No special handling, default navigation to BottomNavigation");
//       _navigateToDefault();
//     }
//   }
//
//   static void _navigateToDefault() {
//     print("🏠 Navigating to default BottomNavigation page");
//     final FoodController controller = Get.find<FoodController>();
//     navigatorKey.currentState?.pushAndRemoveUntil(
//       MaterialPageRoute(
//         builder: (_) => BottomNavigation(
//           index: 2,
//           age: controller.age.value,
//           gender: controller.gender.value,
//           bmi: controller.bmi.value,
//           childId: controller.childId.value,
//         ),
//       ),
//       (route) => false,
//     );
//   }
// }


///=======================================================================================================
// import 'dart:convert';
// import 'dart:io';
//
// import 'package:dietplanner/BottomNavigation/BottomNavigation.dart';
// import 'package:firebase_core/firebase_core.dart';
// import 'package:firebase_messaging/firebase_messaging.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_local_notifications/flutter_local_notifications.dart';
// import 'package:get/get.dart';
// import 'package:shared_preferences/shared_preferences.dart';
//
// import '../Chat/chatScreen_test.dart';
// import '../Feed/LikeCommentsNotification.dart';
// import '../GetX/GetXController.dart';
// import '../Screens/WaterIntake.dart';
// import '../viewersProfile/viewersProfilePage.dart';
//
//
// final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
//
// class PushNotificationService {
//   static final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
//   FlutterLocalNotificationsPlugin();
//
//   final FoodController foodController = Get.put(FoodController());
//
//   PushNotificationService._();
//
//   static Future<void> setupInteractedMessage() async {
//     try {
//       Platform.isAndroid
//           ? await Firebase.initializeApp(
//         options: const FirebaseOptions(
//           apiKey: 'AIzaSyA-nppxulItcDbcMYw2gzHnCXPtfyOyjwE',
//           appId: '1:445624875469:android:8334c71657a6fb6cb36c84',
//           messagingSenderId: '445624875469',
//           projectId: 'mission2040',
//         ),
//       )
//           : await Firebase.initializeApp();
//     } catch (e) {
//       print("⚠️ Firebase init error: $e");
//     }
//
//     await FirebaseMessaging.instance.requestPermission();
//     await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
//       alert: true,
//       badge: true,
//       sound: true,
//     );
//
//     const AndroidNotificationChannel channel = AndroidNotificationChannel(
//       'high_importance_channel',
//       'High Importance Notifications',
//       importance: Importance.max,
//       enableVibration: true,
//       playSound: true,
//     );
//
//     await flutterLocalNotificationsPlugin
//         .resolvePlatformSpecificImplementation<
//         AndroidFlutterLocalNotificationsPlugin>()
//         ?.createNotificationChannel(channel);
//
//     const InitializationSettings initSettings = InitializationSettings(
//       android: AndroidInitializationSettings('@mipmap/ic_launcher'),
//     );
//
//     flutterLocalNotificationsPlugin.initialize(
//       initSettings,
//       onDidReceiveNotificationResponse: (response) async {
//         try {
//           if (response.payload != null && response.payload!.isNotEmpty) {
//             print("📌 Notification tapped payload: ${response.payload}");
//             final data = jsonDecode(response.payload!) as Map<String, dynamic>;
//             _handleNavigation(data, fromColdStart: false);
//           }
//         } catch (e) {
//           print("⚠️ Error handling tap: $e");
//           _navigateToDefault(fromColdStart: false);
//         }
//       },
//     );
//
//     FirebaseMessaging.instance.getInitialMessage().then((message) async {
//       if (message != null) {
//         print("📌 Cold start message: ${message.data}");
//         await Future.delayed(const Duration(seconds: 1));
//         _handleNavigation(message.data, fromColdStart: true);
//       }
//     });
//
//     FirebaseMessaging.onMessageOpenedApp.listen((message) {
//       print("📌 Background opened: ${message.data}");
//       _handleNavigation(message.data, fromColdStart: false);
//     });
//
//     FirebaseMessaging.onMessage.listen((message) {
//       print("📌 Foreground message: ${message.data}");
//       final notif = message.notification;
//       final android = notif?.android;
//
//       if (notif != null && android != null) {
//         flutterLocalNotificationsPlugin.show(
//           notif.hashCode,
//           notif.title,
//           notif.body,
//           NotificationDetails(
//             android: AndroidNotificationDetails(
//               channel.id,
//               channel.name,
//               icon: android.smallIcon,
//               priority: Priority.high,
//             ),
//           ),
//           payload: jsonEncode(message.data),
//         );
//       }
//     });
//
//     final token = await FirebaseMessaging.instance.getToken();
//     print("🔑 FCM Token: $token");
//   }
//
//   static void _handleNavigation(Map<String, dynamic> data, {bool fromColdStart = false}) async {
//     try {
//       print("🔍 Handle navigation | data: $data | cold: $fromColdStart");
//
//       // 📝 Save debug payload for later inspection
//       final prefs = await SharedPreferences.getInstance();
//       await prefs.setString("last_fcm_payload", jsonEncode({
//         "data": data,
//         "fromColdStart": fromColdStart,
//         "timestamp": DateTime.now().toIso8601String(),
//       }));
//       print("💾 Saved last FCM payload to SharedPreferences");
//
//       WidgetsBinding.instance.addPostFrameCallback((_) {
//         _navigateBasedOnData(data, fromColdStart: fromColdStart);
//       });
//     } catch (e) {
//       print("⚠️ Nav error: $e");
//       _navigateToDefault(fromColdStart: fromColdStart);
//     }
//   }
//
//   static void handleMessage(RemoteMessage message, {bool coldStart = false}) {
//     print("📩 Handling message (cold: $coldStart): ${message.data}");
//     _navigateBasedOnData(message.data, fromColdStart: coldStart);
//   }
//   static void _navigateBasedOnData(Map<String, dynamic> data, {bool fromColdStart = false}) {
//     final key = data['key']?.toString().trim() ?? '';
//     final targetPage = data['targetPage']?.toString().trim() ?? '';
//     final type = data['type']?.toString().trim() ?? '';
//
//     void _goTo(Widget page) {
//       print("🚀 Navigating to: ${page.runtimeType} | cold: $fromColdStart");
//       if (fromColdStart) {
//         navigatorKey.currentState?.pushReplacement(
//           MaterialPageRoute(builder: (_) => page),
//         );
//       } else {
//         navigatorKey.currentState?.push(
//           MaterialPageRoute(builder: (_) => page),
//         );
//       }
//     }
//
//     if (key == 'NewFollowing' &&
//         targetPage == 'FollowerProfile' &&
//         data['_id']?.toString().isNotEmpty == true) {
//       print("🧭 Case: NewFollowing → ViewersProfilePage");
//       _goTo(ViewersProfilePage(
//         userId: data['_id'].toString(),
//         profileDetails: {},
//       ));
//     } else if ((key == 'Liked Post' || key == 'Commented on Post') &&
//         targetPage == 'GetByIdPost' &&
//         data['_id']?.toString().isNotEmpty == true) {
//       print("🧭 Case: Post Interaction → SinglePostViewPage");
//       _goTo(SinglePostViewPage(
//           postId: data['_id'].toString(),
//           isRunning: data['isRunning']?.toString().toLowerCase() == 'true',
//           showCommentsOnOpen: key == 'Commented on Post',
//         ),
//       );
//     } else if (key == 'Water Page') {
//       print("🧭 Case: Water Page → WaterIntakePage");
//       _goTo(WaterIntakePage());
//     } else if (type == "chat" &&
//         data['recipientId'] != null &&
//         data['senderId'] != null) {
//       print("🧭 Case: Chat → ChatTest");
//       _goTo(ChatTest(
//         recipientId: data['senderId'].toString(),
//         imgepath: data['imgepath']?.toString() ?? "",
//         name: data['senderName']?.toString() ?? "Chat",
//       ));
//     } else {
//       print("🧭 Case: Default → BottomNavigation");
//       _navigateToDefault(fromColdStart: fromColdStart);
//     }
//   }
//
//   static void _navigateToDefault({bool fromColdStart = false}) {
//     print("🏠 Default navigation to BottomNavigation | cold: $fromColdStart");
//     final controller = Get.find<FoodController>();
//     final page = BottomNavigation(
//       index: 0,
//       age: controller.age.value,
//       gender: controller.gender.value,
//       bmi: controller.bmi.value,
//       childId: controller.childId.value,
//     );
//
//     if (fromColdStart) {
//       navigatorKey.currentState?.pushReplacement(
//         MaterialPageRoute(builder: (_) => page),
//       );
//     } else {
//       navigatorKey.currentState?.push(
//         MaterialPageRoute(builder: (_) => page),
//       );
//     }
//   }
// }

///=======================================================================================
//
// import 'dart:convert';
// import 'dart:io';
//
// import 'package:dietplanner/BottomNavigation/BottomNavigation.dart';
// import 'package:firebase_core/firebase_core.dart';
// import 'package:firebase_messaging/firebase_messaging.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_local_notifications/flutter_local_notifications.dart';
// import 'package:get/get.dart';
// import 'package:shared_preferences/shared_preferences.dart';
//
// import '../Chat/chatScreen_test.dart';
// import '../Feed/LikeCommentsNotification.dart';
// import '../GetX/GetXController.dart';
// import '../Screens/WaterIntake.dart';
// import '../viewersProfile/viewersProfilePage.dart';
//
// final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
//
// class PushNotificationService {
//   static final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
//   FlutterLocalNotificationsPlugin();
//
//   final FoodController foodController = Get.put(FoodController());
//
//   PushNotificationService._();
//
//   static Future<void> setupInteractedMessage() async {
//     try {
//       Platform.isAndroid
//           ? await Firebase.initializeApp(
//         options: const FirebaseOptions(
//           apiKey: 'AIzaSyA-nppxulItcDbcMYw2gzHnCXPtfyOyjwE',
//           appId: '1:445624875469:android:8334c71657a6fb6cb36c84',
//           messagingSenderId: '445624875469',
//           projectId: 'mission2040',
//         ),
//       )
//           : await Firebase.initializeApp();
//     } catch (e) {
//       print("⚠️ Firebase init error: $e");
//     }
//
//     await FirebaseMessaging.instance.requestPermission();
//     await FirebaseMessaging.instance
//         .setForegroundNotificationPresentationOptions(
//       alert: true,
//       badge: true,
//       sound: true,
//     );
//
//     const AndroidNotificationChannel channel = AndroidNotificationChannel(
//       'high_importance_channel',
//       'High Importance Notifications',
//       importance: Importance.max,
//       enableVibration: true,
//       playSound: true,
//     );
//
//     await flutterLocalNotificationsPlugin
//         .resolvePlatformSpecificImplementation<
//         AndroidFlutterLocalNotificationsPlugin>()
//         ?.createNotificationChannel(channel);
//
//     const InitializationSettings initSettings = InitializationSettings(
//       android: AndroidInitializationSettings('@mipmap/ic_launcher'),
//     );
//
//     flutterLocalNotificationsPlugin.initialize(
//       initSettings,
//       onDidReceiveNotificationResponse: (response) async {
//         try {
//           if (response.payload != null && response.payload!.isNotEmpty) {
//             print("📌 Notification tapped payload: ${response.payload}");
//             final data = jsonDecode(response.payload!) as Map<String, dynamic>;
//             _handleNavigation(data, fromColdStart: false);
//           }
//         } catch (e) {
//           print("⚠️ Error handling tap: $e");
//           _navigateToDefault(fromColdStart: false);
//         }
//       },
//     );
//
//     FirebaseMessaging.instance.getInitialMessage().then((message) async {
//       if (message != null) {
//         print("📌 Cold start message: ${message.data}");
//         await Future.delayed(const Duration(milliseconds: 800));
//         _handleNavigation(message.data, fromColdStart: true);
//       }
//     });
//
//     FirebaseMessaging.onMessageOpenedApp.listen((message) {
//       print("📌 Background opened: ${message.data}");
//       _handleNavigation(message.data, fromColdStart: false);
//     });
//
//     FirebaseMessaging.onMessage.listen((message) {
//       print("📌 Foreground message: ${message.data}");
//       final notif = message.notification;
//       final android = notif?.android;
//
//       if (notif != null && android != null) {
//         flutterLocalNotificationsPlugin.show(
//           notif.hashCode,
//           notif.title,
//           notif.body,
//           NotificationDetails(
//             android: AndroidNotificationDetails(
//               channel.id,
//               channel.name,
//               icon: android.smallIcon,
//               priority: Priority.high,
//             ),
//           ),
//           payload: jsonEncode(message.data),
//         );
//       }
//     });
//
//     final token = await FirebaseMessaging.instance.getToken();
//     print("🔑 FCM Token: $token");
//   }
//
//
//   static void handleMessage(RemoteMessage message, {bool coldStart = false}) {
//     print("📩 Handling message (cold: $coldStart): ${message.data}");
//     _navigateBasedOnData(message.data, fromColdStart: coldStart);
//   }
//
//   // --- UNIVERSAL ENTRY ---
//   static void _handleNavigation(Map<String, dynamic> data,
//       {bool fromColdStart = false}) async {
//     try {
//       print("🔍 Handle navigation | data: $data | cold: $fromColdStart");
//
//       final prefs = await SharedPreferences.getInstance();
//       await prefs.setString(
//         "last_fcm_payload",
//         jsonEncode({
//           "data": data,
//           "fromColdStart": fromColdStart,
//           "timestamp": DateTime.now().toIso8601String(),
//         }),
//       );
//
//       if (fromColdStart) {
//         WidgetsBinding.instance.addPostFrameCallback((_) {
//           _navigateBasedOnData(data, fromColdStart: true);
//         });
//       } else {
//         _navigateBasedOnData(data, fromColdStart: false);
//       }
//     } catch (e) {
//       print("⚠️ Nav error: $e");
//       _navigateToDefault(fromColdStart: fromColdStart);
//     }
//   }
//
//   // --- DECISION MAKER ---
//   static void _navigateBasedOnData(Map<String, dynamic> data, {bool fromColdStart = false}) {
//     final key = data['key']?.toString().trim() ?? '';
//     final targetPage = data['targetPage']?.toString().trim() ?? '';
//     final type = data['type']?.toString().trim() ?? '';
//
//     void _goTo(Widget page) {
//       print("🚀 Navigating to: ${page.runtimeType} | cold: $fromColdStart");
//       if (fromColdStart) {
//         navigatorKey.currentState?.pushReplacement(
//           MaterialPageRoute(builder: (_) => page),
//         );
//       } else {
//         navigatorKey.currentState?.push(
//           MaterialPageRoute(builder: (_) => page),
//         );
//       }
//     }
//
//     if (key == 'NewFollowing' &&
//         targetPage == 'FollowerProfile' &&
//         data['_id']?.toString().isNotEmpty == true) {
//       print("🧭 Case: NewFollowing → ViewersProfilePage");
//       _goTo(ViewersProfilePage(
//         userId: data['_id'].toString(),
//         profileDetails: {},
//       ));
//     } else if ((key == 'Liked Post' || key == 'Commented on Post') &&
//         targetPage == 'GetByIdPost' &&
//         data['_id']?.toString().isNotEmpty == true) {
//       print("🧭 Case: Post Interaction → SinglePostViewPage");
//       _goTo(BottomNavigation(
//         index: 0,
//         initialPage: SinglePostViewPage(
//           postId: data['_id'].toString(),
//           isRunning: data['isRunning']?.toString().toLowerCase() == 'true',
//           showCommentsOnOpen: key == 'Commented on Post',
//         ),
//       ));
//     } else if (key == 'Water Page') {
//       print("🧭 Case: Water Page → WaterIntakePage");
//       _goTo(WaterIntakePage());
//     } else if (type == "chat" &&
//         data['recipientId'] != null &&
//         data['senderId'] != null) {
//       print("🧭 Case: Chat → ChatTest");
//       _goTo(ChatTest(
//         recipientId: data['senderId'].toString(),
//         imgepath: data['imgepath']?.toString() ?? "",
//         name: data['senderName']?.toString() ?? "Chat",
//       ));
//     } else {
//       print("🧭 Case: Default → BottomNavigation");
//       _navigateToDefault(fromColdStart: fromColdStart);
//     }
//   }
//
//   // --- FALLBACK ---
//   static void _navigateToDefault({bool fromColdStart = false}) {
//     print("🏠 Default navigation → BottomNavigation | cold: $fromColdStart");
//     final controller = Get.find<FoodController>();
//     final page = BottomNavigation(
//       index: 0,
//       age: controller.age.value,
//       gender: controller.gender.value,
//       bmi: controller.bmi.value,
//       childId: controller.childId.value,
//     );
//
//     if (fromColdStart) {
//       navigatorKey.currentState?.pushReplacement(
//         MaterialPageRoute(builder: (_) => page),
//       );
//     } else {
//       navigatorKey.currentState?.push(
//         MaterialPageRoute(builder: (_) => page),
//       );
//     }
//   }
// }
///
import 'dart:convert';
import 'dart:io';

import 'package:dietplanner/BottomNavigation/BottomNavigation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../Chat/chatScreen_test.dart';
import '../Feed/LikeCommentsNotification.dart';
import '../GetX/GetXController.dart';
import '../Screens/WaterIntake.dart';
import '../viewersProfile/viewersProfilePage.dart';


final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

class PushNotificationService {
  static final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
  FlutterLocalNotificationsPlugin();

  final FoodController foodController = Get.put(FoodController());

  PushNotificationService._();

  static Future<void> setupInteractedMessage() async {
    try {
      Platform.isAndroid
          ? await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: 'AIzaSyA-nppxulItcDbcMYw2gzHnCXPtfyOyjwE',
          appId: '1:445624875469:android:8334c71657a6fb6cb36c84',
          messagingSenderId: '445624875469',
          projectId: 'mission2040',
        ),
      )
          : await Firebase.initializeApp();
    } catch (e) {
      print("⚠️ Firebase init error: $e");
    }

    await FirebaseMessaging.instance.requestPermission();
    await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'high_importance_channel',
      'High Importance Notifications',
      importance: Importance.max,
      enableVibration: true,
      playSound: true,
    );

    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    const InitializationSettings initSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );

    flutterLocalNotificationsPlugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (response) async {
        try {
          if (response.payload != null && response.payload!.isNotEmpty) {
            print("📌 Notification tapped payload: ${response.payload}");
            final data = jsonDecode(response.payload!) as Map<String, dynamic>;
            _handleNavigation(data, fromColdStart: false);
          }
        } catch (e) {
          print("⚠️ Error handling tap: $e");
          _navigateToDefault(fromColdStart: false);
        }
      },
    );

    FirebaseMessaging.instance.getInitialMessage().then((message) async {
      if (message != null) {
        print("📌 Cold start message: ${message.data}");
        await Future.delayed(const Duration(seconds: 1));
        _handleNavigation(message.data, fromColdStart: true);
      }
    });

    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      print("📌 Background opened: ${message.data}");
      _handleNavigation(message.data, fromColdStart: false);
    });

    FirebaseMessaging.onMessage.listen((message) {
      print("📌 Foreground message: ${message.data}");
      final notif = message.notification;
      final android = notif?.android;

      if (notif != null && android != null) {
        flutterLocalNotificationsPlugin.show(
          notif.hashCode,
          notif.title,
          notif.body,
          NotificationDetails(
            android: AndroidNotificationDetails(
              channel.id,
              channel.name,
              icon: android.smallIcon,
              priority: Priority.high,
            ),
          ),
          payload: jsonEncode(message.data),
        );
      }
    });

    final token = await FirebaseMessaging.instance.getToken();
    print("🔑 FCM Token: $token");
  }

  static void _handleNavigation(Map<String, dynamic> data, {bool fromColdStart = false}) async {
    try {
      print("🔍 Handle navigation | data: $data | cold: $fromColdStart");

      // 📝 Save debug payload for later inspection
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString("last_fcm_payload", jsonEncode({
        "data": data,
        "fromColdStart": fromColdStart,
        "timestamp": DateTime.now().toIso8601String(),
      }));
      print("💾 Saved last FCM payload to SharedPreferences");

      WidgetsBinding.instance.addPostFrameCallback((_) {
        _navigateBasedOnData(data, fromColdStart: fromColdStart);
      });
    } catch (e) {
      print("⚠️ Nav error: $e");
      _navigateToDefault(fromColdStart: fromColdStart);
    }
  }
  static void handleMessage(RemoteMessage message, {bool coldStart = false}) {
    print("📩 Handling message (cold: $coldStart): ${message.data}");
    _navigateBasedOnData(message.data, fromColdStart: coldStart);
  }
  static void _navigateBasedOnData(Map<String, dynamic> data, {bool fromColdStart = false}) {
    final key = data['key']?.toString().trim() ?? '';
    final targetPage = data['targetPage']?.toString().trim() ?? '';
    final type = data['type']?.toString().trim() ?? '';

    Future <void> _goTo(Widget page, {bool coldStart = false}) async{
      print("🚀 Navigating to: ${page.runtimeType} | cold: $fromColdStart");
      if (fromColdStart) {
        await Future.delayed(const Duration(milliseconds: 500));

        // navigatorKey.currentState?.pushReplacement(
        //   MaterialPageRoute(builder: (_) => page),
        // );
        Get.to(() => page);
      } else {
        // navigatorKey.currentState?.push(
        //   MaterialPageRoute(builder: (_) => page),
        // );
        Get.to(() => page);
      }
    }

    if (key == 'NewFollowing' &&
        targetPage == 'FollowerProfile' &&
        data['_id']?.toString().isNotEmpty == true) {
      print("🧭 Case: NewFollowing → ViewersProfilePage");
      _goTo(ViewersProfilePage(
        userId: data['_id'].toString(),
        profileDetails: {},
      ));
    } else if ((key == 'Liked Post' || key == 'Commented on Post') &&
        targetPage == 'GetByIdPost' &&
        data['_id']?.toString().isNotEmpty == true) {
      print("🧭 Case: Post Interaction → SinglePostViewPage");
      _goTo(BottomNavigation(
        index: 0,
        initialPage: SinglePostViewPage(
          postId: data['_id'].toString(),
          isRunning: data['isRunning']?.toString().toLowerCase() == 'true',
          showCommentsOnOpen: key == 'Commented on Post',
        ),
      ));
    } else if (key == 'Water Page') {
      print("🧭 Case: Water Page → WaterIntakePage");
      _goTo(WaterIntakePage());
    } else if (type == "chat" &&
        data['recipientId'] != null &&
        data['senderId'] != null) {
      print("🧭 Case: Chat → ChatTest");
      _goTo(ChatTest(
        recipientId: data['senderId'].toString(),
        imgepath: data['imgepath']?.toString() ?? "",
        name: data['senderName']?.toString() ?? "Chat",
      ));
    } else {
      print("🧭 Case: Default → BottomNavigation");
      _navigateToDefault(fromColdStart: fromColdStart);
    }
  }

  static void _navigateToDefault({bool fromColdStart = false}) {
    print("🏠 Default navigation to BottomNavigation | cold: $fromColdStart");
    final controller = Get.find<FoodController>();
    final page = BottomNavigation(
      index: 2,
      age: controller.age.value,
      gender: controller.gender.value,
      bmi: controller.bmi.value,
      childId: controller.childId.value,
    );

    if (fromColdStart) {
      Get.offAll(() => page); // ✅ replaces entire stack
    } else {
      Get.to(() => page); // ✅ pushes normally
    }
  }
}
