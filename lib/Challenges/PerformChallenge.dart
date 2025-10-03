//
//
// import 'package:audioplayers/audioplayers.dart';
// import 'package:dietplanner/Challenges/CompletedScreen.dart';
// import 'package:flutter/cupertino.dart';
// import 'package:flutter/material.dart';
// import 'package:google_fonts/google_fonts.dart';
// import 'package:haptic_feedback/haptic_feedback.dart';
// import 'package:slide_to_act/slide_to_act.dart';
//
// class PerformChallengePage extends StatefulWidget {
//   final String name;
//   final String top;
//
//   const PerformChallengePage({
//     super.key,
//     required this.name,
//     required this.top,
//   });
//
//   @override
//   State<PerformChallengePage> createState() => _PerformChallengePageState();
// }
//
// class _PerformChallengePageState extends State<PerformChallengePage> {
//   final GlobalKey<SlideActionState> _slideKey = GlobalKey();
//   final TextEditingController _manualCountController = TextEditingController();
//
//   int count = 0;
//   int maxCount = 0;
//
//   bool isTapped = false;
//   final AudioPlayer _audioPlayer = AudioPlayer(); // Single audio player instance
//
//   @override
//   void initState() {
//     super.initState();
//     maxCount = int.parse(widget.top);
//     _initializeAudio(); // Initialize audio player
//   }
//
//   Future<void> _initializeAudio() async {
//     await _audioPlayer.setSource(AssetSource('tapSound.wav')); // Preload the sound
//     await _audioPlayer.setReleaseMode(ReleaseMode.stop); // Stop when done, reusable
//   }
//
//   Future<void> increaseCount() async {
//     await Haptics.vibrate(HapticsType.light);
//     setState(() {
//       count++;
//       isTapped = true; // Highlight effect on tap
//       if (count > maxCount) {
//         maxCount = count;
//       }
//     });
//
//     // Play the preloaded sound
//     await _audioPlayer.play(AssetSource('tapSound.wav')); // Reuse the player
//
//     // Reset tap highlight after a short delay
//     await Future.delayed(const Duration(milliseconds: 200), () {
//       if (mounted) {
//         setState(() {
//           isTapped = false;
//         });
//       }
//     });
//   }
//
//   void _updateCountFromManualEntry() {
//     final text = _manualCountController.text;
//     if (text.isNotEmpty) {
//       final newCount = int.tryParse(text) ?? 0;
//       Navigator.pop(context); // 👈 close first
//       setState(() {
//         count = newCount;
//         if (count > maxCount) {
//           maxCount = count;
//         }
//       });
//     } else {
//       Navigator.pop(context);
//     }
//   }
//
//
//   Widget _buildManualEntrySheet() {
//     return Padding(
//       padding: EdgeInsets.only(
//         bottom: MediaQuery.of(context).viewInsets.bottom,
//       ),
//       child: Container(
//         padding: EdgeInsets.all(20),
//         decoration: BoxDecoration(
//           color: Theme.of(context).scaffoldBackgroundColor,
//           borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
//         ),
//         child: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             Text(
//               "Enter Count Manually",
//               style: TextStyle(
//                 fontSize: 20,
//                 fontWeight: FontWeight.bold,
//                 color: Theme.of(context).primaryColor,
//               ),
//             ),
//             SizedBox(height: 20),
//             TextField(
//               controller: _manualCountController,
//               keyboardType: TextInputType.number,
//               decoration: InputDecoration(
//                 labelText: 'COUNT',
//                 border: OutlineInputBorder(),
//                 filled: true,
//               ),
//               style: TextStyle(fontSize: 24),
//               textAlign: TextAlign.center,
//             ),
//             SizedBox(height: 20),
//             ElevatedButton(
//               onPressed: () {
//                 final text = _manualCountController.text;
//                 final newCount = int.tryParse(text) ?? 0;
//                 Navigator.pop(context, newCount);
//               },
//               child: Text('DONE'),
//             ),
//             SizedBox(height: 10),
//           ],
//         ),
//       ),
//     );
//   }
//
//   @override
//   void dispose() {
//     _audioPlayer.dispose(); // Dispose of the single player
//     _manualCountController.dispose();
//     super.dispose();
//   }
//
//   Future<bool> _showExitConfirmation() async {
//     if (count == 0) return true; // Allow back if no counts
//
//     final result = await showModalBottomSheet<String>(
//       context: context,
//       isScrollControlled: true,
//       backgroundColor: Colors.transparent,
//       builder: (context) => Container(
//         height: MediaQuery.of(context).size.height * 0.39,
//         width: MediaQuery.of(context).size.width,
//         decoration: BoxDecoration(
//           color: Theme.of(context).scaffoldBackgroundColor,
//           borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
//         ),
//         padding: EdgeInsets.all(20),
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.end,
//           children: [
//             Text(
//               "Challenge in progress!",
//               style: GoogleFonts.lato(
//                 fontSize: 22,
//                 fontWeight: FontWeight.bold,
//                 color: Theme.of(context).primaryColor,
//               ),
//             ),
//             Text(
//               "What would you like to do?",
//               style: GoogleFonts.lato(
//                 fontSize: 16,
//                 color: Theme.of(context).primaryColor.withOpacity(0.7),
//               ),
//             ),
//             SizedBox(height: 20),
//             Row(
//               children: [
//                 _buildActionButton(
//                   context,
//                   icon: Icons.play_arrow,
//                   label: "Resume",
//                   gradientColors: [Color(0xFF90EE90)!, Color(0xFF00800D)!],
//                   onPressed: () => Navigator.pop(context, 'resume'),
//                 ),
//                 SizedBox(width: 15),
//                 _buildActionButton(
//                   context,
//                   icon: Icons.replay,
//                   label: "Restart",
//                   gradientColors: [Color(0xFF90EE90)!, Color(0xFF00800D)!],
//                   onPressed: () => Navigator.pop(context, 'restart'),
//                 ),
//               ],
//             ),
//             SizedBox(height: 15),
//             _buildActionButton(
//               context,
//               icon: Icons.close,
//               label: "Discard & Back",
//               gradientColors: [Color(0xFF40474D)!, Color(0xFF4C535B)!],
//               onPressed: () => Navigator.pop(context, 'discard'),
//             ),
//             SizedBox(height: 65),
//           ],
//         ),
//       ),
//     );
//
//     switch (result) {
//       case 'continue':
//         return false;
//       case 'restart':
//         if (mounted) {
//           setState(() {
//             count = 0;
//           });
//         }
//         return false;
//       case 'discard':
//         return true;
//       default:
//         return false;
//     }
//   }
//
//   Widget _buildActionButton(
//       BuildContext context, {
//         required IconData icon,
//         required String label,
//         required List<Color> gradientColors,
//         required VoidCallback onPressed,
//       }) {
//     return Container(
//       width: 190,
//       height: 70,
//       decoration: BoxDecoration(
//         gradient: LinearGradient(
//           colors: gradientColors,
//           begin: Alignment.centerLeft,
//           end: Alignment.centerRight,
//         ),
//         borderRadius: BorderRadius.circular(12),
//         boxShadow: [
//           BoxShadow(
//             color: gradientColors.last.withOpacity(0.3),
//             blurRadius: 6,
//             offset: Offset(0, 3),
//           ),
//         ],
//       ),
//       child: ElevatedButton(
//         onPressed: onPressed,
//         style: ElevatedButton.styleFrom(
//           backgroundColor: Colors.transparent,
//           shadowColor: Colors.transparent,
//           shape: RoundedRectangleBorder(
//             borderRadius: BorderRadius.circular(12),
//           ),
//         ),
//         child: Row(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Icon(icon, color: Colors.white),
//             SizedBox(width: 10),
//             Text(
//               label,
//               style: GoogleFonts.lato(
//                 color: Colors.white,
//                 fontSize: 16,
//                 fontWeight: FontWeight.bold,
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     double progressWidth = MediaQuery.of(context).size.width * 0.4;
//     double progressFraction = count / maxCount;
//     return WillPopScope(
//       onWillPop: _showExitConfirmation,
//       child: Scaffold(
//         backgroundColor: Theme.of(context).scaffoldBackgroundColor,
//         appBar: AppBar(
//           title: Text("${widget.name} challenge",
//               style: GoogleFonts.lato(
//                   color: Theme.of(context).primaryColor,
//                   fontWeight: FontWeight.w800,
//                   letterSpacing: 0,
//                   fontSize: 23)),
//           centerTitle: true,
//           backgroundColor: Theme.of(context).scaffoldBackgroundColor,
//           elevation: 1,
//           shadowColor: Theme.of(context).primaryColor,
//           leading: IconButton(
//             icon: Icon(Icons.arrow_back, color: Theme.of(context).primaryColor),
//             onPressed: () async {
//               final shouldPop = await _showExitConfirmation();
//               if (shouldPop && mounted) {
//                 Navigator.pop(context);
//               }
//             },
//           ),
//         ),
//         body: Padding(
//           padding: const EdgeInsets.all(10.0),
//           child: Container(
//             decoration: BoxDecoration(
//               gradient: LinearGradient(
//                 begin: Alignment.topCenter,
//                 end: Alignment.bottomCenter,
//                 colors: [
//                   Theme.of(context).primaryColor.withOpacity(0.1),
//                   Theme.of(context).primaryColor.withOpacity(0.1)
//                 ],
//               ),
//               borderRadius: BorderRadius.circular(15),
//             ),
//             child: Padding(
//               padding: const EdgeInsets.all(10.0),
//               child: Column(
//                 mainAxisAlignment: MainAxisAlignment.spaceEvenly,
//                 children: [
//                   SizedBox(height: 50),
//                   Row(
//                     mainAxisAlignment: MainAxisAlignment.center,
//                     children: [
//                       Container(
//                         width: 50,
//                         height: 50,
//                         decoration: BoxDecoration(
//                           color: Colors.white,
//                           shape: BoxShape.circle,
//                           boxShadow: [
//                             BoxShadow(
//                               color: Theme.of(context).primaryColor.withOpacity(0.2),
//                               blurRadius: 5,
//                               spreadRadius: 2,
//                             )
//                           ],
//                         ),
//                         child: Icon(
//                           Icons.location_on,
//                           color: count == 0 ? Color(0xFF00800D) : Colors.orange,
//                           size: 28,
//                         ),
//                       ),
//                       Stack(
//                         alignment: Alignment.centerLeft,
//                         children: [
//                           Container(
//                             width: progressWidth,
//                             height: 8,
//                             decoration: BoxDecoration(
//                               color: Theme.of(context).primaryColor.withOpacity(0.3),
//                               borderRadius: BorderRadius.circular(4),
//                             ),
//                           ),
//                           AnimatedContainer(
//                             duration: const Duration(milliseconds: 500),
//                             width: (progressWidth * progressFraction).isNaN
//                                 ? 0.0
//                                 : progressWidth * progressFraction,
//                             height: 8,
//                             decoration: BoxDecoration(
//                               color: count >= maxCount ? Colors.orange : Color(0xFF00800D),
//                               borderRadius: BorderRadius.circular(4),
//                             ),
//                           ),
//                         ],
//                       ),
//                       Container(
//                         width: 50,
//                         height: 50,
//                         decoration: BoxDecoration(
//                           color: Colors.white,
//                           shape: BoxShape.circle,
//                           boxShadow: [
//                             BoxShadow(
//                               color: Theme.of(context).primaryColor.withOpacity(0.2),
//                               blurRadius: 5,
//                               spreadRadius: 2,
//                             )
//                           ],
//                         ),
//                         child: Icon(
//                           Icons.local_fire_department,
//                           color: count >= maxCount ? Colors.orange : Color(0xFF00800D),
//                           size: 28,
//                         ),
//                       ),
//                       const SizedBox(width: 5),
//                       count >= maxCount ? Icon(Icons.verified, color: Colors.orange) : Icon(Icons.double_arrow),
//                       const SizedBox(width: 5),
//                       Container(
//                         width: 50,
//                         height: 50,
//                         decoration: BoxDecoration(
//                           color: Colors.white,
//                           shape: BoxShape.circle,
//                           boxShadow: [
//                             if (count > maxCount)
//                               BoxShadow(
//                                 color: Colors.yellow.withOpacity(0.5),
//                                 blurRadius: 5,
//                                 spreadRadius: 2,
//                               )
//                             else if (count <= maxCount)
//                               BoxShadow(
//                                 color: Theme.of(context).primaryColor.withOpacity(0.2),
//                                 blurRadius: 5,
//                                 spreadRadius: 2,
//                               )
//                           ],
//                         ),
//                         child: Icon(
//                           Icons.flag,
//                           color: count >= maxCount ? Colors.orange : Color(0xFF00800D),
//                           size: 28,
//                         ),
//                       ),
//                     ],
//                   ),
//                   SizedBox(height: 50),
//                   Column(
//                     children: [
//                       Text(
//                         "Smash the best Record!",
//                         style: TextStyle(fontSize: 14, color: Theme.of(context).primaryColor),
//                       ),
//                       Text(
//                         widget.top == "0" ? "Let your effort be the first!" : "${widget.top} Counts",
//                         style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold, color: Color(0xFF90EE90)),
//                       ),
//                     ],
//                   ),
//                   Spacer(),
//                   ClipOval(
//                     child: Material(
//                       color: Theme.of(context).primaryColor.withOpacity(0.1),
//                       child: InkWell(
//                         onTap: increaseCount,
//                         child: Container(
//                           width: MediaQuery.of(context).size.width * 0.6,
//                           height: MediaQuery.of(context).size.width * 0.6,
//                           decoration: BoxDecoration(
//                             shape: BoxShape.circle,
//                             border: Border.all(
//                               color: isTapped ? Colors.orange : Theme.of(context).primaryColor,
//                               width: isTapped ? 5 : 3,
//                             ),
//                             color: Theme.of(context).primaryColor.withOpacity(0.1),
//                           ),
//                           alignment: Alignment.center,
//                           child: Text(
//                             "$count",
//                             style: TextStyle(fontSize: 90, fontWeight: FontWeight.bold, color: Theme.of(context).primaryColor),
//                           ),
//                         ),
//                       ),
//                     ),
//                   ),
//                   SizedBox(height: 50),
//                   Spacer(),
//                   // Manual Entry Button
//                   ElevatedButton(
//                     onPressed: () async {
//                       final result = await showModalBottomSheet<int>(
//                         context: context,
//                         isScrollControlled: true,
//                         builder: (context) => _buildManualEntrySheet(),
//                       );
//
//                       if (result != null) {
//                         setState(() {
//                           count = result;
//                           if (count > maxCount) {
//                             maxCount = count;
//                           }
//                         });
//                       }
//                     },
//                     style: ElevatedButton.styleFrom(
//                       backgroundColor: Color(0xFF00800D),
//                       padding: EdgeInsets.symmetric(horizontal: 30, vertical: 12),
//                       shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(12),
//                       ),
//                     ),
//                     child: Text(
//                       'MANUAL ENTRY',
//                       style: TextStyle(
//                         fontSize: 16,
//                         fontWeight: FontWeight.bold,
//                         color: Colors.white,
//                       ),
//                     ),
//                   ),
//                   SizedBox(height: 10),
//                   Padding(
//                     padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
//                     child: GestureDetector(
//                       onHorizontalDragStart: (details) {
//                         if (count == 0) {
//                           showDialog(
//                             context: context,
//                             builder: (context) => AlertDialog(
//                               backgroundColor: Theme.of(context).cardColor,
//                               shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
//                               title: Row(
//                                 children: [
//                                   Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 30),
//                                   SizedBox(width: 10),
//                                   Text("Hold On!", style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).primaryColor)),
//                                 ],
//                               ),
//                               content: Text(
//                                 "Give it one shot before you wrap it up!",
//                                 style: TextStyle(fontSize: 16, color: Theme.of(context).primaryColor),
//                               ),
//                               actions: [
//                                 TextButton(
//                                   onPressed: () => Navigator.pop(context),
//                                   child: Text("Okay", style: TextStyle(color: Theme.of(context).primaryColor)),
//                                 ),
//                               ],
//                             ),
//                           );
//                         }
//                       },
//                       child: AbsorbPointer(
//                         absorbing: count == 0,
//                         child: SlideAction(
//                           text: "         Swipe to Finish Challenge",
//                           textStyle: TextStyle(
//                             color: Colors.white,
//                             fontSize: 18,
//                             fontWeight: FontWeight.bold,
//                           ),
//                           outerColor: Color(0xFF00800D),
//                           innerColor: Colors.white,
//                           elevation: 8,
//                           sliderButtonIcon: Icon(
//                             Icons.double_arrow_rounded,
//                             color: Color(0xFF00800D),
//                             size: 28,
//                           ),
//                           borderRadius: 16,
//                           animationDuration: const Duration(milliseconds: 300),
//                           submittedIcon: null,
//                           onSubmit: () async {
//                             await Haptics.vibrate(HapticsType.success);
//                             Navigator.push(
//                               context,
//                               MaterialPageRoute(
//                                 builder: (context) => ChallengeCompletedPage(
//                                   name: widget.name,
//                                   top: widget.top,
//                                   current: count.toString(),
//                                 ),
//                               ),
//                             );
//                           },
//                         ),
//                       ),
//                     ),
//                   ),
//                   SizedBox(height: 30),
//                   Spacer(),
//                 ],
//               ),
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }

import 'package:audioplayers/audioplayers.dart';
import 'package:dietplanner/Challenges/CompletedScreen.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:haptic_feedback/haptic_feedback.dart';
import 'package:slide_to_act/slide_to_act.dart';

class PerformChallengePage extends StatefulWidget {
  final String name;
  final String top;

  const PerformChallengePage({
    super.key,
    required this.name,
    required this.top,
  });

  @override
  State<PerformChallengePage> createState() => _PerformChallengePageState();
}

class _PerformChallengePageState extends State<PerformChallengePage> {
  final GlobalKey<SlideActionState> _slideKey = GlobalKey();
  final TextEditingController _manualCountController = TextEditingController();

  int count = 0;
  int maxCount = 0;

  bool isTapped = false;
  final AudioPlayer _audioPlayer = AudioPlayer(); // Single audio player instance

  @override
  void initState() {
    super.initState();
    maxCount = int.parse(widget.top);
    _initializeAudio(); // Initialize audio player
  }

  Future<void> _initializeAudio() async {
    await _audioPlayer.setSource(AssetSource('tapSound.wav')); // Preload the sound
    await _audioPlayer.setReleaseMode(ReleaseMode.stop); // Stop when done, reusable
  }

  Future<void> increaseCount() async {
    await Haptics.vibrate(HapticsType.light);
    setState(() {
      count++;
      isTapped = true; // Highlight effect on tap
      if (count > maxCount) {
        maxCount = count;
      }
    });

    // Play the preloaded sound
    await _audioPlayer.play(AssetSource('tapSound.wav')); // Reuse the player

    // Reset tap highlight after a short delay
    await Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) {
        setState(() {
          isTapped = false;
        });
      }
    });
  }

  void _updateCountFromManualEntry() {
    final text = _manualCountController.text;
    if (text.isNotEmpty) {
      final newCount = int.tryParse(text) ?? 0;
      Navigator.pop(context); // 👈 close first
      setState(() {
        count = newCount;
        if (count > maxCount) {
          maxCount = count;
        }
      });
    } else {
      Navigator.pop(context);
    }
  }

  Widget _buildManualEntrySheet() {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        padding: EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "Enter Count Manually",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).primaryColor,
              ),
            ),
            SizedBox(height: 20),
            TextField(
              controller: _manualCountController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'COUNT',
                border: OutlineInputBorder(),
                filled: true,
              ),
              style: TextStyle(fontSize: 24),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                final text = _manualCountController.text;
                final newCount = int.tryParse(text) ?? 0;
                Navigator.pop(context, newCount);
              },
              child: Text('DONE'),
            ),
            SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _audioPlayer.dispose(); // Dispose of the single player
    _manualCountController.dispose();
    super.dispose();
  }

  Future<bool> _showExitConfirmation() async {
    if (count == 0) return true; // Allow back if no counts

    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.39,
        width: MediaQuery.of(context).size.width,
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
        ),
        padding: EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              "Challenge in progress!",
              style: GoogleFonts.lato(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).primaryColor,
              ),
            ),
            Text(
              "What would you like to do?",
              style: GoogleFonts.lato(
                fontSize: 16,
                color: Theme.of(context).primaryColor.withOpacity(0.7),
              ),
            ),
            SizedBox(height: 20),
            Row(
              children: [
                _buildActionButton(
                  context,
                  icon: Icons.play_arrow,
                  label: "Resume",
                  gradientColors: [Color(0xFF90EE90), Color(0xFF00800D)],
                  onPressed: () => Navigator.pop(context, 'resume'),
                ),
                SizedBox(width: 15),
                _buildActionButton(
                  context,
                  icon: Icons.replay,
                  label: "Restart",
                  gradientColors: [Color(0xFF90EE90), Color(0xFF00800D)],
                  onPressed: () => Navigator.pop(context, 'restart'),
                ),
              ],
            ),
            SizedBox(height: 15),
            _buildActionButton(
              context,
              icon: Icons.close,
              label: "Discard & Back",
              gradientColors: [Color(0xFF40474D), Color(0xFF4C535B)],
              onPressed: () => Navigator.pop(context, 'discard'),
            ),
            SizedBox(height: 65),
          ],
        ),
      ),
    );

    switch (result) {
      case 'continue':
        return false;
      case 'restart':
        if (mounted) {
          setState(() {
            count = 0;
          });
        }
        return false;
      case 'discard':
        return true;
      default:
        return false;
    }
  }

  Widget _buildActionButton(
      BuildContext context, {
        required IconData icon,
        required String label,
        required List<Color> gradientColors,
        required VoidCallback onPressed,
      }) {
    return Container(
      width: 190,
      height: 70,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: gradientColors.last.withOpacity(0.3),
            blurRadius: 6,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white),
            SizedBox(width: 10),
            Text(
              label,
              style: GoogleFonts.lato(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    double progressWidth = MediaQuery.of(context).size.width * 0.4;
    double progressFraction = count / maxCount;

    return WillPopScope(
      onWillPop: _showExitConfirmation,
      child: SafeArea(
        bottom: true,
        top: true,
        child: Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            title: Text("${widget.name} challenge",
                style: GoogleFonts.lato(
                    color: Theme.of(context).primaryColor,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0,
                    fontSize: 23)),
            centerTitle: true,
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            elevation: 1,
            shadowColor: Theme.of(context).primaryColor,
            leading: IconButton(
              icon: Icon(Icons.arrow_back, color: Theme.of(context).primaryColor),
              onPressed: () async {
                final shouldPop = await _showExitConfirmation();
                if (shouldPop && mounted) {
                  Navigator.pop(context);
                }
              },
            ),
          ),
          body: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: MediaQuery.of(context).size.height,
              ),
              child: Padding(
                padding: const EdgeInsets.all(10.0),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Theme.of(context).primaryColor.withOpacity(0.1),
                        Theme.of(context).primaryColor.withOpacity(0.1)
                      ],
                    ),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(10.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(height: 20),
                        // Progress bar section
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Theme.of(context).primaryColor.withOpacity(0.2),
                                    blurRadius: 5,
                                    spreadRadius: 2,
                                  )
                                ],
                              ),
                              child: Icon(
                                Icons.location_on,
                                color: count == 0 ? Color(0xFF00800D) : Colors.orange,
                                size: 28,
                              ),
                            ),
                            Stack(
                              alignment: Alignment.centerLeft,
                              children: [
                                Container(
                                  width: progressWidth,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).primaryColor.withOpacity(0.3),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 500),
                                  width: (progressWidth * progressFraction).isNaN
                                      ? 0.0
                                      : progressWidth * progressFraction,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: count >= maxCount ? Colors.orange : Color(0xFF00800D),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ],
                            ),
                            Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Theme.of(context).primaryColor.withOpacity(0.2),
                                    blurRadius: 5,
                                    spreadRadius: 2,
                                  )
                                ],
                              ),
                              child: Icon(
                                Icons.local_fire_department,
                                color: count >= maxCount ? Colors.orange : Color(0xFF00800D),
                                size: 28,
                              ),
                            ),
                            const SizedBox(width: 5),
                            count >= maxCount ? Icon(Icons.verified, color: Colors.orange) : Icon(Icons.double_arrow),
                            const SizedBox(width: 5),
                            Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  if (count > maxCount)
                                    BoxShadow(
                                      color: Colors.yellow.withOpacity(0.5),
                                      blurRadius: 5,
                                      spreadRadius: 2,
                                    )
                                  else if (count <= maxCount)
                                    BoxShadow(
                                      color: Theme.of(context).primaryColor.withOpacity(0.2),
                                      blurRadius: 5,
                                      spreadRadius: 2,
                                    )
                                ],
                              ),
                              child: Icon(
                                Icons.flag,
                                color: count >= maxCount ? Colors.orange : Color(0xFF00800D),
                                size: 28,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 30),
                        // Record section
                        Column(
                          children: [
                            Text(
                              "Smash the best Record!",
                              style: TextStyle(fontSize: 14, color: Theme.of(context).primaryColor),
                            ),
                            SizedBox(height: 5),
                            Text(
                              widget.top == "0" ? "Let your effort be the first!" : "${widget.top} Counts",
                              style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold, color: Color(0xFF90EE90)),
                            ),
                          ],
                        ),
                        SizedBox(height: 30),
                        // Main button
                        ClipOval(
                          child: Material(
                            color: Theme.of(context).primaryColor.withOpacity(0.1),
                            child: InkWell(
                              onTap: increaseCount,
                              child: Container(
                                width: MediaQuery.of(context).size.width * 0.6,
                                height: MediaQuery.of(context).size.width * 0.6,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isTapped ? Colors.orange : Theme.of(context).primaryColor,
                                    width: isTapped ? 5 : 3,
                                  ),
                                  color: Theme.of(context).primaryColor.withOpacity(0.1),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  "$count",
                                  style: TextStyle(fontSize: 90, fontWeight: FontWeight.bold, color: Theme.of(context).primaryColor),
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: 30),

                        ElevatedButton(
                          onPressed: () async {
                            final result = await showModalBottomSheet<int>(
                              context: context,
                              isScrollControlled: true,
                              builder: (context) => _buildManualEntrySheet(),
                            );

                            if (result != null) {
                              setState(() {
                                count = result;
                                if (count > maxCount) {
                                  maxCount = count;
                                }
                              });
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Color(0xFF00800D),
                            padding: EdgeInsets.symmetric(horizontal: 30, vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            'MANUAL ENTRY',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        SizedBox(height: 20),
                        // Swipe to finish
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24.0),
                          child: GestureDetector(
                            onHorizontalDragStart: (details) {
                              if (count == 0) {
                                showDialog(
                                  context: context,
                                  builder: (context) => AlertDialog(
                                    backgroundColor: Theme.of(context).cardColor,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                    title: Row(
                                      children: [
                                        Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 30),
                                        SizedBox(width: 10),
                                        Text("Hold On!", style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).primaryColor)),
                                      ],
                                    ),
                                    content: Text(
                                      "Give it one shot before you wrap it up!",
                                      style: TextStyle(fontSize: 16, color: Theme.of(context).primaryColor),
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(context),
                                        child: Text("Okay", style: TextStyle(color: Theme.of(context).primaryColor)),
                                      ),
                                    ],
                                  ),
                                );
                              }
                            },
                            child: AbsorbPointer(
                              absorbing: count == 0,
                              child: SlideAction(
                                key: _slideKey,
                                text: "         Swipe to Finish Challenge",
                                textStyle: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                                outerColor: Color(0xFF00800D),
                                innerColor: Colors.white,
                                elevation: 8,
                                sliderButtonIcon: Icon(
                                  Icons.double_arrow_rounded,
                                  color: Color(0xFF00800D),
                                  size: 28,
                                ),
                                borderRadius: 16,
                                animationDuration: const Duration(milliseconds: 300),
                                submittedIcon: null,
                                onSubmit: () async {
                                  await Haptics.vibrate(HapticsType.success);
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => ChallengeCompletedPage(
                                        name: widget.name,
                                        top: widget.top,
                                        current: count.toString(),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: 30),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}