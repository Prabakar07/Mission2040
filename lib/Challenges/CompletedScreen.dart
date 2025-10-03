// import 'package:audioplayers/audioplayers.dart';
// import 'package:dietplanner/BottomNavigation/BottomNavigation.dart';
// import 'package:dietplanner/Challenges/PerformChallenge.dart';
// import 'package:dietplanner/Challenges/PerformPlank.dart';
// import 'package:flutter/cupertino.dart';
// import 'package:flutter/material.dart';
// import 'package:confetti/confetti.dart';
// import 'package:flutter_easyloading/flutter_easyloading.dart';
// import 'package:get/get.dart';
// import 'dart:math';
// import 'package:get/get_core/src/get_main.dart';
// import 'package:hive/hive.dart';
// import '../GetX/GetXController.dart';
// import '../MapBox/Map31_1.dart';
// import '../Services/Services.dart';
// import 'Intro/Introduction.dart';
// import 'Intro/PlankIntro.dart';
// import 'Intro/PullUpIntro.dart';
// import 'Intro/RunningIntro.dart';
// import 'Intro/SquatIntro.dart';
//
// class ChallengeCompletedPage extends StatefulWidget {
//   final String name;
//   final String top;
//   final String temp_id;
//   final String current;
//   final String runningId;
//   final String steps;
//   final String endTime;
//   final String startTime;
//   final String date;
//   final String socialMediaLink;
//   final String image;
//   final List map;
//
//
//   const ChallengeCompletedPage({
//     super.key,
//     required this.name,
//     required this.top,
//     this.temp_id = "",
//     required this.current,
//
//     this.runningId = "",
//     this.steps = "",
//     this.endTime = "",
//     this.startTime = "",
//     this.date = "",
//     this.socialMediaLink = "",
//     this.image = "",
//     this.map = const [],
//   });
//
//   @override
//   _ChallengeCompletedPageState createState() => _ChallengeCompletedPageState();
// }
//
// class _ChallengeCompletedPageState extends State<ChallengeCompletedPage> {
//
//   late ConfettiController _topConfettiController;
//   final AudioPlayer _audioPlayer = AudioPlayer();
//   bool _isSaving = false;
//
//   @override
//   void initState() {
//     super.initState();
//     // Confetti from top
//     _topConfettiController = ConfettiController(duration: Duration(seconds: 1));
//     _topConfettiController.play();
//     _playNotificationSound();
//   }
//
//   void _playNotificationSound() async {
//     try {
//       await _audioPlayer
//           .play(AssetSource('completedSound.mp3')); // Play order sound
//     } catch (e) {
//       print("Error playing notification sound: $e");
//     }
//   }
//
//   @override
//   void dispose() {
//     _topConfettiController.dispose();
//     super.dispose();
//   }
//
//   Future<void> _saveToHive(String boxName, Map<String, dynamic> data) async {
//     final box = Hive.box(boxName);
//     final exists = box.values.any((item) => item["localId"] == data["localId"]);
//     if (!exists) {
//       await box.add(data);
//       print("📦 Saved offline: ${data['localId']}");
//     } else {
//       print("⚠️ Skipped duplicate localId: ${data['localId']}");
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final FoodController controller = Get.find();
//     return WillPopScope(
//       onWillPop: () {
//         showDialog(
//           context: context,
//           builder: (context) => AlertDialog(
//             backgroundColor: Theme.of(context).cardColor,
//             shape:
//             RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
//             title: Row(
//               children: [
//                 Icon(Icons.refresh_rounded, color: Colors.redAccent, size: 30),
//                 SizedBox(width: 10),
//                 Text(
//                   "Exit Challenge?",
//                   style: TextStyle(
//                     fontWeight: FontWeight.bold,
//                     fontSize: 18,
//                     color: Theme.of(context).primaryColor,
//                   ),
//                 ),
//               ],
//             ),
//             content: Text(
//               "This will discard your current progress.\nAre you sure you want to exit the streak?",
//               style: TextStyle(
//                   fontSize: 16, color: Theme.of(context).primaryColor),
//             ),
//             actions: [
//               TextButton(
//                 onPressed: () => Navigator.of(context).pop(),
//                 child: Text("Cancel", style: TextStyle(color: Colors.grey)),
//               ),
//               ElevatedButton(
//                 style: ElevatedButton.styleFrom(
//                   backgroundColor: Colors.redAccent,
//                   shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(10)),
//                 ),
//                 onPressed: () {
//                   Navigator.of(context).pop(); // Close dialog first
//                   Get.offAll(
//                         () => BottomNavigation(
//                       index: 2,
//                       age: controller.age.value,
//                       gender: controller.gender.value,
//                       bmi: controller.bmi.value,
//                       childId: controller.childId.value,
//                     ),
//                   );
//                 },
//                 child: Text(
//                   "Exit",
//                   style: TextStyle(
//                     fontWeight: FontWeight.bold,
//                     color: Colors.white,
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         );
//         return Future.value(false);
//       },
//       child: Scaffold(
//         appBar: AppBar(
//           leading: IconButton(
//             onPressed: () {
//               showDialog(
//                 context: context,
//                 builder: (context) => AlertDialog(
//                   backgroundColor: Theme.of(context).cardColor,
//                   shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(20)),
//                   title: Row(
//                     children: [
//                       Icon(Icons.refresh_rounded,
//                           color: Colors.redAccent, size: 30),
//                       SizedBox(width: 10),
//                       Text(
//                         "Exit Challenge?",
//                         style: TextStyle(
//                           fontWeight: FontWeight.bold,
//                           fontSize: 18,
//                           color: Theme.of(context).primaryColor,
//                         ),
//                       ),
//                     ],
//                   ),
//                   content: Text(
//                     "This will discard your current progress.\nAre you sure you want to exit the streak?",
//                     style: TextStyle(
//                         fontSize: 16, color: Theme.of(context).primaryColor),
//                   ),
//                   actions: [
//                     TextButton(
//                       onPressed: () => Navigator.of(context).pop(),
//                       child:
//                       Text("Cancel", style: TextStyle(color: Colors.grey)),
//                     ),
//                     ElevatedButton(
//                       style: ElevatedButton.styleFrom(
//                         backgroundColor: Colors.redAccent,
//                         shape: RoundedRectangleBorder(
//                             borderRadius: BorderRadius.circular(10)),
//                       ),
//                       onPressed: () {
//                         Navigator.of(context).pop(); // Close dialog first
//                         Get.offAll(
//                               () => BottomNavigation(
//                             index: 2,
//                             age: controller.age.value,
//                             gender: controller.gender.value,
//                             bmi: controller.bmi.value,
//                             childId: controller.childId.value,
//                           ),
//                         );
//                       },
//                       child: Text(
//                         "Exit",
//                         style: TextStyle(
//                           fontWeight: FontWeight.bold,
//                           color: Colors.white,
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//               );
//             },
//             icon: Icon(CupertinoIcons.back),
//           ),
//           backgroundColor: Colors.transparent, // Make app bar transparent
//           elevation: 0, // Remove shadow
//         ),
//         extendBodyBehindAppBar: true, // Extend body behind app bar
//         backgroundColor:
//         Colors.transparent, // Ensure scaffold background is transparent
//         body: Container(
//           decoration: BoxDecoration(
//             image: DecorationImage(
//               image: AssetImage(
//                   'assets/${widget.name}1.png'), // Use the challenge-specific image
//               fit: BoxFit.cover, // Cover the entire screen
//               colorFilter: ColorFilter.mode(
//                   Colors.black.withOpacity(
//                       0.5), // Optional: Add a slight tint for readability
//                   BlendMode.xor
//               ),
//             ),
//           ),
//           child: Stack(
//             children: [
//
//               Positioned(
//                 bottom: 0, // Position it above the button gradient
//                 left: 0,
//                 right: 0,
//                 child: Container(
//                   height: MediaQuery.of(context).size.height*1, // Adjust height to cover the area between text and buttons
//                   decoration: BoxDecoration(
//                     gradient: LinearGradient(
//                       begin: Alignment.center,
//                       end: Alignment.bottomCenter,
//                       colors: [
//                         Colors.black.withOpacity(0.0),
//                         Colors.black.withOpacity(0.5),// Less opaque at the top
//                         Colors.black.withOpacity(0.8),// Less opaque at the top
//                         Colors.black.withOpacity(0.9),
//                         Colors.black.withOpacity(1.0), // Slightly darker at the bottom
//                       ],
//                     ),
//                   ),
//                 ),
//               ),
//               Positioned(
//                 bottom: 10, // Position it above the button gradient
//                 left: 0,
//                 right: 0,
//                 child: Center(
//                   child: Padding(
//                     padding:  EdgeInsets.only(bottom:90),
//                     child: Container(
//                       width: MediaQuery.of(context).size.width*1,
//                       decoration: BoxDecoration(
//                         gradient: LinearGradient(
//                           begin: Alignment.bottomCenter,
//                           end: Alignment.bottomCenter,
//                           colors: [
//                             Colors.transparent,
//                             Theme.of(context)
//                                 .cardColor
//                                 .withOpacity(0.9), // Blend with background
//                           ],
//                         ),
//                       ),
//                       child: Column(
//                         mainAxisAlignment: MainAxisAlignment.end,
//                         children: [
//                           // Image.asset(
//                           //   'assets/${widget.name}.png', // Display the image again for emphasis (optional)
//                           //   height: 200, // Adjust height as needed
//                           //   fit: BoxFit.contain,
//                           // ),
//                           SizedBox(height: 20),
//                           Text(
//                             "${widget.name.toUpperCase()} CHALLENGE",
//                             style: TextStyle(
//                                 color: Colors.white,
//                                 fontWeight: FontWeight.bold,
//                                 fontSize: 24),
//                           ),
//                           SizedBox(height: 10),
//                           Text(
//                             "CHALLENGE COMPLETED!",
//                             style: TextStyle(
//                                 color: Colors.white,
//                                 fontSize: 22,
//                                 fontWeight: FontWeight.bold),
//                           ),
//                           SizedBox(height: 20),
//                           Text(
//                             "${widget.current} ${widget.name == "Plank" ? "Seconds" : widget.name == "Running" ? "km" :widget.name == "Skipping" ? "Skips":widget.name == "Cycling" ? "m" : "Reps"}",
//                             style: TextStyle(
//                                 color: Colors.white,
//                                 fontSize: 36,
//                                 fontWeight: FontWeight.bold),
//                           ),
//                           SizedBox(height: 40),
//                           SizedBox(
//                             width: 280,
//                             height: 65,
//                             child: ElevatedButton(
//                               style: ElevatedButton.styleFrom(
//                                 shape: RoundedRectangleBorder(
//                                   borderRadius: BorderRadius.circular(8),
//                                 ),
//                                 backgroundColor: Theme.of(context).primaryColor,
//                               ),
//                               onPressed: () {
//                                 showDialog(
//                                   context: context,
//                                   builder: (context) => AlertDialog(
//                                     backgroundColor: Theme.of(context).cardColor,
//                                     shape: RoundedRectangleBorder(
//                                         borderRadius: BorderRadius.circular(20)),
//                                     title: Row(
//                                       children: [
//                                         Icon(Icons.refresh_rounded,
//                                             color: Colors.redAccent, size: 30),
//                                         SizedBox(width: 10),
//                                         Text(
//                                           "Restart Challenge?",
//                                           style: TextStyle(
//                                             fontWeight: FontWeight.bold,
//                                             fontSize: 18,
//                                             color: Theme.of(context).primaryColor,
//                                           ),
//                                         ),
//                                       ],
//                                     ),
//                                     content: Text(
//                                       "This will discard your current progress and start over.\nAre you sure you want to restart the streak?",
//                                       style: TextStyle(
//                                           fontSize: 16,
//                                           color: Theme.of(context).primaryColor),
//                                     ),
//                                     actions: [
//                                       TextButton(
//                                         onPressed: () => Navigator.of(context).pop(),
//                                         child: Text("Cancel",
//                                             style: TextStyle(color: Colors.grey)),
//                                       ),
//                                       ElevatedButton(
//                                         style: ElevatedButton.styleFrom(
//                                           backgroundColor: Colors.redAccent,
//                                           shape: RoundedRectangleBorder(
//                                               borderRadius: BorderRadius.circular(10)),
//                                         ),
//                                         onPressed: () {
//                                           Navigator.of(context)
//                                               .pop(); // Close dialog first
//                                           if (widget.name == "Running") {
//                                             Get.offAll(() => RunningTrackerScreen());
//                                           } else if (widget.name == "Plank") {
//                                             Get.offAll(() => PerformPlankPage(
//                                               name: widget.name,
//                                               top: widget.top,
//                                             ));
//                                           } else {
//                                             Get.offAll(() => PerformChallengePage(
//                                               name: widget.name,
//                                               top: widget.top,
//                                             ));
//                                           }
//                                         },
//                                         child: Text(
//                                           "Restart",
//                                           style: TextStyle(
//                                             fontWeight: FontWeight.bold,
//                                             color: Colors.white,
//                                           ),
//                                         ),
//                                       ),
//                                     ],
//                                   ),
//                                 );
//                               },
//                               child: Text(
//                                 "Restart the streak",
//                                 style: TextStyle(
//                                   fontSize: 16,
//                                   color: Theme.of(context).scaffoldBackgroundColor,
//                                   fontWeight: FontWeight.bold,
//                                 ),
//                               ),
//                             ),
//                           ),
//                           SizedBox(height: 20),
//                         ],
//                       ),
//                     ),
//                   ),
//                 ),
//               ),
//               // Gradient overlay to blend buttons
//               Positioned(
//                 bottom: 0,
//                 left: 0,
//                 right: 0,
//                 child: Container(
//                   height: 120, // Adjust height to cover the buttons area
//                   decoration: BoxDecoration(
//                     gradient: LinearGradient(
//                       begin: Alignment.bottomCenter,
//                       end: Alignment.bottomCenter,
//                       colors: [
//                         Colors.transparent,
//                         Theme.of(context)
//                             .cardColor
//                             .withOpacity(0.9), // Blend with background
//                       ],
//                     ),
//                   ),
//                   child: Padding(
//                     padding: const EdgeInsets.all(10.0),
//                     child: Row(
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       children: [
//                         Expanded(
//                           child: Container(
//                             height: 70,
//                             margin: EdgeInsets.only(right: 8),
//                             decoration: BoxDecoration(
//                               gradient: LinearGradient(
//                                 colors: [Color(0xFF9BB9FD), Color(0xFF5574CC)],
//                                 begin: Alignment.topLeft,
//                                 end: Alignment.bottomRight,
//                               ),
//                               borderRadius: BorderRadius.circular(16),
//                               boxShadow: [
//                                 BoxShadow(
//                                   color: Colors.purple.withOpacity(0.3),
//                                   blurRadius: 12,
//                                   offset: Offset(0, 6),
//                                 ),
//                               ],
//                             ),
//                             child: InkWell(
//                               borderRadius: BorderRadius.circular(16),
//                               onTap: () async {
//                                 if (_isSaving) return; // 🚫 Prevent multiple presses
//                                 setState(() {
//                                   _isSaving = true;
//                                 });
//
//                                 try {
//                                   EasyLoading.show(status: "Saving...");
//
//                                   final FoodController controller = Get.find();
//                                   var currentChild = controller.childId.value;
//                                   var parentId = Services.pref.getString("parentId");
//
//                                   if (widget.name == "Running") {
//                                     print("Posting to Public: Running");
//                                     try {
//                                       await Services.createRunning(
//                                         childId: currentChild,
//                                         parentId: parentId ?? "",
//                                         date: widget.date,
//                                         startTime: widget.startTime,
//                                         distance: widget.current,
//                                         steps: widget.steps,
//                                         endTime: widget.endTime,
//                                         socialMediaLink: widget.socialMediaLink,
//                                         isPosted: "Draft",
//                                         postImage: widget.image,
//                                         mappingPoint: widget.map,
//                                         localId: widget.temp_id,
//                                       );
//                                     } catch (e) {
//                                       print("📦 Saving challenge to Hive (Offline): $e");
//                                       await _saveToHive("offline_running", {
//                                         "childId": currentChild,
//                                         "parentId": parentId ?? "",
//                                         "date": widget.date,
//                                         "startTime": widget.startTime,
//                                         "distance": widget.current,
//                                         "steps": widget.steps,
//                                         "endTime": widget.endTime,
//                                         "socialMediaLink": widget.socialMediaLink,
//                                         "isPosted": "Draft",
//                                         "postImage": widget.image,
//                                         "mappingPoint": widget.map,
//                                         "localId": widget.temp_id
//                                       });
//                                     }
//                                   }
//                                   else if (widget.name == "Cycling") {
//                                     print("Posting to Public: Cycling");
//                                     try {
//                                       await Services.createCycling(
//                                         childId: currentChild,
//                                         parentId: parentId ?? "",
//                                         date: widget.date,
//                                         startTime: widget.startTime,
//                                         distance: widget.current,
//                                         steps: widget.steps,
//                                         endTime: widget.endTime,
//                                         socialMediaLink: widget.socialMediaLink,
//                                         isPosted: "Draft",
//                                         postImage: widget.image,
//                                         mappingPoint: widget.map,
//                                         localId: widget.temp_id,
//                                       );
//                                     } catch (e) {
//                                       print("📦 Saving challenge to Hive (Offline): $e");
//                                       await _saveToHive("offline_cycling", {
//                                         "childId": currentChild,
//                                         "parentId": parentId ?? "",
//                                         "date": widget.date,
//                                         "startTime": widget.startTime,
//                                         "distance": widget.current,
//                                         "steps": widget.steps,
//                                         "endTime": widget.endTime,
//                                         "socialMediaLink": widget.socialMediaLink,
//                                         "isPosted": "Draft",
//                                         "postImage": widget.image,
//                                         "mappingPoint": widget.map,
//                                         "localId": widget.temp_id,
//                                       });
//                                     }
//                                   }
//                                   else {
//                                     print("Posting to Public: ${widget.name}");
//                                     var input = {
//                                       "challengeType": widget.name,
//                                       "count": widget.current,
//                                       "childId": currentChild,
//                                       "parentId": parentId,
//                                       "youtubelink": "",
//                                       "datetime": DateTime.now().toIso8601String(),
//                                       "isPosted": "Draft",
//                                     };
//                                     try {
//                                       await Services.createChallenge(input);
//                                     } catch (e) {
//                                       print("📦 Saving challenge to Hive (Offline): $e");
//                                       final box = Hive.box("offline_others");
//                                       await box.add(input);
//                                     }
//                                   }
//
//                                   EasyLoading.dismiss();
//
//                                   // ✅ Navigate only once after saving
//                                   Get.offAll(
//                                         () => BottomNavigation(
//                                       index: 2,
//                                       age: controller.age.value,
//                                       gender: controller.gender.value,
//                                       bmi: controller.bmi.value,
//                                       childId: controller.childId.value,
//                                     ),
//                                   );
//                                 } finally {
//                                   // ✅ Reset only after everything finishes
//                                   if (mounted) {
//                                     setState(() {
//                                       _isSaving = false;
//                                     });
//                                   }
//                                 }
//                               },
//
//                               child: Center(
//                                 child: Text(
//                                   "Save and Finish",
//                                   style: TextStyle(
//                                     color: Colors.white,
//                                     fontSize: 17,
//                                     fontWeight: FontWeight.w600,
//                                     letterSpacing: 0.5,
//                                   ),
//                                 ),
//                               ),
//                             ),
//                           ),
//                         ),
//                         Expanded(
//                           child: Container(
//                             height: 70,
//                             decoration: BoxDecoration(
//                               gradient: LinearGradient(
//                                 colors: [Color(0xFF64DD17), Color(0xFF00C853)],
//                                 begin: Alignment.centerLeft,
//                                 end: Alignment.centerRight,
//                               ),
//                               borderRadius: BorderRadius.circular(16),
//                               boxShadow: [
//                                 BoxShadow(
//                                   color: Colors.green.withOpacity(0.3),
//                                   blurRadius: 12,
//                                   offset: Offset(0, 6),
//                                 ),
//                               ],
//                             ),
//                             child: InkWell(
//                               borderRadius: BorderRadius.circular(16),
//                               onTap: () async {
//                                 if (_isSaving) return; // 🚫 Prevent multiple presses
//                                 _isSaving = true;
//
//                                 try {
//                                   EasyLoading.show(status: "Saving...");
//
//                                   final FoodController controller = Get.find();
//                                   var currentChild = controller.childId.value;
//                                   var parentId = Services.pref.getString("parentId");
//
//                                   if (widget.name == "Running") {
//                                     print("Posting Running");
//                                     try {
//                                       await Services.createRunning(
//                                         childId: currentChild,
//                                         parentId: parentId ?? "",
//                                         date: widget.date,
//                                         startTime: widget.startTime,
//                                         distance: widget.current,
//                                         steps: widget.steps,
//                                         endTime: widget.endTime,
//                                         socialMediaLink: widget.socialMediaLink,
//                                         isPosted: "Posted",
//                                         postImage: widget.image,
//                                         mappingPoint: widget.map,
//                                         localId: widget.temp_id,
//                                       );
//                                     } catch (e) {
//                                       await _saveToHive("offline_running", {
//                                         "childId": currentChild,
//                                         "parentId": parentId ?? "",
//                                         "date": widget.date,
//                                         "startTime": widget.startTime,
//                                         "distance": widget.current,
//                                         "steps": widget.steps,
//                                         "endTime": widget.endTime,
//                                         "socialMediaLink": widget.socialMediaLink,
//                                         "isPosted": "Posted",
//                                         "postImage": widget.image,
//                                         "mappingPoint": widget.map,
//                                         "localId": widget.temp_id,
//                                       });
//                                     }
//                                   } else if (widget.name == "Cycling") {
//                                     print("Posting Cycling");
//                                     try {
//                                       await Services.createCycling(
//                                         childId: currentChild,
//                                         parentId: parentId ?? "",
//                                         date: widget.date,
//                                         startTime: widget.startTime,
//                                         distance: widget.current,
//                                         steps: widget.steps,
//                                         endTime: widget.endTime,
//                                         socialMediaLink: widget.socialMediaLink,
//                                         isPosted: "Posted",
//                                         postImage: widget.image,
//                                         mappingPoint: widget.map,
//                                         localId: widget.temp_id,
//                                       );
//                                     } catch (e) {
//                                       await _saveToHive("offline_cycling", {
//                                         "childId": currentChild,
//                                         "parentId": parentId ?? "",
//                                         "date": widget.date,
//                                         "startTime": widget.startTime,
//                                         "distance": widget.current,
//                                         "steps": widget.steps,
//                                         "endTime": widget.endTime,
//                                         "socialMediaLink": widget.socialMediaLink,
//                                         "isPosted": "Posted",
//                                         "postImage": widget.image,
//                                         "mappingPoint": widget.map,
//                                         "localId": widget.temp_id,
//                                       });
//                                     }
//                                   } else {
//                                     print("Posting Challenge: ${widget.name}");
//                                     var input = {
//                                       "challengeType": widget.name,
//                                       "count": widget.current,
//                                       "childId": currentChild,
//                                       "parentId": parentId,
//                                       "youtubelink": "",
//                                       "datetime": DateTime.now().toIso8601String(),
//                                       "isPosted": "Posted",
//                                     };
//                                     try {
//                                       await Services.createChallenge(input);
//                                     } catch (e) {
//                                       final box = Hive.box("offline_others");
//                                       await box.add(input);
//                                     }
//                                   }
//
//                                   EasyLoading.dismiss();
//                                   Get.offAll(() => BottomNavigation(
//                                     index: 2,
//                                     age: controller.age.value,
//                                     gender: controller.gender.value,
//                                     bmi: controller.bmi.value,
//                                     childId: controller.childId.value,
//                                   ));
//                                 } finally {
//                                   // ✅ Always reset
//                                   _isSaving = false;
//                                 }
//                               },
//
//                               child: Center(
//                                 child: Text(
//                                   "Post",
//                                   style: TextStyle(
//                                     color: Colors.white,
//                                     fontSize: 17,
//                                     fontWeight: FontWeight.w600,
//                                     letterSpacing: 0.5,
//                                   ),
//                                 ),
//                               ),
//                             ),
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//               ),
//               // Confetti from Top
//               Positioned(
//                 top: 0,
//                 left:0,
//                 right: 0,
//                 child: Align(
//                   alignment: Alignment.topCenter,
//                   child: ConfettiWidget(
//                     confettiController: _topConfettiController,
//                     blastDirectionality: BlastDirectionality.explosive,
//                     numberOfParticles: 10, // 🔽 Fewer particles
//                     gravity: 0.7, // 🔼 Higher gravity = shorter travel
//                     emissionFrequency: 0.02, // 🔽 Slows emission rate (optional for continuous)
//                     maxBlastForce: 10, // 🔽 Lower blast force = shorter distance
//                     minBlastForce: 5,  // 🔽 Minimum blast force also reduced
//                     shouldLoop: false,
//                     colors: [
//                       Colors.blue,
//                       Colors.yellow,
//                       Colors.red,
//                       Colors.green
//                     ],
//                     createParticlePath: (size) => _drawStarPath(),
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
//
//   // Custom Star Shape for Confetti
//   Path _drawStarPath() {
//     const double starRadius = 10;
//     const int points = 5;
//     final double angle = (pi * 2) / points;
//     Path path = Path();
//     for (int i = 0; i < points; i++) {
//       double x = starRadius * cos(angle * i);
//       double y = starRadius * sin(angle * i);
//       if (i == 0) {
//         path.moveTo(x, y);
//       } else {
//         path.lineTo(x, y);
//       }
//     }
//     path.close();
//     return path;
//   }
//
//   Widget getTargetIntroPage(String name) {
//     switch (name) {
//       case "Running":
//         return runningIntro();
//       case "Plank":
//         return PlankIntroPage();
//       case "Squats":
//         return SquatPageIntro();
//       case "Pullups":
//         return PullUpPageIntro();
//       default:
//         return IntroductionPage();
//     }
//   }
// }

import 'package:audioplayers/audioplayers.dart';
import 'package:dietplanner/BottomNavigation/BottomNavigation.dart';
import 'package:dietplanner/Challenges/PerformChallenge.dart';
import 'package:dietplanner/Challenges/PerformPlank.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:confetti/confetti.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:get/get.dart';
import 'dart:math';
import 'package:get/get_core/src/get_main.dart';
import 'package:hive/hive.dart';
import '../GetX/GetXController.dart';
import '../MapBox/Map31_1.dart';
import '../Services/Services.dart';
import 'Intro/Introduction.dart';
import 'Intro/PlankIntro.dart';
import 'Intro/PullUpIntro.dart';
import 'Intro/RunningIntro.dart';
import 'Intro/SquatIntro.dart';

class ChallengeCompletedPage extends StatefulWidget {
  final String name;
  final String top;
  final String temp_id;
  final String current;
  final String runningId;
  final String steps;
  final String endTime;
  final String startTime;
  final String date;
  final String socialMediaLink;
  final String image;
  final List map;

  const ChallengeCompletedPage({
    super.key,
    required this.name,
    required this.top,
    this.temp_id = "",
    required this.current,
    this.runningId = "",
    this.steps = "",
    this.endTime = "",
    this.startTime = "",
    this.date = "",
    this.socialMediaLink = "",
    this.image = "",
    this.map = const [],
  });

  @override
  _ChallengeCompletedPageState createState() => _ChallengeCompletedPageState();
}

class _ChallengeCompletedPageState extends State<ChallengeCompletedPage> {
  late ConfettiController _topConfettiController;
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    // Confetti from top
    _topConfettiController = ConfettiController(duration: Duration(seconds: 1));
    _topConfettiController.play();
    _playNotificationSound();
  }

  void _playNotificationSound() async {
    try {
      await _audioPlayer
          .play(AssetSource('completedSound.mp3')); // Play order sound
    } catch (e) {
      print("Error playing notification sound: $e");
    }
  }

  @override
  void dispose() {
    _topConfettiController.dispose();
    super.dispose();
  }

  Future<void> _saveToHive(String boxName, Map<String, dynamic> data) async {
    final box = Hive.box(boxName);
    final exists = box.values.any((item) => item["localId"] == data["localId"]);
    if (!exists) {
      await box.add(data);
      print("📦 Saved offline: ${data['localId']}");
    } else {
      print("⚠️ Skipped duplicate localId: ${data['localId']}");
    }
  }

  @override
  Widget build(BuildContext context) {
    final FoodController controller = Get.find();
    return WillPopScope(
      onWillPop: () {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: Theme.of(context).cardColor,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Row(
              children: [
                Icon(Icons.refresh_rounded, color: Colors.redAccent, size: 30),
                SizedBox(width: 10),
                Text(
                  "Exit Challenge?",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: Theme.of(context).primaryColor,
                  ),
                ),
              ],
            ),
            content: Text(
              "This will discard your current progress.\nAre you sure you want to exit the streak?",
              style: TextStyle(
                  fontSize: 16, color: Theme.of(context).primaryColor),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text("Cancel", style: TextStyle(color: Colors.grey)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () {
                  Navigator.of(context).pop(); // Close dialog first
                  Get.offAll(
                    () => BottomNavigation(
                      index: 2,
                      age: controller.age.value,
                      gender: controller.gender.value,
                      bmi: controller.bmi.value,
                      childId: controller.childId.value,
                    ),
                  );
                },
                child: Text(
                  "Exit",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        );
        return Future.value(false);
      },
      child: SafeArea(
        bottom: true,
        top: true,
        child: Scaffold(
          appBar: AppBar(
            leading: IconButton(
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    backgroundColor: Theme.of(context).cardColor,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20)),
                    title: Row(
                      children: [
                        Icon(Icons.refresh_rounded,
                            color: Colors.redAccent, size: 30),
                        SizedBox(width: 10),
                        Text(
                          "Exit Challenge?",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: Theme.of(context).primaryColor,
                          ),
                        ),
                      ],
                    ),
                    content: Text(
                      "This will discard your current progress.\nAre you sure you want to exit the streak?",
                      style: TextStyle(
                          fontSize: 16, color: Theme.of(context).primaryColor),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child:
                            Text("Cancel", style: TextStyle(color: Colors.grey)),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.redAccent,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: () {
                          Navigator.of(context).pop(); // Close dialog first
                          Get.offAll(
                            () => BottomNavigation(
                              index: 2,
                              age: controller.age.value,
                              gender: controller.gender.value,
                              bmi: controller.bmi.value,
                              childId: controller.childId.value,
                            ),
                          );
                        },
                        child: Text(
                          "Exit",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
              icon: Icon(CupertinoIcons.back),
            ),
            backgroundColor: Colors.transparent, // Make app bar transparent
            elevation: 0, // Remove shadow
          ),
          extendBodyBehindAppBar: true, // Extend body behind app bar
          backgroundColor:
              Colors.transparent, // Ensure scaffold background is transparent
          body: Container(
            decoration: BoxDecoration(
              image: DecorationImage(
                image: AssetImage(
                    'assets/${widget.name}1.png'), // Use the challenge-specific image
                fit: BoxFit.cover, // Cover the entire screen
                colorFilter: ColorFilter.mode(
                    Colors.black.withOpacity(
                        0.5), // Optional: Add a slight tint for readability
                    BlendMode.xor),
              ),
            ),
            child: Stack(
              children: [
                Positioned(
                  bottom: 0, // Position it above the button gradient
                  left: 0,
                  right: 0,
                  child: Container(
                    height: MediaQuery.of(context).size.height *
                        1, // Adjust height to cover the area between text and buttons
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.center,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withOpacity(0.0),
                          Colors.black.withOpacity(0.5), // Less opaque at the top
                          Colors.black.withOpacity(0.8), // Less opaque at the top
                          Colors.black.withOpacity(0.9),
                          Colors.black
                              .withOpacity(1.0), // Slightly darker at the bottom
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 10, // Position it above the button gradient
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: 90),
                      child: Container(
                        width: MediaQuery.of(context).size.width * 1,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Theme.of(context)
                                  .cardColor
                                  .withOpacity(0.9), // Blend with background
                            ],
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            // Image.asset(
                            //   'assets/${widget.name}.png', // Display the image again for emphasis (optional)
                            //   height: 200, // Adjust height as needed
                            //   fit: BoxFit.contain,
                            // ),
                            SizedBox(height: 20),
                            Text(
                              "${widget.name.toUpperCase()} CHALLENGE",
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 24),
                            ),
                            SizedBox(height: 10),
                            Text(
                              "CHALLENGE COMPLETED!",
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold),
                            ),
                            SizedBox(height: 20),
                            Text(
                              "${widget.current} ${widget.name == "Plank" ? "Seconds" : widget.name == "Running" ? "km" : widget.name == "Skipping" ? "Skips" : widget.name == "Cycling" ? "km" : "Reps"}",
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 36,
                                  fontWeight: FontWeight.bold),
                            ),
                            SizedBox(height: 40),
                            SizedBox(
                              width: 280,
                              height: 65,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  backgroundColor: Theme.of(context).primaryColor,
                                ),
                                onPressed: () {
                                  showDialog(
                                    context: context,
                                    builder: (context) => AlertDialog(
                                      backgroundColor:
                                          Theme.of(context).cardColor,
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(20)),
                                      title: Row(
                                        children: [
                                          Icon(Icons.refresh_rounded,
                                              color: Colors.redAccent, size: 30),
                                          SizedBox(width: 10),
                                          Text(
                                            "Restart Challenge?",
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 18,
                                              color:
                                                  Theme.of(context).primaryColor,
                                            ),
                                          ),
                                        ],
                                      ),
                                      content: Text(
                                        "This will discard your current progress and start over.\nAre you sure you want to restart the streak?",
                                        style: TextStyle(
                                            fontSize: 16,
                                            color:
                                                Theme.of(context).primaryColor),
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.of(context).pop(),
                                          child: Text("Cancel",
                                              style:
                                                  TextStyle(color: Colors.grey)),
                                        ),
                                        ElevatedButton(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.redAccent,
                                            shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(10)),
                                          ),
                                          onPressed: () {
                                            Navigator.of(context)
                                                .pop(); // Close dialog first
                                            if (widget.name == "Running") {
                                              Get.offAll(
                                                  () => RunningTrackerScreen());
                                            } else if (widget.name == "Plank") {
                                              Get.offAll(() => PerformPlankPage(
                                                    name: widget.name,
                                                    top: widget.top,
                                                  ));
                                            } else {
                                              Get.offAll(
                                                  () => PerformChallengePage(
                                                        name: widget.name,
                                                        top: widget.top,
                                                      ));
                                            }
                                          },
                                          child: Text(
                                            "Restart",
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                                child: Text(
                                  "Restart the streak",
                                  style: TextStyle(
                                    fontSize: 16,
                                    color:
                                        Theme.of(context).scaffoldBackgroundColor,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(height: 20),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                // Gradient overlay to blend buttons
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    height: 120, // Adjust height to cover the buttons area
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Theme.of(context)
                              .cardColor
                              .withOpacity(0.9), // Blend with background
                        ],
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(10.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Container(
                              height: 70,
                              margin: EdgeInsets.only(right: 8),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [Color(0xFF9BB9FD), Color(0xFF5574CC)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.purple.withOpacity(0.3),
                                    blurRadius: 12,
                                    offset: Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () async {
                                  if (_isSaving)
                                    return; // 🚫 Prevent multiple presses
                                  setState(() {
                                    _isSaving = true;
                                  });

                                  try {
                                    EasyLoading.show(status: "Saving...");

                                    final FoodController controller = Get.find();
                                    var currentChild = controller.childId.value;
                                    var parentId =
                                        Services.pref.getString("parentId");

                                    if (widget.name == "Running") {
                                      print("Posting to Public: Running");
                                      try {
                                        await Services.createRunning(
                                          childId: currentChild,
                                          parentId: parentId ?? "",
                                          date: widget.date,
                                          startTime: widget.startTime,
                                          distance: widget.current,
                                          steps: widget.steps,
                                          endTime: widget.endTime,
                                          socialMediaLink: widget.socialMediaLink,
                                          isPosted: "Draft",
                                          postImage: widget.image,
                                          mappingPoint: widget.map,
                                          localId: widget.temp_id,
                                        );
                                      } catch (e) {
                                        print(
                                            "📦 Saving challenge to Hive (Offline): $e");
                                        await _saveToHive("offline_running", {
                                          "childId": currentChild,
                                          "parentId": parentId ?? "",
                                          "date": widget.date,
                                          "startTime": widget.startTime,
                                          "distance": widget.current,
                                          "steps": widget.steps,
                                          "endTime": widget.endTime,
                                          "socialMediaLink":
                                              widget.socialMediaLink,
                                          "isPosted": "Draft",
                                          "postImage": widget.image,
                                          "mappingPoint": widget.map,
                                          "localId": widget.temp_id
                                        });
                                      }
                                    } else if (widget.name == "Cycling") {
                                      print("Posting to Public: Cycling");
                                      try {
                                        await Services.createCycling(
                                          childId: currentChild,
                                          parentId: parentId ?? "",
                                          date: widget.date,
                                          startTime: widget.startTime,
                                          distance: widget.current,
                                          steps: widget.steps,
                                          endTime: widget.endTime,
                                          socialMediaLink: widget.socialMediaLink,
                                          isPosted: "Draft",
                                          postImage: widget.image,
                                          mappingPoint: widget.map,
                                          localId: widget.temp_id,
                                        );
                                      } catch (e) {
                                        print(
                                            "📦 Saving challenge to Hive (Offline): $e");
                                        await _saveToHive("offline_cycling", {
                                          "childId": currentChild,
                                          "parentId": parentId ?? "",
                                          "date": widget.date,
                                          "startTime": widget.startTime,
                                          "distance": widget.current,
                                          "steps": widget.steps,
                                          "endTime": widget.endTime,
                                          "socialMediaLink":
                                              widget.socialMediaLink,
                                          "isPosted": "Draft",
                                          "postImage": widget.image,
                                          "mappingPoint": widget.map,
                                          "localId": widget.temp_id,
                                        });
                                      }
                                    } else {
                                      print("Posting to Public: ${widget.name}");
                                      var input = {
                                        "challengeType": widget.name,
                                        "count": widget.current,
                                        "childId": currentChild,
                                        "parentId": parentId,
                                        "youtubelink": "",
                                        "datetime":
                                            DateTime.now().toIso8601String(),
                                        "isPosted": "Draft",
                                      };
                                      try {
                                        await Services.createChallenge(input);
                                      } catch (e) {
                                        print(
                                            "📦 Saving challenge to Hive (Offline): $e");
                                        final box = Hive.box("offline_others");
                                        await box.add(input);
                                      }
                                    }

                                    EasyLoading.dismiss();

                                    // ✅ Navigate only once after saving
                                    Get.offAll(
                                      () => BottomNavigation(
                                        index: 2,
                                        age: controller.age.value,
                                        gender: controller.gender.value,
                                        bmi: controller.bmi.value,
                                        childId: controller.childId.value,
                                      ),
                                    );
                                  } finally {
                                    // ✅ Reset only after everything finishes
                                    if (mounted) {
                                      setState(() {
                                        _isSaving = false;
                                      });
                                    }
                                  }
                                },
                                child: Center(
                                  child: Text(
                                    "Save and Finish",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Container(
                              height: 70,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [Color(0xFF64DD17), Color(0xFF00C853)],
                                  begin: Alignment.centerLeft,
                                  end: Alignment.centerRight,
                                ),
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.green.withOpacity(0.3),
                                    blurRadius: 12,
                                    offset: Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () async {
                                  if (_isSaving)
                                    return; // 🚫 Prevent multiple presses
                                  _isSaving = true;

                                  try {
                                    EasyLoading.show(status: "Saving...");

                                    final FoodController controller = Get.find();
                                    var currentChild = controller.childId.value;
                                    var parentId =
                                        Services.pref.getString("parentId");

                                    if (widget.name == "Running") {
                                      print("Posting Running");
                                      try {
                                        await Services.createRunning(
                                          childId: currentChild,
                                          parentId: parentId ?? "",
                                          date: widget.date,
                                          startTime: widget.startTime,
                                          distance: widget.current,
                                          steps: widget.steps,
                                          endTime: widget.endTime,
                                          socialMediaLink: widget.socialMediaLink,
                                          isPosted: "Posted",
                                          postImage: widget.image,
                                          mappingPoint: widget.map,
                                          localId: widget.temp_id,
                                        );
                                      } catch (e) {
                                        await _saveToHive("offline_running", {
                                          "childId": currentChild,
                                          "parentId": parentId ?? "",
                                          "date": widget.date,
                                          "startTime": widget.startTime,
                                          "distance": widget.current,
                                          "steps": widget.steps,
                                          "endTime": widget.endTime,
                                          "socialMediaLink":
                                              widget.socialMediaLink,
                                          "isPosted": "Posted",
                                          "postImage": widget.image,
                                          "mappingPoint": widget.map,
                                          "localId": widget.temp_id,
                                        });
                                      }
                                    } else if (widget.name == "Cycling") {
                                      print("Posting Cycling");
                                      try {
                                        await Services.createCycling(
                                          childId: currentChild,
                                          parentId: parentId ?? "",
                                          date: widget.date,
                                          startTime: widget.startTime,
                                          distance: widget.current,
                                          steps: widget.steps,
                                          endTime: widget.endTime,
                                          socialMediaLink: widget.socialMediaLink,
                                          isPosted: "Posted",
                                          postImage: widget.image,
                                          mappingPoint: widget.map,
                                          localId: widget.temp_id,
                                        );
                                      } catch (e) {
                                        await _saveToHive("offline_cycling", {
                                          "childId": currentChild,
                                          "parentId": parentId ?? "",
                                          "date": widget.date,
                                          "startTime": widget.startTime,
                                          "distance": widget.current,
                                          "steps": widget.steps,
                                          "endTime": widget.endTime,
                                          "socialMediaLink":
                                              widget.socialMediaLink,
                                          "isPosted": "Posted",
                                          "postImage": widget.image,
                                          "mappingPoint": widget.map,
                                          "localId": widget.temp_id,
                                        });
                                      }
                                    } else {
                                      print("Posting Challenge: ${widget.name}");
                                      var input = {
                                        "challengeType": widget.name,
                                        "count": widget.current,
                                        "childId": currentChild,
                                        "parentId": parentId,
                                        "youtubelink": "",
                                        "datetime":
                                            DateTime.now().toIso8601String(),
                                        "isPosted": "Posted",
                                      };
                                      try {
                                        await Services.createChallenge(input);
                                      } catch (e) {
                                        final box = Hive.box("offline_others");
                                        await box.add(input);
                                      }
                                    }

                                    EasyLoading.dismiss();
                                    Get.offAll(() => BottomNavigation(
                                          index: 2,
                                          age: controller.age.value,
                                          gender: controller.gender.value,
                                          bmi: controller.bmi.value,
                                          childId: controller.childId.value,
                                        ));
                                  } finally {
                                    // ✅ Always reset
                                    _isSaving = false;
                                  }
                                },
                                child: Center(
                                  child: Text(
                                    "Post",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                // Confetti from Top
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConfettiWidget(
                      confettiController: _topConfettiController,
                      blastDirectionality: BlastDirectionality.explosive,
                      numberOfParticles: 10, // 🔽 Fewer particles
                      gravity: 0.7, // 🔼 Higher gravity = shorter travel
                      emissionFrequency:
                          0.02, // 🔽 Slows emission rate (optional for continuous)
                      maxBlastForce:
                          10, // 🔽 Lower blast force = shorter distance
                      minBlastForce: 5, // 🔽 Minimum blast force also reduced
                      shouldLoop: false,
                      colors: [
                        Colors.blue,
                        Colors.yellow,
                        Colors.red,
                        Colors.green
                      ],
                      createParticlePath: (size) => _drawStarPath(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Custom Star Shape for Confetti
  Path _drawStarPath() {
    const double starRadius = 10;
    const int points = 5;
    final double angle = (pi * 2) / points;
    Path path = Path();
    for (int i = 0; i < points; i++) {
      double x = starRadius * cos(angle * i);
      double y = starRadius * sin(angle * i);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    return path;
  }

  Widget getTargetIntroPage(String name) {
    switch (name) {
      case "Running":
        return runningIntro();
      case "Plank":
        return PlankIntroPage();
      case "Squats":
        return SquatPageIntro();
      case "Pullups":
        return PullUpPageIntro();
      default:
        return IntroductionPage();
    }
  }
}
