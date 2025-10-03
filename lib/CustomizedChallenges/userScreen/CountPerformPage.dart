// import 'package:dietplanner/CustomizedChallenges/CompletedScreen/CompletedScreen.dart';
// import 'package:flutter/material.dart';
// import 'package:google_fonts/google_fonts.dart';
// import 'package:haptic_feedback/haptic_feedback.dart';
// import 'package:slide_to_act/slide_to_act.dart';
//
// class CountPerformPage extends StatefulWidget {
//   final String challengeName;
//   final String categoryId;
//   final String? previousBest;
//
//   const CountPerformPage({
//     Key? key,
//     required this.challengeName,
//     required this.categoryId,
//     this.previousBest,
//   }) : super(key: key);
//
//   @override
//   _CountPerformPageState createState() => _CountPerformPageState();
// }
//
// class _CountPerformPageState extends State<CountPerformPage> {
//   final GlobalKey<SlideActionState> _slideKey = GlobalKey();
//   final TextEditingController _countController = TextEditingController();
//   final FocusNode _countFocusNode = FocusNode();
//   bool isTapped = false;
//
//   int count = 0;
//   int maxCount = 0;
//   int previousBest =0;
//   bool _isCounting = false;
//
//   @override
//   void initState() {
//     super.initState();
//     previousBest = widget.previousBest != null
//         ? int.tryParse(widget.previousBest!) ?? 0
//         : 0;
//     maxCount = widget.previousBest != null
//         ? int.tryParse(widget.previousBest!) ?? 0
//         : 0;
//     _countController.addListener(_updateCount);
//   }
//
//   void _updateCount() {
//     final text = _countController.text;
//     if (text.isNotEmpty) {
//       setState(() {
//         count = int.tryParse(text) ?? 0;
//         if (count > maxCount) {
//           maxCount = count;
//         }
//       });
//     } else {
//       setState(() {
//         count = 0;
//       });
//     }
//   }
//
//   void _startCounting() {
//     setState(() {
//       _isCounting = true;
//       count = 0;
//       _countController.text = '';
//     });
//   }
//
//   void _incrementCount() async  {
//     setState(() {
//       count++;
//       isTapped = true;
//       _countController.text = count.toString();
//     });
//     await Future.delayed(const Duration(milliseconds: 200), () {
//       if (mounted) {
//         setState(() {
//           isTapped = false;
//         });
//       }
//     });
//     Haptics.vibrate(HapticsType.light);
//   }
//
//   void _resetChallenge() {
//     setState(() {
//       count = 0;
//       _countController.text = '';
//       _isCounting = false;
//     });
//   }
//
//   @override
//   void dispose() {
//     _countController.dispose();
//     _countFocusNode.dispose();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     double progressWidth = MediaQuery.of(context).size.width * 0.4;
//     double progressFraction = maxCount > 0 ? count / maxCount : 0.0;
//
//     return WillPopScope(
//       onWillPop: () async {
//         if (count > 0) {
//           return await _showExitConfirmation();
//         }
//         return true;
//       },
//       child: SafeArea(
//         bottom: true,
//         top: true,
//         child: Scaffold(
//           backgroundColor: Theme.of(context).scaffoldBackgroundColor,
//           appBar: AppBar(
//             title: Text(widget.challengeName,
//                 style: GoogleFonts.lato(
//                   color: Theme.of(context).primaryColor,
//                   fontWeight: FontWeight.w800,
//                   fontSize: 23,
//                 )),
//             centerTitle: true,
//             backgroundColor: Theme.of(context).scaffoldBackgroundColor,
//             elevation: 1,
//             leading: IconButton(
//               icon: Icon(Icons.arrow_back, color: Theme.of(context).primaryColor),
//               onPressed: () async {
//                 if (count > 0) {
//                   final shouldPop = await _showExitConfirmation();
//                   if (shouldPop && mounted) {
//                     Navigator.pop(context);
//                   }
//                 } else {
//                   Navigator.pop(context);
//                 }
//               },
//             ),
//           ),
//           body: !_isCounting
//               ? _buildReadyScreen(context) // Full-screen ready state
//               : _buildCountingScreen(context, progressWidth, progressFraction),
//         ),
//       ),
//     );
//   }
//
//   Widget _buildReadyScreen(BuildContext context) {
//     return Container(
//       decoration: BoxDecoration(
//         gradient: LinearGradient(
//           begin: Alignment.topCenter,
//           end: Alignment.bottomCenter,
//           colors: [
//             Color(0xFF06A357).withOpacity(0.1),
//             Color(0xFF022f18).withOpacity(0.2),
//           ],
//         ),
//       ),
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           // Large centered icon
//           Container(
//             width: 180,
//             height: 180,
//             decoration: BoxDecoration(
//               color: Colors.white,
//               shape: BoxShape.circle,
//               boxShadow: [
//                 BoxShadow(
//                   color: Color(0xFF06A357).withOpacity(0.3),
//                   blurRadius: 10,
//                   spreadRadius: 3,
//                 ),
//               ],
//             ),
//             child: Icon(
//               Icons.touch_app,
//               size: 80,
//               color: Color(0xFF06A357),
//             ),
//           ),
//           SizedBox(height: 40),
//
//           // Challenge title
//           Text(
//             widget.challengeName.toUpperCase(),
//             style: GoogleFonts.lato(
//               fontSize: 28,
//               fontWeight: FontWeight.bold,
//               color: Color(0xFF06A357),
//               letterSpacing: 1.5,
//             ),
//           ),
//           SizedBox(height: 10),
//
//           // Previous best (if available)
//           if (maxCount > 0)
//             Text(
//               "Previous Best: $maxCount",
//               style: TextStyle(
//                 fontSize: 18,
//                 color: Theme.of(context).primaryColor.withOpacity(0.8),
//               ),
//             ),
//           SizedBox(height: 30),
//
//           // Instructions
//           Padding(
//             padding: EdgeInsets.symmetric(horizontal: 40.0),
//             child: Text(
//               "Tap the button below to start counting your ${widget.challengeName.toLowerCase()} repetitions",
//               textAlign: TextAlign.center,
//               style: TextStyle(
//                 fontSize: 16,
//                 color: Theme.of(context).primaryColor.withOpacity(0.7),
//               ),
//             ),
//           ),
//           SizedBox(height: 40),
//
//           // Start button
//           Container(
//             width: MediaQuery.of(context).size.width * 0.7,
//             height: 70,
//             decoration: BoxDecoration(
//               borderRadius: BorderRadius.circular(20),
//               gradient: LinearGradient(
//                 colors: [Color(0xFF06A357), Color(0xFF033E20)],
//                 begin: Alignment.topLeft,
//                 end: Alignment.bottomRight,
//               ),
//               boxShadow: [
//                 BoxShadow(
//                   color: Color(0xFF06A357).withOpacity(0.4),
//                   blurRadius: 8,
//                   offset: Offset(0, 4),
//                 )
//               ],
//             ),
//             child: ElevatedButton(
//               style: ElevatedButton.styleFrom(
//                 backgroundColor: Colors.transparent,
//                 shadowColor: Colors.transparent,
//                 shape: RoundedRectangleBorder(
//                   borderRadius: BorderRadius.circular(20),
//                 ),
//               ),
//               onPressed: _startCounting,
//               child: Text(
//                 'START COUNTING',
//                 style: GoogleFonts.lato(
//                   fontSize: 18,
//                   fontWeight: FontWeight.bold,
//                   color: Colors.white,
//                   letterSpacing: 1.2,
//                 ),
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
//
//   Widget _buildCountingScreen(
//       BuildContext context, double progressWidth, double progressFraction) {
//     return SingleChildScrollView(
//       child: Padding(
//         padding: const EdgeInsets.all(16.0),
//         child: Column(
//           mainAxisSize: MainAxisSize.max, // Use min to avoid taking full height
//           children: [
//
//             Row(
//               mainAxisAlignment: MainAxisAlignment.center,
//               children: [
//                 Container(
//                   width: 50,
//                   height: 50,
//                   decoration: BoxDecoration(
//                     color: Colors.white,
//                     shape: BoxShape.circle,
//                     boxShadow: [
//                       BoxShadow(
//                         color: Theme.of(context).primaryColor.withOpacity(0.2),
//                         blurRadius: 5,
//                         spreadRadius: 2,
//                       )
//                     ],
//                   ),
//                   child: Icon(
//                     Icons.play_arrow,
//                     color: count == 0 ? Color(0xFF06A357) : Colors.orange,
//                     size: 28,
//                   ),
//                 ),
//                 Stack(
//                   alignment: Alignment.centerLeft,
//                   children: [
//                     Container(
//                       width: progressWidth,
//                       height: 8,
//                       decoration: BoxDecoration(
//                         color: Theme.of(context).primaryColor.withOpacity(0.3),
//                         borderRadius: BorderRadius.circular(4),
//                       ),
//                     ),
//                     AnimatedContainer(
//                       duration: const Duration(milliseconds: 500),
//                       width: (progressWidth * progressFraction).isNaN
//                           ? 0.0
//                           : progressWidth * progressFraction,
//                       height: 8,
//                       decoration: BoxDecoration(
//                         color: count >= maxCount ? Colors.orange : Color(0xFF06A357),
//                         borderRadius: BorderRadius.circular(4),
//                       ),
//                     ),
//                   ],
//                 ),
//                 Container(
//                   width: 50,
//                   height: 50,
//                   decoration: BoxDecoration(
//                     color: Colors.white,
//                     shape: BoxShape.circle,
//                     boxShadow: [
//                       BoxShadow(
//                         color: count >= maxCount
//                             ? Colors.orange.withOpacity(0.3)
//                             : Theme.of(context).primaryColor.withOpacity(0.2),
//                         blurRadius: 5,
//                         spreadRadius: 2,
//                       )
//                     ],
//                   ),
//                   child: Icon(
//                     Icons.flag,
//                     color: count >= maxCount ? Colors.orange : Color(0xFF06A357),
//                     size: 28,
//                   ),
//                 ),
//               ],
//             ),
//             SizedBox(height: 20),
//             // Column(
//             //   children: [
//             //     Text(
//             //       previousBest > 0 ? "Beat your best record!" : "Create Your Own Record",
//             //       style: TextStyle(
//             //         fontSize: 14,
//             //         color: Theme.of(context).primaryColor,
//             //       ),
//             //     ),
//             //     Text(
//             //       previousBest == 0 ? "Set your first record!" : "Previous Best: $previousBest",
//             //       style: TextStyle(
//             //         fontSize: 20, // Reduced from 25
//             //         fontWeight: FontWeight.bold,
//             //         color: Color(0xFF06A357),
//             //       ),
//             //     ),
//             //   ],
//             // ),
//             // SizedBox(height: 30), // Reduced from 60
//
//             // Count display
//             Text(
//               "$count",
//               style: GoogleFonts.lato(
//                 fontSize: 100, // Reduced from 150
//                 fontWeight: FontWeight.w900,
//                 color: Color(0xFF06A357),
//               ),
//             ),
//             SizedBox(height: 30), // Reduced from 20
//
//             // Tap button
//             GestureDetector(
//               onTap: _incrementCount,
//               child: Container(
//                 width: 80, // Reduced from 100
//                 height: 80, // Reduced from 100
//                 decoration: BoxDecoration(
//                   shape: BoxShape.circle,
//                   color: Color(0xFF06A357).withOpacity(0.1),
//                   border: Border.all(
//                     color: isTapped ? Colors.orange : Theme.of(context).primaryColor,
//                     width: isTapped ? 5 : 3,
//                   ),
//                 ),
//                 child: Center(
//                   child: Icon(
//                     Icons.touch_app,
//                     size: 40, // Reduced from 50
//                     color: Color(0xFF06A357),
//                   ),
//                 ),
//               ),
//             ),
//             SizedBox(height: 25), // Reduced from 20
//             Text(
//               "Tap to count",
//               style: TextStyle(
//                 fontSize: 14, // Reduced from 16
//                 color: Theme.of(context).primaryColor.withOpacity(0.7),
//               ),
//             ),
//             SizedBox(height: 50), // Reduced from 20
//             // Buttons
//             Row(
//               mainAxisAlignment: MainAxisAlignment.center,
//               children: [
//                 ElevatedButton(
//                   onPressed: _resetChallenge,
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor: Colors.red,
//                     padding: EdgeInsets.symmetric(horizontal: 24, vertical: 10), // Reduced padding
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(10), // Reduced radius
//                     ),
//                   ),
//                   child: Text(
//                     'RESET',
//                     style: TextStyle(
//                       fontSize: 14, // Reduced from 16
//                       fontWeight: FontWeight.bold,
//                       color: Colors.white,
//                     ),
//                   ),
//                 ),
//                 SizedBox(width: 16), // Reduced from 20
//                 ElevatedButton(
//                   onPressed: () {
//                     showModalBottomSheet(
//                       context: context,
//                       isScrollControlled: true,
//                       builder: (context) => _buildManualEntrySheet(),
//                     );
//                   },
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor: Color(0xFF06A357),
//                     padding: EdgeInsets.symmetric(horizontal: 24, vertical: 10), // Reduced padding
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(10), // Reduced radius
//                     ),
//                   ),
//                   child: Text(
//                     'MANUAL ENTRY',
//                     style: TextStyle(
//                       fontSize: 14, // Reduced from 16
//                       fontWeight: FontWeight.bold,
//                       color: Colors.white,
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//             SizedBox(height: 50),
//             if (count > 0)
//               Padding(
//                 padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0), // Reduced vertical padding
//                 child: SlideAction(
//                   key: _slideKey,
//                   text: "SWIPE TO FINISH",
//                   textStyle: GoogleFonts.lato(
//                     color: Colors.white,
//                     fontSize: 14, // Reduced from 16
//                     fontWeight: FontWeight.bold,
//                   ),
//                   outerColor: Color(0xFF06A357),
//                   innerColor: Colors.white,
//                   elevation: 8,
//                   sliderButtonIcon: Icon(
//                     Icons.double_arrow_rounded,
//                     color: Color(0xFF06A357),
//                     size: 24, // Reduced from 28
//                   ),
//                   borderRadius: 12, // Reduced from 16
//                   onSubmit: () async {
//                     await Haptics.vibrate(HapticsType.success);
//                     Navigator.push(
//                       context,
//                       MaterialPageRoute(
//                         builder: (context) => CustomizedChallengeCompletedPage(
//                           name: widget.challengeName,
//                           previousBest: maxCount.toString(),
//                           current: count.toString(),
//                           categoryId: widget.categoryId,
//                           challengeType: 'count',
//                         ),
//                       ),
//                     );
//                   },
//                 ),
//               ),
//             SizedBox(height: 25), // Reduced from 30
//           ],
//         ),
//       ),
//     );
//   }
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
//               controller: _countController,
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
//                 Navigator.pop(context);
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
//   Future<bool> _showExitConfirmation() async {
//     final result = await showModalBottomSheet<String>(
//       context: context,
//       isScrollControlled: true,
//       backgroundColor: Colors.transparent,
//       builder: (context) => Container(
//         height: MediaQuery.of(context).size.height * 0.39,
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
//               style: TextStyle(
//                 fontSize: 22,
//                 fontWeight: FontWeight.bold,
//                 color: Theme.of(context).primaryColor,
//               ),
//             ),
//             Text(
//               "What would you like to do?",
//               style: TextStyle(
//                 fontSize: 16,
//                 color: Theme.of(context).primaryColor.withOpacity(0.7),
//               ),
//             ),
//             SizedBox(height: 20),
//             Row(
//               children: [
//                 _buildActionButton(
//                   icon: Icons.play_arrow,
//                   label: "Continue",
//                   gradientColors: [Color(0xFF90EE90), Color(0xFF06A357)],
//                   onPressed: () => Navigator.pop(context, 'continue'),
//                 ),
//                 SizedBox(width: 15),
//                 _buildActionButton(
//                   icon: Icons.replay,
//                   label: "Restart",
//                   gradientColors: [Color(0xFF90EE90), Color(0xFF06A357)],
//                   onPressed: () {
//                     _resetChallenge();
//                     Navigator.pop(context, 'restart');
//                   },
//                 ),
//               ],
//             ),
//             SizedBox(height: 15),
//             _buildActionButton(
//               icon: Icons.close,
//               label: "Discard",
//               gradientColors: [Colors.grey.shade600, Colors.grey.shade800],
//               onPressed: () => Navigator.pop(context, 'discard'),
//             ),
//             SizedBox(height: 65),
//           ],
//         ),
//       ),
//     );
//
//     return result == 'discard';
//   }
//
//   Widget _buildActionButton({
//     required IconData icon,
//     required String label,
//     required List<Color> gradientColors,
//     required VoidCallback onPressed,
//   }) {
//     return Expanded(
//       child: Container(
//         height: 70,
//         decoration: BoxDecoration(
//           gradient: LinearGradient(
//             colors: gradientColors,
//             begin: Alignment.centerLeft,
//             end: Alignment.centerRight,
//           ),
//           borderRadius: BorderRadius.circular(12),
//           boxShadow: [
//             BoxShadow(
//               color: gradientColors.last.withOpacity(0.3),
//               blurRadius: 6,
//               offset: Offset(0, 3),
//             ),
//           ],
//         ),
//         child: ElevatedButton(
//           onPressed: onPressed,
//           style: ElevatedButton.styleFrom(
//             backgroundColor: Colors.transparent,
//             shadowColor: Colors.transparent,
//             shape: RoundedRectangleBorder(
//               borderRadius: BorderRadius.circular(12),
//             ),
//           ),
//           child: Row(
//             mainAxisAlignment: MainAxisAlignment.center,
//             children: [
//               Icon(icon, color: Colors.white),
//               SizedBox(width: 10),
//               Text(
//                 label,
//                 style: TextStyle(
//                   color: Colors.white,
//                   fontSize: 16,
//                   fontWeight: FontWeight.bold,
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }
//
// class ChallengeCtedPage extends StatefulWidget {
//   const ChallengeCtedPage({super.key});
//
//   @override
//   State<ChallengeCtedPage> createState() => _ChallengeCtedPageState();
// }
//
// class _ChallengeCtedPageState extends State<ChallengeCtedPage> {
//   @override
//   Widget build(BuildContext context) {
//     return Placeholder();
//   }
// }


import 'package:dietplanner/CustomizedChallenges/CompletedScreen/CompletedScreen.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:haptic_feedback/haptic_feedback.dart';
import 'package:slide_to_act/slide_to_act.dart';

class CountPerformPage extends StatefulWidget {
  final String challengeName;
  final String categoryId;
  final String? previousBest;

  const CountPerformPage({
    Key? key,
    required this.challengeName,
    required this.categoryId,
    this.previousBest,
  }) : super(key: key);

  @override
  _CountPerformPageState createState() => _CountPerformPageState();
}

class _CountPerformPageState extends State<CountPerformPage> {
  final GlobalKey<SlideActionState> _slideKey = GlobalKey();
  final TextEditingController _countController = TextEditingController();
  final FocusNode _countFocusNode = FocusNode();
  bool isTapped = false;

  int count = 0;
  int maxCount = 0;
  int previousBest = 0;
  bool _isCounting = false;

  @override
  void initState() {
    super.initState();
    previousBest = widget.previousBest != null
        ? int.tryParse(widget.previousBest!) ?? 0
        : 0;
    maxCount = widget.previousBest != null
        ? int.tryParse(widget.previousBest!) ?? 0
        : 0;
    _countController.addListener(_updateCount);
  }

  void _updateCount() {
    final text = _countController.text;
    if (text.isNotEmpty) {
      setState(() {
        count = int.tryParse(text) ?? 0;
        if (count > maxCount) {
          maxCount = count;
        }
      });
    } else {
      setState(() {
        count = 0;
      });
    }
  }

  void _startCounting() {
    setState(() {
      _isCounting = true;
      count = 0;
      _countController.text = '';
    });
  }

  void _incrementCount() async {
    setState(() {
      count++;
      isTapped = true;
      _countController.text = count.toString();
    });
    await Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) {
        setState(() {
          isTapped = false;
        });
      }
    });
    Haptics.vibrate(HapticsType.light);
  }

  void _resetChallenge() {
    setState(() {
      count = 0;
      _countController.text = '';
      _isCounting = false;
    });
  }

  @override
  void dispose() {
    _countController.dispose();
    _countFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final screenWidth = screenSize.width;
    final screenHeight = screenSize.height;
    final isPortrait = screenHeight > screenWidth;

    // Responsive scaling factors
    final double scaleFactor = isPortrait ? screenHeight / 812 : screenWidth / 812;
    final double fontSizeFactor = isPortrait ? screenHeight / 812 : screenWidth / 812;

    double progressWidth = screenWidth * 0.6;
    double progressFraction = maxCount > 0 ? count / maxCount : 0.0;

    return WillPopScope(
      onWillPop: () async {
        if (count > 0) {
          return await _showExitConfirmation();
        }
        return true;
      },
      child: SafeArea(
        bottom: true,
        top: true,
        child: Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            title: Text(widget.challengeName,
                style: GoogleFonts.lato(
                  color: Theme.of(context).primaryColor,
                  fontWeight: FontWeight.w800,
                  fontSize: 23 * fontSizeFactor,
                )),
            centerTitle: true,
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            elevation: 1,
            leading: IconButton(
              icon: Icon(Icons.arrow_back, color: Theme.of(context).primaryColor),
              onPressed: () async {
                if (count > 0) {
                  final shouldPop = await _showExitConfirmation();
                  if (shouldPop && mounted) {
                    Navigator.pop(context);
                  }
                } else {
                  Navigator.pop(context);
                }
              },
            ),
          ),
          body: !_isCounting
              ? _buildReadyScreen(context, screenWidth, screenHeight, fontSizeFactor)
              : _buildCountingScreen(context, progressWidth, progressFraction, screenWidth, screenHeight, fontSizeFactor),
        ),
      ),
    );
  }

  Widget _buildReadyScreen(BuildContext context, double screenWidth, double screenHeight, double fontSizeFactor) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF06A357).withOpacity(0.1),
            Color(0xFF022f18).withOpacity(0.2),
          ],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Large centered icon
          Container(
            width: screenWidth * 0.4,
            height: screenWidth * 0.4,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Color(0xFF06A357).withOpacity(0.3),
                  blurRadius: 10,
                  spreadRadius: 3,
                ),
              ],
            ),
            child: Icon(
              Icons.touch_app,
              size: screenWidth * 0.15,
              color: Color(0xFF06A357),
            ),
          ),
          SizedBox(height: screenHeight * 0.04),

          // Challenge title
          Text(
            widget.challengeName.toUpperCase(),
            style: GoogleFonts.lato(
              fontSize: 28 * fontSizeFactor,
              fontWeight: FontWeight.bold,
              color: Color(0xFF06A357),
              letterSpacing: 1.5,
            ),
          ),
          SizedBox(height: screenHeight * 0.01),

          // Previous best (if available)
          if (maxCount > 0)
            Text(
              "Previous Best: $maxCount",
              style: TextStyle(
                fontSize: 18 * fontSizeFactor,
                color: Theme.of(context).primaryColor.withOpacity(0.8),
              ),
            ),
          SizedBox(height: screenHeight * 0.03),

          // Instructions
          Padding(
            padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.1),
            child: Text(
              "Tap the button below to start counting your ${widget.challengeName.toLowerCase()} repetitions",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16 * fontSizeFactor,
                color: Theme.of(context).primaryColor.withOpacity(0.7),
              ),
            ),
          ),
          SizedBox(height: screenHeight * 0.04),

          // Start button
          Container(
            width: screenWidth * 0.7,
            height: screenHeight * 0.08,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: LinearGradient(
                colors: [Color(0xFF06A357), Color(0xFF033E20)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: Color(0xFF06A357).withOpacity(0.4),
                  blurRadius: 8,
                  offset: Offset(0, 4),
                )
              ],
            ),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              onPressed: _startCounting,
              child: Text(
                'START COUNTING',
                style: GoogleFonts.lato(
                  fontSize: 18 * fontSizeFactor,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 1.2,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCountingScreen(
      BuildContext context, double progressWidth, double progressFraction,
      double screenWidth, double screenHeight, double fontSizeFactor) {
    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.all(screenWidth * 0.04),
        child: Column(
          mainAxisSize: MainAxisSize.max,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: screenWidth * 0.12,
                  height: screenWidth * 0.12,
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
                    Icons.play_arrow,
                    color: count == 0 ? Color(0xFF06A357) : Colors.orange,
                    size: screenWidth * 0.06,
                  ),
                ),
                Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    Container(
                      width: progressWidth,
                      height: screenHeight * 0.01,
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
                      height: screenHeight * 0.01,
                      decoration: BoxDecoration(
                        color: count >= maxCount ? Colors.orange : Color(0xFF06A357),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ],
                ),
                Container(
                  width: screenWidth * 0.12,
                  height: screenWidth * 0.12,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: count >= maxCount
                            ? Colors.orange.withOpacity(0.3)
                            : Theme.of(context).primaryColor.withOpacity(0.2),
                        blurRadius: 5,
                        spreadRadius: 2,
                      )
                    ],
                  ),
                  child: Icon(
                    Icons.flag,
                    color: count >= maxCount ? Colors.orange : Color(0xFF06A357),
                    size: screenWidth * 0.06,
                  ),
                ),
              ],
            ),
            SizedBox(height: screenHeight * 0.02),
            Column(
              children: [
                Text(
                  previousBest > 0 ? "Beat your best record!" : "Create Your Own Record",
                  style: TextStyle(
                    fontSize: 14,
                    color: Theme.of(context).primaryColor,
                  ),
                ),
                Text(
                  previousBest == 0 ? "Set your first record!" : "Previous Best: $previousBest",
                  style: TextStyle(
                    fontSize: 20, // Reduced from 25
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF06A357),
                  ),
                ),
              ],
            ),
            SizedBox(
              height: screenHeight * 0.30,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  "$count",
                  style: GoogleFonts.lato(
                    fontSize: (screenHeight * 0.19) / (count.toString().length > 3 ? 1.5 : 1),
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF06A357),
                  ),
                ),
              ),
            ),

            SizedBox(height: screenHeight * 0.03),



            // Tap button
            GestureDetector(
              onTap: _incrementCount,
              child: Container(
                width: screenWidth * 0.2,
                height: screenWidth * 0.2,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFF06A357).withOpacity(0.1),
                  border: Border.all(
                    color: isTapped ? Colors.orange : Theme.of(context).primaryColor,
                    width: isTapped ? 5 : 3,
                  ),
                ),
                child: Center(
                  child: Icon(
                    Icons.touch_app,
                    size: screenWidth * 0.1,
                    color: Color(0xFF06A357),
                  ),
                ),
              ),
            ),
            SizedBox(height: screenHeight * 0.025),
            Text(
              "Tap to count",
              style: TextStyle(
                fontSize: 14 * fontSizeFactor,
                color: Theme.of(context).primaryColor.withOpacity(0.7),
              ),
            ),
            SizedBox(height: screenHeight * 0.05),

            // Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton(
                  onPressed: _resetChallenge,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    padding: EdgeInsets.symmetric(
                      horizontal: screenWidth * 0.06,
                      vertical: screenHeight * 0.015,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    'RESET',
                    style: TextStyle(
                      fontSize: 14 * fontSizeFactor,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
                SizedBox(width: screenWidth * 0.04),
                ElevatedButton(
                  onPressed: () {
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      builder: (context) => _buildManualEntrySheet(screenWidth, fontSizeFactor),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color(0xFF06A357),
                    padding: EdgeInsets.symmetric(
                      horizontal: screenWidth * 0.06,
                      vertical: screenHeight * 0.015,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    'MANUAL ENTRY',
                    style: TextStyle(
                      fontSize: 14 * fontSizeFactor,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: screenHeight * 0.05),

            if (count > 0)
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: screenWidth * 0.06,
                  vertical: screenHeight * 0.015,
                ),
                child: SlideAction(
                  key: _slideKey,
                  text: "SWIPE TO FINISH",
                  textStyle: GoogleFonts.lato(
                    color: Colors.white,
                    fontSize: 14 * fontSizeFactor,
                    fontWeight: FontWeight.bold,
                  ),
                  outerColor: Color(0xFF06A357),
                  innerColor: Colors.white,
                  elevation: 8,
                  sliderButtonIcon: Icon(
                    Icons.double_arrow_rounded,
                    color: Color(0xFF06A357),
                    size: screenWidth * 0.06,
                  ),
                  borderRadius: 12,
                  onSubmit: () async {
                    await Haptics.vibrate(HapticsType.success);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => CustomizedChallengeCompletedPage(
                          name: widget.challengeName,
                          previousBest: maxCount.toString(),
                          current: count.toString(),
                          categoryId: widget.categoryId,
                          challengeType: 'count',
                        ),
                      ),
                    );
                  },
                ),
              ),
            SizedBox(height: screenHeight * 0.025),
          ],
        ),
      ),
    );
  }

  Widget _buildManualEntrySheet(double screenWidth, double fontSizeFactor) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        padding: EdgeInsets.all(screenWidth * 0.05),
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
                fontSize: 20 * fontSizeFactor,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).primaryColor,
              ),
            ),
            SizedBox(height: screenWidth * 0.05),
            TextField(
              controller: _countController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'COUNT',
                border: OutlineInputBorder(),
                filled: true,
              ),
              style: TextStyle(fontSize: 24 * fontSizeFactor),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: screenWidth * 0.05),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: Text('DONE'),
            ),
            SizedBox(height: screenWidth * 0.025),
          ],
        ),
      ),
    );
  }

  Future<bool> _showExitConfirmation() async {
    final screenHeight = MediaQuery.of(context).size.height;

    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: screenHeight * 0.39,
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
        ),
        padding: EdgeInsets.all(screenHeight * 0.02),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              "Challenge in progress!",
              style: TextStyle(
                fontSize: 22 * (screenHeight / 812),
                fontWeight: FontWeight.bold,
                color: Theme.of(context).primaryColor,
              ),
            ),
            Text(
              "What would you like to do?",
              style: TextStyle(
                fontSize: 16 * (screenHeight / 812),
                color: Theme.of(context).primaryColor.withOpacity(0.7),
              ),
            ),
            SizedBox(height: screenHeight * 0.02),
            Row(
              children: [
                _buildActionButton(
                  icon: Icons.play_arrow,
                  label: "Continue",
                  gradientColors: [Color(0xFF90EE90), Color(0xFF06A357)],
                  onPressed: () => Navigator.pop(context, 'continue'),
                ),
                SizedBox(width: screenHeight * 0.015),
                _buildActionButton(
                  icon: Icons.replay,
                  label: "Restart",
                  gradientColors: [Color(0xFF90EE90), Color(0xFF06A357)],
                  onPressed: () {
                    _resetChallenge();
                    Navigator.pop(context, 'restart');
                  },
                ),
              ],
            ),
            SizedBox(height: screenHeight * 0.015),
            _buildActionButton(
              icon: Icons.close,
              label: "Discard",
              gradientColors: [Colors.grey.shade600, Colors.grey.shade800],
              onPressed: () => Navigator.pop(context, 'discard'),
            ),
            SizedBox(height: screenHeight * 0.065),
          ],
        ),
      ),
    );

    return result == 'discard';
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required List<Color> gradientColors,
    required VoidCallback onPressed,
  }) {
    final screenHeight = MediaQuery.of(context).size.height;

    return Expanded(
      child: Container(
        height: screenHeight * 0.08,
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
              SizedBox(width: screenHeight * 0.01),
              Text(
                label,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16 * (screenHeight / 812),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ChallengeCtedPage extends StatefulWidget {
  const ChallengeCtedPage({super.key});

  @override
  State<ChallengeCtedPage> createState() => _ChallengeCtedPageState();
}

class _ChallengeCtedPageState extends State<ChallengeCtedPage> {
  @override
  Widget build(BuildContext context) {
    return Placeholder();
  }
}