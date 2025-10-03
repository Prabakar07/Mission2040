import 'package:dietplanner/Challenges/Intro/CyclingIntro.dart';
import 'package:dietplanner/Challenges/Intro/Introduction.dart';
import 'package:dietplanner/Challenges/Intro/PlankIntro.dart';
import 'package:dietplanner/Challenges/Intro/PullUpIntro.dart';
import 'package:dietplanner/Challenges/Intro/SkippingIntro.dart';
import 'package:dietplanner/Challenges/Intro/SquatIntro.dart';
import 'package:double_back_to_close_app/double_back_to_close_app.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'Intro/RunningIntro.dart';

class ChallengeList extends StatefulWidget {
  const ChallengeList({super.key});

  @override
  State<ChallengeList> createState() => _ChallengeListState();
}

class _ChallengeListState extends State<ChallengeList> {
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: true,
      top: true,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Text(
            " Power Quests",
            style: GoogleFonts.lato(
              color: Theme.of(context).textTheme.titleLarge!.color, // Better readability
              fontWeight: FontWeight.w800,
              letterSpacing: 0,
              fontSize: 23,
            ),
          ),
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          elevation: 1,
          shadowColor: Theme.of(context).primaryColor,
        ),
        body: DoubleBackToCloseApp(
            snackBar: SnackBar(
              content: Row(
                children:  [
                  Icon(Icons.arrow_back_ios_new, color:Colors.red),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Heading out? Tap back again to exit...',
                      style: TextStyle(fontWeight: FontWeight.w600,color:Theme.of(context).primaryColor),
                    ),
                  ),
                ],
              ),
              backgroundColor: Colors.grey,
              behavior: SnackBarBehavior.floating,
              margin: EdgeInsets.all(16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              duration: Duration(seconds: 2),
            ),
            child: SingleChildScrollView(
              child: Column(
                children: [
                  InkWell(
                    onTap: (){
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => IntroductionPage()),
                      );
                    },
                    child: Padding(
                      padding:EdgeInsets.all(12),
                      child: Container(
                        padding:EdgeInsets.all(14),
                        height: 115,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardColor, // Dynamic theme color
                          borderRadius: BorderRadius.circular(12), // Rounded corners
                          boxShadow: [
                            BoxShadow(
                              color: Theme.of(context).primaryColor.withOpacity(0.5),
                              blurRadius: 5,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  "PUSH UP",
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context).textTheme.bodyLarge!.color,
                                  ),
                                ),
                                Row(
                                  children: [
                                    Text(
                                      "Challenge Now",
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context).textTheme.bodyLarge!.color,
                                      ),
                                    ),
                                    Text(
                                      " >>",
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color:Colors.yellow,
                                        // Theme.of(context).textTheme.bodyLarge!.color,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            Container(
                              height: 115,
                              width: 115,
                              decoration: BoxDecoration(
                                  image: DecorationImage(image: AssetImage("assets/Pushups.png"),fit: BoxFit.fitHeight,)
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: (){
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => PullUpPageIntro()),
                      );
                    },
                    child: Padding(
                      padding:EdgeInsets.all(12),
                      child: Container(
                        padding:EdgeInsets.all(14),
                        height: 115,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardColor, // Dynamic theme color
                          borderRadius: BorderRadius.circular(12), // Rounded corners
                          boxShadow: [
                            BoxShadow(
                              color: Theme.of(context).primaryColor.withOpacity(0.5),
                              blurRadius: 5,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  "PULL UP",
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context).textTheme.bodyLarge!.color,
                                  ),
                                ),
                                Row(
                                  children: [
                                    Text(
                                      "Challenge Now",
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context).textTheme.bodyLarge!.color,
                                      ),
                                    ),
                                    Text(
                                      " >>",
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color:Colors.yellow,
                                        // Theme.of(context).textTheme.bodyLarge!.color,
                                      ),
                                    ),
                                  ],
                                )
                              ],
                            ),
                            Container(
                              height: 115,
                              width: 115,
                              decoration: BoxDecoration(
                                  image: DecorationImage(image: AssetImage("assets/Pullups.png"),fit: BoxFit.fitHeight,)
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: (){
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => SquatPageIntro()),
                      );
                    },
                    child: Padding(
                      padding:EdgeInsets.all(12),
                      child: Container(
                        padding:EdgeInsets.all(14),
                        height: 115,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardColor, // Dynamic theme color
                          borderRadius: BorderRadius.circular(12), // Rounded corners
                          boxShadow: [
                            BoxShadow(
                              color: Theme.of(context).primaryColor.withOpacity(0.5),
                              blurRadius: 5,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  "SQUAT",
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context).textTheme.bodyLarge!.color,
                                  ),
                                ),
                                Row(
                                  children: [
                                    Text(
                                      "Challenge Now",
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context).textTheme.bodyLarge!.color,
                                      ),
                                    ),
                                    Text(
                                      " >>",
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color:Colors.yellow,
                                        // Theme.of(context).textTheme.bodyLarge!.color,
                                      ),
                                    ),
                                  ],
                                )
                              ],
                            ),
                            Container(
                              height: 115,
                              width: 115,
                              decoration: BoxDecoration(
                                  image: DecorationImage(image: AssetImage("assets/Squats.png"),fit: BoxFit.fitHeight,)
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: (){
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => PlankIntroPage()),
                      );
                    },
                    child: Padding(
                      padding:EdgeInsets.all(12),
                      child: Container(
                        padding:EdgeInsets.all(14),
                        height: 115,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardColor, // Dynamic theme color
                          borderRadius: BorderRadius.circular(12), // Rounded corners
                          boxShadow: [
                            BoxShadow(
                              color: Theme.of(context).primaryColor.withOpacity(0.5),
                              blurRadius: 5,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  "PLANK",
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context).textTheme.bodyLarge!.color,
                                  ),
                                ),
                                Row(
                                  children: [
                                    Text(
                                      "Challenge Now",
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context).textTheme.bodyLarge!.color,
                                      ),
                                    ),
                                    Text(
                                      " >>",
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color:Colors.yellow,
                                        // Theme.of(context).textTheme.bodyLarge!.color,
                                      ),
                                    ),
                                  ],
                                )
                              ],
                            ),
                            Container(
                              height: 115,
                              width: 115,
                              decoration: BoxDecoration(
                                  image: DecorationImage(image: AssetImage("assets/Plank.png"),fit: BoxFit.fitHeight,)
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: (){
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => runningIntro()),
                      );
                    },
                    child: Padding(
                      padding:EdgeInsets.all(12),
                      child: Container(
                        padding:EdgeInsets.all(14),
                        height: 115,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardColor,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Theme.of(context).primaryColor.withOpacity(0.5),
                              blurRadius: 5,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,

                          children: [
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,

                              children: [
                                Text(
                                  "RUNNING",
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context).textTheme.bodyLarge!.color,
                                  ),
                                ),
                                Row(
                                  children: [
                                    Text(
                                      "Challenge Now",
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context).textTheme.bodyLarge!.color,
                                      ),
                                    ),
                                    Text(
                                      " >>",
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color:Colors.yellow,
                                        // Theme.of(context).textTheme.bodyLarge!.color,
                                      ),
                                    ),
                                  ],
                                )
                              ],
                            ),
                            Container(
                              height: 115,
                              width: 115,
                              decoration: BoxDecoration(
                                  image: DecorationImage(image: AssetImage("assets/Running.png"),fit: BoxFit.fitHeight,)
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: (){
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => SkippingIntroductionPage()),
                      );
                    },
                    child: Padding(
                      padding:EdgeInsets.all(12),
                      child: Container(
                        padding:EdgeInsets.all(14),
                        height: 115,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardColor, // Dynamic theme color
                          borderRadius: BorderRadius.circular(12), // Rounded corners
                          boxShadow: [
                            BoxShadow(
                              color: Theme.of(context).primaryColor.withOpacity(0.5),
                              blurRadius: 5,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  "SKIPPING",
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context).textTheme.bodyLarge!.color,
                                  ),
                                ),
                                Row(
                                  children: [
                                    Text(
                                      "Challenge Now",
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context).textTheme.bodyLarge!.color,
                                      ),
                                    ),
                                    Text(
                                      " >>",
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color:Colors.yellow,
                                        // Theme.of(context).textTheme.bodyLarge!.color,
                                      ),
                                    ),
                                  ],
                                )
                              ],
                            ),
                            Container(
                              height: 115,
                              width: 115,
                              decoration: BoxDecoration(
                                  image: DecorationImage(image: AssetImage("assets/Skipping.png"),fit: BoxFit.fitHeight,)
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: (){
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => CyclingIntro()),
                      );
                    },
                    child: Padding(
                      padding:EdgeInsets.all(12),
                      child: Container(
                        padding:EdgeInsets.all(14),
                        height: 115,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardColor, // Dynamic theme color
                          borderRadius: BorderRadius.circular(12), // Rounded corners
                          boxShadow: [
                            BoxShadow(
                              color: Theme.of(context).primaryColor.withOpacity(0.5),
                              blurRadius: 5,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  "Cycling",
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context).textTheme.bodyLarge!.color,
                                  ),
                                ),
                                Row(
                                  children: [
                                    Text(
                                      "Challenge Now",
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context).textTheme.bodyLarge!.color,
                                      ),
                                    ),
                                    Text(
                                      " >>",
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color:Colors.yellow,
                                        // Theme.of(context).textTheme.bodyLarge!.color,
                                      ),
                                    ),
                                  ],
                                )
                              ],
                            ),
                            Container(
                              height: 115,
                              width: 115,
                              decoration: BoxDecoration(
                                  image: DecorationImage(image: AssetImage("assets/Cycling.png"),fit: BoxFit.fitHeight,)
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            )
        ),
      ),
    );
  }
}
