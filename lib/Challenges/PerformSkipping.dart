import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:haptic_feedback/haptic_feedback.dart';
import 'package:slide_to_act/slide_to_act.dart';
import 'package:dietplanner/Challenges/CompletedScreen.dart';

class PerformSkipping extends StatefulWidget {
  final String name;
  final String top;

  const PerformSkipping({
    super.key,
    required this.name,
    required this.top,
  });

  @override
  State<PerformSkipping> createState() => _PerformSkippingState();
}

class _PerformSkippingState extends State<PerformSkipping> {
  final GlobalKey<SlideActionState> _slideKey = GlobalKey();
  final TextEditingController _countController = TextEditingController();
  final FocusNode _countFocusNode = FocusNode();

  int count = 0;
  int maxCount = 0;

  @override
  void initState() {
    super.initState();
    maxCount = int.parse(widget.top);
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

  @override
  void dispose() {
    _countController.dispose();
    _countFocusNode.dispose();
    super.dispose();
  }

  Future<bool> _showExitConfirmation() async {
    if (count == 0) return true;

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
                  gradientColors: [Color(0xFF90EE90)!, Color(0xFF00800D)!],
                  onPressed: () => Navigator.pop(context, 'resume'),
                ),
                SizedBox(width: 15),
                _buildActionButton(
                  context,
                  icon: Icons.replay,
                  label: "Restart",
                  gradientColors: [Color(0xFF90EE90)!, Color(0xFF00800D)!],
                  onPressed: () {
                    _countController.clear();
                    Navigator.pop(context, 'restart');
                  },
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
            SizedBox(height: 65),
          ],
        ),
      ),
    );

    switch (result) {
      case 'continue':
        return false;
      case 'restart':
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
    double progressFraction = maxCount > 0 ? count / maxCount : 0.0;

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
          body: Padding(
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
                  children: [
                    SizedBox(height: 50),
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
                    SizedBox(height: 50),
                    Column(
                      children: [
                        Text(
                          "Smash the best Record!",
                          style: TextStyle(fontSize: 14, color: Theme.of(context).primaryColor),
                        ),
                        Text(
                          widget.top == "0" ? "Let your effort be the first!" : "${widget.top} Skips",
                          style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold, color: Color(0xFF90EE90)),
                        ),
                      ],
                    ),
                    Spacer(),
                    // Text input field for skipping count
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20.0),
                      child: TextField(
                        controller: _countController,
                        focusNode: _countFocusNode,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'ENTER YOUR SKIP COUNT',
                          labelStyle: GoogleFonts.lato(
                            color: Theme.of(context).primaryColor.withOpacity(0.7),
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Theme.of(context).primaryColor),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Color(0xFF00800D), width: 2),
                          ),
                          filled: true,
                          fillColor: Theme.of(context).primaryColor.withOpacity(0.05),
                          contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                          suffixIcon: Icon(Icons.keyboard, color: Theme.of(context).primaryColor),
                        ),
                        style: GoogleFonts.lato(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).primaryColor,
                        ),
                        textAlign: TextAlign.center,
                        onSubmitted: (value) {
                          _countFocusNode.unfocus();
                        },
                      ),
                    ),
                    SizedBox(height: 20),
                    Text(
                      "YOUR COUNT:",
                      style: GoogleFonts.lato(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).primaryColor.withOpacity(0.7),
                        letterSpacing: 1.2,
                      ),
                    ),
                    Text(
                      "$count",
                      style: GoogleFonts.lato(
                        fontSize: 48,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF00800D),
                      ),
                    ),
                    Spacer(),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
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
                                    Text("HOLD ON!", style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).primaryColor)),
                                  ],
                                ),
                                content: Text(
                                  "Please enter your skip count before submitting!",
                                  style: TextStyle(fontSize: 16, color: Theme.of(context).primaryColor),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: Text("OKAY", style: TextStyle(color: Theme.of(context).primaryColor)),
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
                            text: "         SWIPE TO FINISH CHALLENGE",
                            textStyle: GoogleFonts.lato(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.2,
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

                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}