
import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:haptic_feedback/haptic_feedback.dart';
import 'package:slide_to_act/slide_to_act.dart';
import 'CompletedScreen.dart';

class PerformPlankPage extends StatefulWidget {
  final String name;
  final String top;

  const PerformPlankPage({
    super.key,
    required this.name,
    required this.top,
  });

  @override
  State<PerformPlankPage> createState() => _PerformPlankPageState();
}

class _PerformPlankPageState extends State<PerformPlankPage> with WidgetsBindingObserver{
  int secondsElapsed = 0;
  int maxSeconds = 0;
  bool isRunning = false;
  bool isStopped = false;
  bool isMuted = false;
  bool wasMutedBeforeBackground = false;

  Timer? _timer;
  final AudioPlayer _audioPlayer = AudioPlayer();

  @override
  void initState() {
    super.initState();
    maxSeconds = int.parse(widget.top);
    WidgetsBinding.instance.addObserver(this);
  }


  void toggleTimer() async {
    await Haptics.vibrate(HapticsType.light);

    if (isRunning) {
      _timer?.cancel();
      setState(() {
        isRunning = false;
        isStopped = true;
      });
    } else {
      _timer = Timer.periodic(Duration(seconds: 1), (timer) async {
        if (!isMuted) {
          await _audioPlayer.play(AssetSource('tapSound.wav'));
        }
        setState(() {
          secondsElapsed++;
        });
      });

      setState(() {
        isRunning = true;
      });
    }
  }

  void stoptimer() async {
    await Haptics.vibrate(HapticsType.light);
    if (isRunning) {
      _timer?.cancel();
      setState(() {
        isRunning = false;
        isStopped = true;
      });
    }
  }

  void toggleMute() {
    setState(() {
      isMuted = !isMuted;
    });
  }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.paused) {
      if (!isMuted) {
        wasMutedBeforeBackground = false;
        setState(() {
          isMuted = true;
        });
      } else {
        wasMutedBeforeBackground = true;
      }
    } else if (state == AppLifecycleState.resumed) {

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
    _audioPlayer.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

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
                "Timer is running",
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
                    gradientColors: [
                      Color(0xFF90EE90)!,
                      Color(0xFF00800D)!,
                    ],
                    onPressed: () => Navigator.pop(context, 'resume'),
                  ),
                  SizedBox(width: 15),
                  _buildActionButton(
                    context,
                    icon: Icons.replay,
                    label: "Restart",
                    gradientColors: [
                      Color(0xFF90EE90)!,
                      Color(0xFF00800D)!,
                    ],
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
              SizedBox(
                height: 65,
              )
            ],
          ),
        ),
      );

      switch (result) {
        case 'resume':
          return false;
        case 'restart':
          if (mounted) {
            setState(() {
              _timer?.cancel();
              secondsElapsed = 0;
              isRunning = false;
            });
          }
          return false;
        case 'discard':
          if (mounted) {
            _timer?.cancel();
            isRunning = false;
          }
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
    double progressFraction = (secondsElapsed / maxSeconds).clamp(0.0, 1.0);

    return WillPopScope(
      onWillPop: _showExitConfirmation,
      child: SafeArea(
        bottom: true,
        top: true,
        child: Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            title: Text(
              "${widget.name} challenge",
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
                  // Immediately stop the timer when back is pressed
                  _timer?.cancel();
                  setState(() {
                    isRunning = false;
                  });

                  // Then show confirmation dialog
                  final shouldPop = await _showExitConfirmation();
                  if (shouldPop && mounted) {
                    Navigator.pop(context);
                  } else if (mounted) {
                    // If user chooses to resume, restart the timer
                    setState(() {
                      isRunning = true;
                    });
                    _timer = Timer.periodic(Duration(seconds: 1), (timer) {
                      if (secondsElapsed >= maxSeconds) {
                        _timer?.cancel();
                        setState(() {
                          isRunning = false;
                        });
                      } else {
                        setState(() {
                          secondsElapsed++;
                        });
                      }
                    });
                  }
                } else if (mounted) {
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
                    children: [
                      SizedBox(height: 50),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          iconBox(Icons.location_on, secondsElapsed == 0),
                          progressBar(progressWidth, progressFraction),
                          iconBox(Icons.local_fire_department,
                              secondsElapsed >= maxSeconds),
                          const SizedBox(width: 5),
                          secondsElapsed >= maxSeconds
                              ? Icon(Icons.verified, color: Colors.orange)
                              : Icon(Icons.double_arrow),
                          const SizedBox(width: 5),
                          iconBox(Icons.flag, secondsElapsed >= maxSeconds),
                        ],
                      ),
                      SizedBox(height: 50),
                      Column(
                        children: [
                          Text(
                            "Smash the best Record!",
                            style: TextStyle(
                                fontSize: 14,
                                color: Theme.of(context).primaryColor),
                          ),
                          Text(  widget.top.toString() == "0"?"Let your effort be the first!":
                          "${widget.top} Seconds",
                            style: TextStyle(
                              fontSize: 25,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF00800D),
                            ),
                          ),
                        ],
                      ),
                      Spacer(),

                      // Single timer control button
                      isStopped == false
                          ? ClipOval(
                        child: Material(
                          color:
                          Theme.of(context).primaryColor.withOpacity(0.1),
                          child: InkWell(
                            onTap: toggleTimer,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(50),
                              child: Container(
                                width:
                                MediaQuery.of(context).size.width * 0.6,
                                height:
                                MediaQuery.of(context).size.width * 0.6,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isRunning
                                        ? Colors.orange
                                        : Theme.of(context).primaryColor,
                                    width: isRunning ? 5 : 3,
                                  ),
                                  color: Theme.of(context)
                                      .primaryColor
                                      .withOpacity(0.1),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  isRunning
                                      ? "$secondsElapsed s"
                                      : (secondsElapsed > 0
                                      ? "Resume"
                                      : "Start"),
                                  style: TextStyle(
                                    fontSize: isRunning
                                        ? 90
                                        : 25, // 90 when running, 25 for start/resume
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context).primaryColor,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      )
                          : RichText(
                        text: TextSpan(
                          text: '⏱ Timer stopped at ',
                          style: TextStyle(
                              fontSize: 25,
                              color: Theme.of(context).primaryColor),
                          children: <TextSpan>[
                            TextSpan(
                              text: '$secondsElapsed seconds',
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
                      if (isRunning == false && isStopped == true)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
                          child: GestureDetector(
                            onHorizontalDragStart: (details) {
                              if (secondsElapsed == 0) {
                                // Show alert dialog before the swipe begins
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
                              absorbing: secondsElapsed == 0, // Prevent SlideAction behavior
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
                                        current: secondsElapsed.toString(),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                      if (isRunning == true && isStopped == false)
                        GestureDetector(
                          onTap: () {
                            stoptimer();
                          },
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
          duration: const Duration(milliseconds: 500),
          width: width * fraction,
          height: 8,
          decoration: BoxDecoration(
            color: secondsElapsed >= maxSeconds ? Colors.orange : Color(0xFF00800D),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ],
    );
  }
}
