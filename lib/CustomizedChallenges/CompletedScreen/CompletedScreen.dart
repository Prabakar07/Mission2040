import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:confetti/confetti.dart';
import 'package:dietplanner/BottomNavigation/BottomNavigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:math';

import '../../GetX/GetXController.dart';
import '../../Services/Services.dart';
import '../category/createcategorypage.dart';

class CustomizedChallengeCompletedPage extends StatefulWidget {
  final String name;
  final String previousBest;
  final String current;
  final String challengeType; // 'count', 'timer', or 'map'
  final String? duration; // For timer challenges
  final String? distance; // For map challenges
  final String categoryId;
  final String? temp_id;
  final String? date;
  final String? startTime;
  final String? endTime;
  final String? socialMediaLink;
  final String? image;
  final List<Map<String, dynamic>>? map;

  const CustomizedChallengeCompletedPage({
    Key? key,
    required this.name,
    required this.previousBest,
    required this.current,
    required this.challengeType,
    required this.categoryId,
    // required this.challengeBy
    this.duration,
    this.distance,
    this.temp_id,
    this.date,
    this.startTime,
    this.endTime,
    this.socialMediaLink,
    this.image,
    this.map,
  }) : super(key: key);

  @override
  _CustomizedChallengeCompletedPageState createState() => _CustomizedChallengeCompletedPageState();
}

class _CustomizedChallengeCompletedPageState extends State<CustomizedChallengeCompletedPage> {
  late ConfettiController _topConfettiController;
  final AudioPlayer _audioPlayer = AudioPlayer();
  final FoodController controller = Get.put(FoodController());
  // bool _isNewRecord = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _topConfettiController = ConfettiController(duration: Duration(seconds: 1));
    _playNotificationSound();
    // _checkForNewRecord();
    _saveChallenge();
  }

  // void _checkForNewRecord() {
  //   final current = int.tryParse(widget.current) ?? 0;
  //   final previous = int.tryParse(widget.previousBest) ?? 0;
  //   setState(() {
  //     _isNewRecord = current > previous;
  //   });
  //   if (_isNewRecord) {
  //     _topConfettiController.play();
  //   }
  // }

  void _playNotificationSound() async {
    try {
      await _audioPlayer.play(AssetSource('completedSound.mp3'));
    } catch (e) {
      print("Error playing notification sound: $e");
    }
  }

  @override
  void dispose() {
    _topConfettiController.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }
  String formatTimeWithMilliseconds(String millisecondsStr) {
    int milliseconds = int.tryParse(millisecondsStr) ?? 0;
    int hours = milliseconds ~/ 3600000;
    int minutes = (milliseconds % 3600000) ~/ 60000;
    int seconds = (milliseconds % 60000) ~/ 1000;
    int centiseconds = (milliseconds % 1000) ~/ 10;

    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}h:'
          '${minutes.toString().padLeft(2, '0')}m:'
          '${seconds.toString().padLeft(2, '0')}s:'
          '${centiseconds.toString().padLeft(2, '0')}ms';
    } else if (minutes > 0) {
      return '${minutes.toString().padLeft(2, '0')}m:'
          '${seconds.toString().padLeft(2, '0')}s:'
          '${centiseconds.toString().padLeft(2, '0')}ms';
    } else {
      return '${seconds.toString().padLeft(2, '0')}s:'
          '${centiseconds.toString().padLeft(2, '0')}ms';
    }
  }
  // String formatTimeWithMilliseconds(String millisecondsStr) {
  //   int milliseconds = int.tryParse(millisecondsStr) ?? 0;
  //
  //   int seconds = (milliseconds / 1000).floor();
  //   int remainingMilliseconds = milliseconds % 1000;
  //   int displayMilliseconds = (remainingMilliseconds / 10).floor(); // 2 digits only
  //
  //   return '${seconds.toString().padLeft(2, '0')}s:${displayMilliseconds.toString().padLeft(2, '0')}ms';
  // }


  String _getResultText() {
    switch (widget.challengeType) {
      case 'count':
        return '${widget.current} ${widget.name == "Skipping" ? "Skips" : "counts"}';
      case 'timer':
        return "${widget.duration ?? formatTimeWithMilliseconds(widget.current)}";
      case 'map':
        return '${widget.distance ?? widget.current} m';
      default:
        return widget.current;
    }
  }

  // String _getPreviousBestText() {
  //   switch (widget.challengeType) {
  //     case 'count':
  //       return 'Previous Best: ${widget.previousBest} counts';
  //     case 'timer':
  //       return 'Previous Best: ${widget.duration ?? formatTimeWithMilliseconds(widget.previousBest)}';
  //     case 'map':
  //       return 'Previous Distance: ${widget.distance ?? widget.previousBest} m';
  //     default:
  //       return 'Previous: ${widget.previousBest}';
  //   }
  // }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        _showExitConfirmation();
        return false;
      },
      child: SafeArea(
        bottom: true,
        top: true,
        child: Scaffold(
          // appBar: AppBar(
          //   leading: IconButton(
          //     icon: Icon(Icons.arrow_back), onPressed:() async {
          //     _showExitConfirmation();
          //   },
          //   ),
          //   backgroundColor: Colors.transparent,
          //   elevation: 0,
          // ),
          extendBodyBehindAppBar: true,
          body: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF045b31).withOpacity(0.8),
                  Color(0xFF022f18),
                ],
              ),
            ),
            child: Stack(
              alignment:AlignmentDirectional.center,
              children: [
                // Confetti for new records
                // if (_isNewRecord)
                //   Align(
                //     alignment: Alignment.topCenter,
                //     child: ConfettiWidget(
                //       confettiController: _topConfettiController,
                //       blastDirectionality: BlastDirectionality.explosive,
                //       numberOfParticles: 20,
                //       gravity: 0.7,
                //       emissionFrequency: 0.02,
                //       maxBlastForce: 10,
                //       minBlastForce: 5,
                //       shouldLoop: false,
                //       colors: [Colors.blue, Colors.yellow, Colors.red, Colors.green],
                //       createParticlePath: (size) => _drawStarPath(),
                //     ),
                //   ),

                // Main content
                Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Challenge icon
                      Icon(
                        _getChallengeIcon(),
                        size: 100,
                        color: Colors.white,
                      ),
                      SizedBox(height: 30),

                      // Challenge name
                      Text(
                        "${widget.name.toUpperCase()} CHALLENGE",
                        style: GoogleFonts.lato(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                        ),
                      ),
                      SizedBox(height: 10),

                      // Completion message
                      Text(
                        "COMPLETED!",
                        style: GoogleFonts.lato(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 10),

                      // New record indicator
                      // if (_isNewRecord)
                      //   Container(
                      //     padding: EdgeInsets.symmetric(horizontal: 15, vertical: 5),
                      //     decoration: BoxDecoration(
                      //       color: Colors.amber,
                      //       borderRadius: BorderRadius.circular(20),
                      //     ),
                      //     child: Text(
                      //       "NEW RECORD!",
                      //       style: TextStyle(
                      //         color: Colors.black,
                      //         fontWeight: FontWeight.bold,
                      //       ),
                      //     ),
                      //   ),
                      SizedBox(height: 30),

                      // Current result
                      Text(
                        _getResultText(),
                        style: GoogleFonts.lato(
                          color: Colors.white,
                          fontSize: 48,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      // SizedBox(height: 10),
                      //
                      // // Previous best
                      // Text(
                      //   _getPreviousBestText(),
                      //   style: TextStyle(
                      //     color: Colors.white.withOpacity(0.8),
                      //     fontSize: 18,
                      //   ),
                      // ),
                      SizedBox(height: 40),

                      // Restart button
                      // SizedBox(
                      //   width: 280,
                      //   height: 65,
                      //   child: ElevatedButton(
                      //     style: ElevatedButton.styleFrom(
                      //       backgroundColor: Colors.white,
                      //       shape: RoundedRectangleBorder(
                      //         borderRadius: BorderRadius.circular(12),
                      //       ),
                      //     ),
                      //     onPressed: () => _showRestartConfirmation(),
                      //     child: Text(
                      //       "TRY AGAIN",
                      //       style: GoogleFonts.lato(
                      //         color: Color(0xFF045b31),
                      //         fontSize: 18,
                      //         fontWeight: FontWeight.bold,
                      //       ),
                      //     ),
                      //   ),
                      // ),
                      Container(
                        width: 150,
                        child: LinearProgressIndicator(
                          // value: progress,
                          backgroundColor: Colors.grey[800],
                          color: Colors.white,
                          minHeight: 6,
                          borderRadius: BorderRadius.circular(100),
                        ),
                      ),

                      SizedBox(height: 20),
                    ],
                  ),
                ),

                // Bottom action buttons
                // Positioned(
                //   bottom:30,
                //   left: 20,
                //   right: 20,
                //   child: SizedBox(
                //     width: double.infinity,
                //     height: 65,
                //     child: ElevatedButton(
                //       style: ElevatedButton.styleFrom(
                //         backgroundColor: Colors.white,
                //         shape: RoundedRectangleBorder(
                //           borderRadius: BorderRadius.circular(12),
                //         ),
                //       ),
                //       onPressed: () => _saveChallenge(),
                //       child: Text(
                //         "SAVE",
                //         style: GoogleFonts.lato(
                //           color: Color(0xFF045b31),
                //           fontSize: 18,
                //           fontWeight: FontWeight.bold,
                //         ),
                //       ),
                //     ),
                //   ),
                // ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  IconData _getChallengeIcon() {
    switch (widget.challengeType) {
      case 'count':
        return Icons.trending_up;
      case 'timer':
        return Icons.timer;
      case 'map':
        return Icons.map;
      default:
        return Icons.emoji_events;
    }
  }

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

  void _showExitConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.warning, color: Colors.orange, size: 30),
            SizedBox(width: 10),
            Text(
              "Exit Challenge?",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).primaryColor,
              ),
            ),
          ],
        ),
        content: Text(
          "Your progress will be saved as a draft. Are you sure you want to exit?",
          style: TextStyle(color: Theme.of(context).primaryColor),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text("CANCEL"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            onPressed: () {
              _saveChallenge();
              Navigator.pop(context);
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                    builder: (context) => (BottomNavigation(
                      index: 3,
                      age: controller.age.value,
                      gender: controller.gender.value,
                      bmi: controller.bmi.value,
                      childId: controller.childId.value,
                    ))
                ),
              );
            },
            child: Text("EXIT"),
          ),
        ],
      ),
    );
  }

  void _showRestartConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.refresh, color: Colors.orange, size: 30),
            SizedBox(width: 10),
            Text(
              "Restart Challenge?",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).primaryColor,
              ),
            ),
          ],
        ),
        content: Text(
          "Do you want to save your current progress before restarting?",
          style: TextStyle(color: Theme.of(context).primaryColor),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Get.back(); // Just go back without saving
            },
            child: Text("DON'T SAVE"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Color(0xFF045b31),
            ),
            onPressed: () {
              _saveChallenge();
              Navigator.pop(context);
              Get.back();
            },
            child: Text("SAVE & RESTART"),
          ),
        ],
      ),
    );
  }
  void _saveChallenge() async {
    try {
      final FoodController controller = Get.find();
      final String currentChild = controller.childId.value;
      final String? parentId = Services.pref.getString("parentId");

      // Show loading indicator
      EasyLoading.show(status: 'Saving...');

      // Handle different challenge types
      switch (widget.challengeType) {
        case 'count':
          await _saveCountChallenge();
          break;

        case 'timer':
          await _saveTimerChallenge();
          break;

        case 'map':
          await _saveMapChallenge();
          break;

        default:
          throw Exception('Unknown challenge type');
      }

      EasyLoading.instance
        ..displayDuration = const Duration(milliseconds: 500)
        ..toastPosition = EasyLoadingToastPosition.bottom;

      EasyLoading.showSuccess('Challenge saved!');
      if (mounted) {
        Future.delayed(Duration(seconds: 3), () {
          if (mounted) {
            Get.until((route) => route.isFirst); // Go back to first route
          }
        });
      }
    } catch (e) {
      EasyLoading.dismiss();
      Get.snackbar(
        'Error',
        'Failed to save challenge: ${e.toString()}',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      print('Error saving challenge: $e');
    }
  }


  Future<void> _saveCountChallenge() async {
    final FoodController controller = Get.find();
    final String currentChild = controller.childId.value;
    final String? parentId = Services.pref.getString("parentId");
    try {
      final response = await Services.createCountChallenge(
        challengeCategoryId: widget.categoryId,
        childId: currentChild,
        count: int.parse(widget.current),

      );

      if (response['success'] == true) {
        print('Challenge created successfully!');
      } else {

        print('Failed: ${response['message']}');
      }
    } catch (e) {
      print('API error: $e');
    }
  }
  Future<void> _saveTimerChallenge() async {
    final FoodController controller = Get.find();
    final String currentChild = controller.childId.value;
    final String? parentId = Services.pref.getString("parentId");
    try {
      final response = await Services.createTimerChallenge(
        challengeCategoryId: widget.categoryId,
        childId: currentChild,
        timer: widget.current,

      );

      if (response['success'] == true) {
        print('Challenge created successfully!');
      } else {

        print('Failed: ${response['message']}');
      }
    } catch (e) {
      print('API error: $e');
    }
  }
  Future<void> _saveMapChallenge() async {
    setState(() => _isLoading = true);

    try {
      final FoodController controller = Get.find();
      final double distance = double.tryParse(widget.current) ?? 0.0;

      // Prepare mapping points if available
      List<Map<String, dynamic>>? mappingPoints;
      if (widget.map != null && widget.map!.isNotEmpty) {
        mappingPoints = widget.map!.map((point) {
          return {
            'lat': point['lat'],
            'lon': point['lon'],
            'time': point['time'],
            if (point['speed'] != null) 'speed': point['speed'],
            if (point['altitude'] != null) 'altitude': point['altitude'],
          };
        }).toList();
      }

      // Call the API
      final response = await Services.createMapChallenge(
        challengeCategoryId: widget.categoryId,
        childId: controller.childId.value,
        distance: distance,
        startTime: widget.startTime,
        endTime: widget.endTime,
        mappingPoint: mappingPoints,
        postImage: widget.image,
      );

      if (response['success'] == true) {
        // Handle successful save
        if (widget.temp_id != null) {
          await _deleteTempChallenge(widget.temp_id!);
        }
        Get.snackbar(
          'Success',
          'Challenge saved successfully',
          snackPosition: SnackPosition.BOTTOM,
        );
      } else {
        throw Exception(response['message'] ?? 'Failed to save challenge');
      }
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to save challenge: ${e.toString()}',
        snackPosition: SnackPosition.BOTTOM,
      );
      rethrow;
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteTempChallenge(String tempId) async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/runs.json');

      if (await file.exists()) {
        List<dynamic> runs = json.decode(await file.readAsString());
        runs.removeWhere((run) => run['temp_id'] == tempId);
        await file.writeAsString(json.encode(runs));
      }
    } catch (e) {
      print('Error deleting temp challenge: $e');
    }
  }
}