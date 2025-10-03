import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:haptic_feedback/haptic_feedback.dart';
import 'package:slide_to_act/slide_to_act.dart';
import '../CompletedScreen/CompletedScreen.dart';

class TimerPerformPage extends StatefulWidget {
  final String name;
  final String top;
  final String challengeName;
  final String categoryId;
  final String? previousBest;

  const TimerPerformPage({
    super.key,
    required this.challengeName,
    required this.categoryId,
    this.previousBest,
    required this.name,
    required this.top,
  });

  @override
  State<TimerPerformPage> createState() => _TimerPerformPageState();
}

class _TimerPerformPageState extends State<TimerPerformPage> with WidgetsBindingObserver{
  int millisecondsElapsed = 0;
  int secondsElapsed = 0;
  int maxSeconds = 0;
  bool isRunning = false;
  bool isStopped = false;
  Timer? _timer;
  bool isMuted = false;
  bool wasMutedBeforeBackground = false;
  final AudioPlayer _audioPlayer = AudioPlayer();
  Stopwatch _stopwatch = Stopwatch(); // Add stopw

  @override
  void initState() {
    super.initState();
    maxSeconds = int.tryParse(widget.top) ?? 0;
    WidgetsBinding.instance.addObserver(this);
    print(
        "askjfgbfkjhgkfgfk ==========================================${widget.previousBest}");
  }

  void toggleTimer() async {
    await Haptics.vibrate(HapticsType.light);

    if (isRunning) {
      _timer?.cancel();
      _stopwatch.stop();
      setState(() {
        isRunning = false;
        isStopped = true;
        millisecondsElapsed = _stopwatch.elapsedMilliseconds;
      });
    } else {
      if (!_stopwatch.isRunning) {
        _stopwatch.start();
      }

      int lastSecond = -1;

      _timer = Timer.periodic( Duration(milliseconds: 10), (timer) async {
        int currentSecond = _stopwatch.elapsedMilliseconds ~/ 1000;
        if (currentSecond != lastSecond && !isMuted) { // Check mute state
          lastSecond = currentSecond;
          await _audioPlayer.play(AssetSource('tapSound.wav'));
        }

        setState(() {
          millisecondsElapsed = _stopwatch.elapsedMilliseconds;
        });
      });

      setState(() {
        isRunning = true;
        isStopped = false;
      });
    }
  }
  void toggleMute() {
    setState(() {
      isMuted = !isMuted;
    });
  }
  void stopTimer() async {
    _timer?.cancel();
    _stopwatch.stop(); //
    await Haptics.vibrate(HapticsType.light);

    setState(() {
      millisecondsElapsed = _stopwatch.elapsedMilliseconds;
      isRunning = false;
      isStopped = true;
    });
  }

  void resetTimer() {
    _timer?.cancel();
    _stopwatch.reset();
    setState(() {
      millisecondsElapsed = 0;
      isRunning = false;
      isStopped = false;
    });
  }
  String formatTimeWithMilliseconds(int milliseconds) {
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




// Get seconds from milliseconds
  int getSeconds(int milliseconds) {
    return (milliseconds / 1000).floor();
  }

// Get milliseconds part (0-999)
  int getMilliseconds(int milliseconds) {
    return milliseconds % 1000;
  }


  // Future<bool> _showExitConfirmation() async {
  //   final result = await showModalBottomSheet<String>(
  //     context: context,
  //     isScrollControlled: true,
  //     backgroundColor: Colors.transparent,
  //     builder: (context) => Container(
  //       height: MediaQuery.of(context).size.height * 0.39,
  //       width: MediaQuery.of(context).size.width,
  //       decoration: BoxDecoration(
  //         color: Theme.of(context).scaffoldBackgroundColor,
  //         borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
  //       ),
  //       padding: EdgeInsets.all(20),
  //       child: Column(
  //         mainAxisAlignment: MainAxisAlignment.end,
  //         children: [
  //           Text(
  //             "Timer is running",
  //             style: GoogleFonts.lato(
  //               fontSize: 22,
  //               fontWeight: FontWeight.bold,
  //               color: Theme.of(context).primaryColor,
  //             ),
  //           ),
  //           Text(
  //             "What would you like to do?",
  //             style: GoogleFonts.lato(
  //               fontSize: 16,
  //               color: Theme.of(context).primaryColor.withOpacity(0.7),
  //             ),
  //           ),
  //           SizedBox(height: 20),
  //           Row(
  //             children: [
  //               _buildActionButton(
  //                 context,
  //                 icon: Icons.play_arrow,
  //                 label: "Resume",
  //                 gradientColors: [Color(0xFF90EE90)!, Color(0xFF00800D)!],
  //                 onPressed: () => Navigator.pop(context, 'resume'),
  //               ),
  //               SizedBox(width: 15),
  //               _buildActionButton(
  //                 context,
  //                 icon: Icons.replay,
  //                 label: "Restart",
  //                 gradientColors: [Color(0xFF90EE90)!, Color(0xFF00800D)!],
  //                 onPressed: () => Navigator.pop(context, 'restart'),
  //               ),
  //             ],
  //           ),
  //           SizedBox(height: 15),
  //           _buildActionButton(
  //             context,
  //             icon: Icons.close,
  //             label: "Discard & Back",
  //             gradientColors: [Color(0xFF40474D)!, Color(0xFF4C535B)!],
  //             onPressed: () => Navigator.pop(context, 'discard'),
  //           ),
  //           SizedBox(height: 65)
  //         ],
  //       ),
  //     ),
  //   );
  //
  //   switch (result) {
  //     case 'resume':
  //       toggleTimer();
  //       return false;
  //     case 'restart':
  //       resetTimer();
  //       return false;
  //     case 'discard':
  //       return true;
  //     default:
  //       return false;
  //   }
  // }

  Future<bool> _showExitConfirmation() async {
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
              "Timer is paused",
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
                  label: "Continue", // Changed from "Resume" to "Continue"
                  gradientColors: [Color(0xFF90EE90)!, Color(0xFF00800D)!],
                  onPressed: () => Navigator.pop(context, 'continue'),
                ),
                SizedBox(width: 15),
                _buildActionButton(
                  context,
                  icon: Icons.replay,
                  label: "Restart",
                  gradientColors: [Color(0xFF90EE90)!, Color(0xFF00800D)!],
                  onPressed: () => Navigator.pop(context, 'restart'),
                ),
              ],
            ),
            SizedBox(height: 15),
            _buildActionButton(
              context,
              icon: Icons.close,
              label: "Discard & Back",
              gradientColors: [Color(0xFF40474D)!, Color(0xFF4C535B)!],
              onPressed: () => Navigator.pop(context, 'discard'),
            ),
            SizedBox(height: 65)
          ],
        ),
      ),
    );

    switch (result) {
      case 'continue':
        toggleTimer();
        return false;
      case 'restart':
        resetTimer();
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
            end: Alignment.centerRight),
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
            )),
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
    double progressFraction = maxSeconds > 0
        ? (millisecondsElapsed/ maxSeconds).clamp(0.0, 1.0)
        : 0.0;

    return WillPopScope(
      onWillPop: () async {
        if (isRunning) {
          stopTimer();
          final shouldPop = await _showExitConfirmation();
          return shouldPop;
        } else {
          return true;
        }
      },
      child: SafeArea(
        bottom: true,
        top: true,
        child: Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            title: Text(
              "${widget.name} Challenge",
              style: GoogleFonts.lato(
                color: Theme.of(context).primaryColor,
                fontWeight: FontWeight.w800,
                fontSize: 23,
              ),
            ),
            centerTitle: true,
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            elevation: 1,
            leading: IconButton(
              icon: Icon(Icons.arrow_back, color: Theme.of(context).primaryColor),
              onPressed: () async {
                if (isRunning) {
                  stopTimer();
                  final shouldPop = await _showExitConfirmation();
                  if (shouldPop && mounted) Navigator.pop(context);
                } else {
                  Navigator.pop(context);
                }
              },
            ),
            actions: [
              IconButton(
                icon: Icon(
                  isMuted ? Icons.volume_off : Icons.volume_up,
                  color: Theme.of(context).primaryColor,
                ),
                onPressed: toggleMute,
              ),
            ],
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(10.0),
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  // gradient: LinearGradient(
                  //   begin: Alignment.topCenter,
                  //   end: Alignment.bottomCenter,
                  //   colors: [
                  //     Theme.of(context).primaryColor.withOpacity(0.1),
                  //     Theme.of(context).primaryColor.withOpacity(0.1)
                  //   ],
                  // ),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(10.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      SizedBox(height: 50),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          iconBox(Icons.timer_off, millisecondsElapsed == 0),
                          progressBar(progressWidth, progressFraction),
                          iconBox(Icons.timer,
                              millisecondsElapsed >= maxSeconds && maxSeconds > 0),
                          const SizedBox(width: 5),
                          millisecondsElapsed >= maxSeconds && maxSeconds > 0
                              ? Icon(Icons.verified, color: Colors.orange)
                              : Icon(Icons.double_arrow),
                          const SizedBox(width: 5),
                          iconBox(Icons.flag, millisecondsElapsed >= maxSeconds && maxSeconds > 0),
                        ],
                      ),
                      SizedBox(height: 50),
                      Column(
                        children: [
                          Text(
                            "Challenge Duration",
                            style: TextStyle(
                                fontSize: 14,
                                color: Theme.of(context).primaryColor),
                          ),
                          Text(
                            maxSeconds == "0"
                                ? "No time limit"
                                : "${formatTimeWithMilliseconds(maxSeconds)}",
                            style: TextStyle(
                              fontSize: 25,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF00800D),
                            ),
                          ),
                        ],
                      ),
                      Spacer(flex: 6),

                      isStopped == false
                          ? Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        mainAxisSize: MainAxisSize.max,
                        children: [
                          SizedBox(
                            width: 300, // set a max width
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                isRunning
                                    ? formatTimeWithMilliseconds(millisecondsElapsed)
                                    : (millisecondsElapsed > 0
                                    ? formatTimeWithMilliseconds(millisecondsElapsed)
                                    : "Start"),
                                style: TextStyle(
                                  fontSize: 80,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF06A357),
                                ),
                              ),
                            ),
                          ),
                          SizedBox(
                            height: 150,
                          ),
                          ClipOval(
                            child: Material(
                              child: InkWell(
                                onTap: toggleTimer,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(50),
                                  child: Container(
                                    width: isRunning
                                        ? MediaQuery.of(context).size.width *
                                        0.2
                                        : MediaQuery.of(context).size.width *
                                        0.2,
                                    height: isRunning
                                        ? MediaQuery.of(context).size.width *
                                        0.2
                                        : MediaQuery.of(context).size.width *
                                        0.2,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: isRunning
                                            ? Colors.orange
                                            : Color(0xFF06A357),
                                        width: isRunning ? 5 : 3,
                                      ),
                                      color: Theme.of(context)
                                          .primaryColor
                                          .withOpacity(0.1),
                                    ),
                                    alignment: Alignment.center,
                                    child: Icon(
                                      Icons.touch_app,
                                      size: 50,
                                      color: Theme.of(context).primaryColor,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      )
                          : RichText(
                        text: TextSpan(
                          text: '⏱ Completed in ',
                          style: TextStyle(
                              fontSize: 25,
                              color: Theme.of(context).primaryColor),
                          children: <TextSpan>[
                            TextSpan(
                              text: formatTimeWithMilliseconds(millisecondsElapsed),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.teal,
                              ),
                            ),
                          ],
                        ),
                      ),

                      SizedBox(height: 50),
                      Spacer(),
                      Spacer(),
                      if (!isRunning && isStopped)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24.0, vertical: 16.0),
                          child: GestureDetector(
                            onHorizontalDragStart: (details) {
                              if (millisecondsElapsed == 0) {
                                showDialog(
                                  context: context,
                                  builder: (context) => AlertDialog(
                                    backgroundColor: Theme.of(context).cardColor,
                                    shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(20)),
                                    title: Row(
                                      children: [
                                        Icon(Icons.warning_amber_rounded,
                                            color: Colors.orange, size: 30),
                                        SizedBox(width: 10),
                                        Text("Hold On!",
                                            style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color: Theme.of(context)
                                                    .primaryColor)),
                                      ],
                                    ),
                                    content: Text(
                                      "Please complete the challenge before finishing!",
                                      style: TextStyle(
                                          fontSize: 16,
                                          color: Theme.of(context).primaryColor),
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(context),
                                        child: Text("Okay",
                                            style: TextStyle(
                                                color: Theme.of(context)
                                                    .primaryColor)),
                                      ),
                                    ],
                                  ),
                                );
                              }
                            },
                            child: AbsorbPointer(
                              absorbing: millisecondsElapsed == 0,
                              child: SlideAction(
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
                                animationDuration:
                                const Duration(milliseconds: 300),
                                submittedIcon: null,
                                onSubmit: () async {
                                  await Haptics.vibrate(HapticsType.success);
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          CustomizedChallengeCompletedPage(
                                            name: widget.name,
                                            current: millisecondsElapsed.toString(),
                                            previousBest: widget.top,
                                            challengeType: "timer",
                                            categoryId: widget.categoryId,
                                          ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),

                      // Stop button when running
                      if (isRunning)
                        GestureDetector(
                          onTap: stopTimer,
                          child: Container(
                            width: MediaQuery.of(context).size.width * 0.7,
                            padding: EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: Theme.of(context).primaryColor,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            alignment: Alignment.center,
                            child: Column(
                              children: [
                                Text(
                                  "Stop",
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color:
                                    Theme.of(context).scaffoldBackgroundColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      SizedBox(height: 30),
                      Spacer(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget iconBox(IconData icon, bool isHighlighted) {
    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: isHighlighted
                ? Colors.orange.withOpacity(0.5)
                : Theme.of(context).primaryColor.withOpacity(0.2),
            blurRadius: 5,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Icon(icon,
          color: isHighlighted ? Colors.orange : Color(0xFF00800D), size: 28),
    );
  }

  Widget progressBar(double width, double fraction) {
    return Stack(
      alignment: Alignment.centerLeft,
      children: [
        Container(
          width: width,
          height: 8,
          decoration: BoxDecoration(
            color: Theme.of(context).primaryColor.withOpacity(0.3),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        AnimatedContainer(
          duration: const Duration(milliseconds: 100),
          width: width * fraction,
          height: 8,
          decoration: BoxDecoration(
            color: millisecondsElapsed >= maxSeconds && maxSeconds > 0
                ? Colors.orange
                : Color(0xFF00800D),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ],
    );
  }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.paused) {
      // App going to background
      if (!isMuted) {
        wasMutedBeforeBackground = false;
        setState(() {
          isMuted = true;
        });
      } else {
        wasMutedBeforeBackground = true;
      }
    } else if (state == AppLifecycleState.resumed) {
      // App returning to foreground
      if (!wasMutedBeforeBackground) {
        setState(() {
          isMuted = false;
        });
      }
    }
  }
  @override
  void dispose() {
    _timer?.cancel();
    _stopwatch.stop();
    _audioPlayer.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
