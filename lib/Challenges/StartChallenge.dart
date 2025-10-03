import 'package:dietplanner/Challenges/PerformChallenge.dart';
import 'package:dietplanner/Challenges/PerformPlank.dart';
import 'package:dietplanner/Challenges/PerformSkipping.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:google_fonts/google_fonts.dart';

class StartChallenge extends StatefulWidget {
  final String name;
  final String top;

  const StartChallenge({
    super.key,
    required this.name,
    required this.top,
  });

  @override
  State<StartChallenge> createState() => _StartChallengeState();
}

class _StartChallengeState extends State<StartChallenge> {
  @override
  Widget build(BuildContext context) {
    return SafeArea(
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
            icon: Icon(
              Icons.arrow_back,
              color: Theme.of(context).primaryColor,
            ),
            onPressed: () {
              Navigator.pop(context);
            },
          ),
        ),
        body: Padding(
          padding: const EdgeInsets.all(10.0),
          child: Container(
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.all(10.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  // Image Section
                  ClipOval(
                    child: Container(
                      width: 250,
                      height: 250,
                      decoration: BoxDecoration(
                        color: Theme.of(context).primaryColor.withOpacity(0.1),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Image.asset(
                            'assets/${widget.name}.png', // Replace with actual image
                            width: 200,
                            height: 200,
                            fit: BoxFit.fitHeight,
                          ),
                        ],
                      ),
                    ),
                  ),

                  SizedBox(height: 20),

                  // Challenge Text
                  Column(
                    children: [
                      Text("${widget.name.toUpperCase()} CHALLENGE",
                          style: GoogleFonts.lato(
                              color: Theme.of(context).primaryColor,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0,
                              fontSize: 23)),
                      // How To Section
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text("How to",
                              style: GoogleFonts.lato(
                                  color: Theme.of(context)
                                      .primaryColor
                                      .withOpacity(0.5),
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0,
                                  fontSize: 16)),
                          SizedBox(width: 5),
                          Icon(Icons.help_outline,
                              color:
                                  Theme.of(context).primaryColor.withOpacity(0.5),
                              size: 18),
                        ],
                      ),
                    ],
                  ),

                  // Description
                  if (widget.name == "Pushups")
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text(
                          "Challenge yourself and do as many push-ups as you can!",
                          textAlign: TextAlign.center,
                          style: GoogleFonts.lato(
                              color:
                                  Theme.of(context).primaryColor.withOpacity(0.7),
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0,
                              fontSize: 20)),
                    ),
                  if (widget.name == "Pullups")
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text(
                          "Challenge yourself and do as many pull-ups as you can!",
                          textAlign: TextAlign.center,
                          style: GoogleFonts.lato(
                              color:
                                  Theme.of(context).primaryColor.withOpacity(0.7),
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0,
                              fontSize: 20)),
                    ),
                  if (widget.name == "Squats")
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text(
                          "Challenge yourself and do as many squats as you can!",
                          textAlign: TextAlign.center,
                          style: GoogleFonts.lato(
                              color:
                                  Theme.of(context).primaryColor.withOpacity(0.7),
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0,
                              fontSize: 20)),
                    ),
                  if (widget.name == "Plank")
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text(
                          "Challenge yourself and hold as many seconds as you can!",
                          textAlign: TextAlign.center,
                          style: GoogleFonts.lato(
                              color:
                                  Theme.of(context).primaryColor.withOpacity(0.7),
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0,
                              fontSize: 20)),
                    ),
                  if (widget.name == "Skipping")
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text(
                        "Jump your way to fitness! Count your skips and try to beat your own record!",
                        textAlign: TextAlign.center,
                        style: GoogleFonts.lato(
                          color: Theme.of(context).primaryColor.withOpacity(0.7),
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0,
                          fontSize: 20,
                        ),
                      ),
                    ),

                  // Start Button
                  Center(
                    child: SizedBox(
                      width: 270,
                      height: 65,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [
                              Color(0xFF90EE90),
                              Color(0xFF00800D),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onPressed: () {
                            if (widget.name == "Plank") {
                              Get.off(() => PerformPlankPage(
                                    name: widget.name,
                                    top: widget.top,
                                  ));
                            } else if (widget.name == "Skipping") {
                              Get.off(() => PerformSkipping(
                                    name: widget.name,
                                    top: widget.top,
                                  ));
                            } else {
                              Get.off(() => PerformChallengePage(
                                    name: widget.name,
                                    top: widget.top,
                                  ));
                            }
                          },
                          child: Text(
                            "START",
                            style: TextStyle(
                                color: Theme.of(context).primaryColor,
                                fontSize: 20,
                                fontWeight: FontWeight.w900),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 0),

                  Column(
                    children: [
                      Text(
                        "BEST RECORD",
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[400]),
                      ),
                      SizedBox(height: 0),
                      if (widget.name == "Pushups")
                        Text(
                          widget.top.toString() == "0"
                              ? "Let your effort be the first!"
                              : "${widget.top} Counts",
                          style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF00800D)),
                        ),
                      if (widget.name == "Pullups")
                        Text(
                          widget.top.toString() == "0"
                              ? "Let your effort be the first!"
                              : "${widget.top} Counts",
                          style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF00800D)),
                        ),
                      if (widget.name == "Squats")
                        Text(
                          widget.top.toString() == "0"
                              ? "Let your effort be the first!"
                              : "${widget.top} Counts",
                          style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF00800D)),
                        ),
                      if (widget.name == "Plank")
                        Text(
                          widget.top.toString() == "0"
                              ? "Let your effort be the first!"
                              : "${widget.top} Seconds",
                          style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF00800D)),
                        ),
                      if (widget.name == "Skipping")
                        Text(
                          widget.top.toString() == "0"
                              ? "Let your effort be the first!"
                              : "${widget.top} Counts",
                          style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF00800D)),
                        ),
                    ],
                  ),
                  SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
