import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:skeletonizer/skeletonizer.dart';
import '../../GetX/GetXController.dart';
import '../../MapBox/Map31_1.dart';
import '../../Services/Services.dart';
import '../LeaderBoardPage.dart';

class runningIntro extends StatefulWidget {
  const runningIntro({super.key});
  @override
  State<runningIntro> createState() => _runningIntroState();
}

class _runningIntroState extends State<runningIntro> with SingleTickerProviderStateMixin {
  int maxCount = 1;
  int top = 0;
  var currentChild = "";
  List achievementList = [];
  List historyList = [];
  List childDataList = [];
  final ScrollController _scrollController = ScrollController();
  bool _isScrolled = false;
  bool isLoading = false; // Add loading state
  Timer? _debounceTimer;
  late AnimationController _animationController;
  bool _isLoadingAchievements = true; // Track loading state for achievements
  bool _isLoadingHistory = true; // Track loading state for history
  bool hasMoreHistory = true;
  bool isFetchingMoreHistory = false;
  int historyPageNumber = 1;
  final int historyPageSize = 7;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 500),
    )..forward();
    getchildData();
    getRunningHistory();

    // Listen to scroll events
    _scrollController.addListener(() {
      setState(() {
        _isScrolled = _scrollController.offset > 0;
      });
    });
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
          _scrollController.position.maxScrollExtent - 200 &&
          hasMoreHistory &&
          !isFetchingMoreHistory &&
          !_isLoadingHistory) {
        getRunningHistory();
      }
    });
  }

  Future<void> _postRun(String temp, String childId) async {
    if (isLoading) return; // Prevent multiple calls if already loading

    setState(() {
      isLoading = true; // Show loading state
      for (var run in historyList) {
        if (run['localId'] == temp) {
          run['isPosted'] = "Posted";
          break;
        }
      }
    });

    try {
      await Services.updateStatus(temp, childId);
    } catch (e) {
      // Handle error (e.g., revert state or show snackbar)
      setState(() {
        for (var run in historyList) {
          if (run['localId'] == temp) {
            run['isPosted'] = "Draft"; // Revert on failure
            break;
          }
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to post: $e')));
    } finally {
      setState(() {
        isLoading = false; // Hide loading state
      });
    }
  }
  void debounce(Duration duration, VoidCallback callback) {
    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
    _debounceTimer = Timer(duration, callback);
  }

  Future<void> fetchCategoryBasedChallenge(int minAge, int maxAge) async {
    try {
      var input = {
        "challengeType": "Running",
        "minAge": minAge,
        "maxAge": maxAge,
      };
      List<dynamic> challenges = await Services.getChallengeByCategory(input);
      if (challenges.isNotEmpty) {
        showDialog(
          context: context,
          builder: (context) {
            return StatefulBuilder(builder: (context, setState) {
              return BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 3.0, sigmaY: 3.0),
                child: Dialog(
                  backgroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  elevation: 8,
                  shadowColor: Colors.black.withOpacity(0.3),
                  insetPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 24),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        RichText(
                          textAlign: TextAlign.center,
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text: "LeaderBoard\n",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                  color: Colors.black,
                                ),
                              ),
                              TextSpan(
                                text: "($minAge - $maxAge years)",
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.black,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 12),
                        SizedBox(
                          width: double.maxFinite,
                          height: 350,
                          child: SingleChildScrollView(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: challenges.map((challenge) {
                                return Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 6.0),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      ClipOval(
                                        child: challenge['image'] != null &&
                                            challenge['image'].isNotEmpty &&
                                            challenge['image'].toString().contains(".")
                                            ? Image.network(
                                          "${Services.baseURL}${challenge['image']}"
                                              .replaceAll("//api", "/api"),
                                          width: 40,
                                          height: 40,
                                          fit: BoxFit.cover,
                                          errorBuilder: (context, error, stackTrace) =>
                                              Icon(Icons.person, size: 40, color: Colors.grey),
                                        )
                                            : Icon(Icons.person, size: 40, color: Colors.grey),
                                      ),
                                      SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              "#${challenge['rank']} ${challenge['childName']}",
                                              style: TextStyle(
                                                  fontSize: 16,
                                                  color: Colors.black,
                                                  fontWeight: FontWeight.bold),
                                            ),
                                            Row(
                                              children: [
                                                Text(
                                                  "Distance: ${challenge['distance']}m",
                                                  style: TextStyle(fontSize: 14, color: Colors.blueGrey),
                                                ),
                                                SizedBox(width: 5),
                                                Text(
                                                  "Age: ${challenge['age']}",
                                                  style: TextStyle(fontSize: 14, color: Colors.blueGrey),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: () {},
                                        style: TextButton.styleFrom(
                                          backgroundColor: Colors.teal,
                                          minimumSize: Size(60, 25),
                                          padding: EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                          elevation: 2,
                                          shadowColor: Colors.black45,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(18),
                                            side: BorderSide(color: Colors.grey.shade300),
                                          ),
                                        ),
                                        child: Text("Follow", style: TextStyle(color: Colors.white)),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: Text("Close", style: TextStyle(color: Color(0xFF00800D))),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            });
          },
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("No challenges found")));
      }
      print("🟢 Challenge List fetched for age $minAge - $maxAge");
    } catch (e) {
      print("❌ Error fetching challenge by category: $e");
    }
  }

  Future<void> getchildData() async {
    setState(() {
      _isLoadingAchievements = true;
    });
    try {
      final FoodController childController = Get.find();
      currentChild = childController.childId.value;
      print("🚀 Calling API...");
      List<Map<String, dynamic>> data = await Services.getTopAchievementRunning(currentChild);
      print("✅ Data fetched: $data");
      setState(() {
        childDataList = data;
        _isLoadingAchievements = false;
      });
      print("childDataList: $childDataList");
    } catch (e) {
      print("❌ Error fetching data: $e");
      setState(() {
        childDataList = [];
        _isLoadingAchievements = false;
      });
    }
  }

  // Future<void> getRunningHistory() async {
  //   setState(() {
  //     _isLoadingHistory = true;
  //   });
  //   try {
  //     final FoodController childController = Get.find();
  //     final childId = childController.childId.value;
  //     List<Map<String, dynamic>> history = await Services.getRunningHistoryByChild(childId);
  //     print("📜 Running History: $history");
  //     setState(() {
  //       historyList = history;
  //       _isLoadingHistory = false;
  //     });
  //   } catch (e) {
  //     print("❌ Error fetching running history: $e");
  //     setState(() {
  //       historyList = [];
  //       _isLoadingHistory = false;
  //     });
  //   }
  // }

  Future<void> getRunningHistory() async {
    if (isFetchingMoreHistory) return;

    try {
      setState(() {
        if (historyPageNumber == 1) {
          _isLoadingHistory = true;
        } else {
          isFetchingMoreHistory = true;
        }
      });

      final FoodController childController = Get.find();
      final childId = childController.childId.value;

      final input = {
        "childId": childId,
        "skip": historyPageNumber, // Calculate skip based on page number
        "limit": historyPageSize,
      };

      List<Map<String, dynamic>> history = await Services.getRunningHistoryByChild1(input);

      print("📜 Running History: $history");

      setState(() {
        if (historyPageNumber == 1) {
          historyList = history;
        } else {
          historyList.addAll(history);
        }

        // Check if we've reached the end of available data
        if (history.length < historyPageSize) {
          hasMoreHistory = false;
        } else {
          historyPageNumber++;
        }

        _isLoadingHistory = false;
        isFetchingMoreHistory = false;
      });
    } catch (e) {
      print("❌ Error fetching running history: $e");
      setState(() {
        if (historyPageNumber == 1) {
          historyList = [];
        }
        _isLoadingHistory = false;
        isFetchingMoreHistory = false;
      });
    }
  }


  @override
  void dispose() {
    _animationController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: true,
      top: true,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          iconTheme: IconThemeData(
            size: 30,
            weight: 900,
            color: Theme.of(context).primaryColor,
          ),
          leading: IconButton(
            icon: Icon(Icons.arrow_back),
            onPressed: () {
              Get.back();
            },
          ),
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          title: Text(
            "Challenge",
            style: GoogleFonts.lato(
              color: Theme.of(context).primaryColor,
              fontWeight: FontWeight.w800,
              letterSpacing: 0,
              fontSize: 25,
            ),
          ),
          centerTitle: true,
          elevation: 1,
          shadowColor: Theme.of(context).primaryColor,
        ),
        body: Stack(
          children: [
            Column(
              children: [
                // Static Content with Conditional Layout
                Container(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  child: Padding(
                    padding: const EdgeInsets.all(10.0),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Theme.of(context).primaryColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.only(top: 10.0, right: 10, left: 10),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            return AnimatedCrossFade(
                              duration: Duration(milliseconds: 300),
                              crossFadeState: _isScrolled
                                  ? CrossFadeState.showSecond
                                  : CrossFadeState.showFirst,
                              firstChild: _buildDefaultLayout(context, constraints),
                              secondChild: _buildScrolledLayout(context, constraints),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ),
                // Scrollable History List
                Expanded(
                  child: NotificationListener<ScrollNotification>(
                    onNotification: (notification) {
                      if (notification is ScrollUpdateNotification) {
                        setState(() {
                          _isScrolled = _scrollController.offset > 0;
                        });
                      }
                      return false;
                    },
                    child: SingleChildScrollView(
                      controller: _scrollController,
                      physics: ClampingScrollPhysics(),
                      padding: EdgeInsets.only(left: 16, right: 16, bottom: 16),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Theme.of(context).primaryColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(10.0),
                          child: Column(
                            children: [
                              Skeletonizer(
                                enabled: _isLoadingHistory,
                                child: historyList.isNotEmpty || _isLoadingHistory
                                    ? _buildGroupedRunningHistory(
                                  _isLoadingHistory
                                      ? _generateDummyHistoryList()
                                      : historyList,
                                )
                                    : Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.history,
                                        size: 50,
                                        color: Colors.grey[400],
                                      ),
                                      const SizedBox(height: 16),
                                      Text(
                                        "No Challenge History Found",
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.grey[600],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (isFetchingMoreHistory)
                                Padding(
                                  padding: EdgeInsets.symmetric(vertical: 36.0),
                                  child: Center(
                                    child: SizedBox(
                                      width: 60,
                                      height: 60,
                                      child: CircularProgressIndicator(
                                        color: Colors.grey,
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 100),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            // Static Challenge Button at the Bottom
            Positioned(
              bottom: 20,
              left: 0,
              right: 0,
              child: Center(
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
                        Get.to(() => RunningTrackerScreen()
                        );
                      },
                      child: Text(
                        "CHALLENGE",
                        style: TextStyle(
                          color: Theme.of(context).primaryColor,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDefaultLayout(BuildContext context, BoxConstraints constraints) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.asset(
            'assets/Running1.png',
            height: 260,
            width: double.infinity,
            fit: BoxFit.cover,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          "RUNNING",
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).primaryColor,
          ),
        ),
        TextButton.icon(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => CategoryChallengePage(
                  challengeType: "Running",
                  childId: currentChild,
                ),
              ),
            );
          },
          icon: Icon(Icons.leaderboard, color: Color(0xFF00800D)),
          label: Text(
            "Leaderboard",
            style: TextStyle(color: Color(0xFF00800D)),
          ),
          style: TextButton.styleFrom(padding: EdgeInsets.zero),
        ),
        const SizedBox(height: 8),
        Text(
          "Run for as long as possible with perfect form, focusing on maintaining a steady pace and posture. This will strengthen your legs, core, and cardiovascular system, improving your endurance and stamina.",
          style: TextStyle(
            color: Theme.of(context).primaryColor.withOpacity(0.7),
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 16),
        Skeletonizer(
          enabled: _isLoadingAchievements,
          child: childDataList.isNotEmpty || _isLoadingAchievements
              ? ListView.builder(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            itemCount: _isLoadingAchievements ? 1 : childDataList.length,
            itemBuilder: (context, index) {
              var achievement = _isLoadingAchievements
                  ? {
                'distance': 0.0,
                // 'steps': 0,
                'date': DateTime.now().toIso8601String(),
              }
                  : childDataList[index];
              num distance;
              try {
                distance = achievement['distance'] is String
                    ? num.tryParse(achievement['distance']) ?? 0.0
                    : achievement['distance']?.toDouble() ?? 0.0;
              } catch (e) {
                distance = 0.0;
              }
              String formattedDistance;
              if (distance < 1) {
                formattedDistance = "${(distance * 1000).toStringAsFixed(0)} m";
              } else {
                formattedDistance = "${distance.toStringAsFixed(2)} m";
              }
              int steps;
              try {
                steps = achievement['steps'] is String
                    ? int.tryParse(achievement['steps']) ?? 0
                    : achievement['steps']?.toInt() ?? 0;
              } catch (e) {
                steps = 0;
              }
              String formattedDate;
              try {
                formattedDate = DateFormat('MMM d, y hh:mm a').format(
                  DateTime.parse(achievement['date'] ?? achievement['createdAt']),
                );
              } catch (e) {
                formattedDate = "Unknown date";
              }
              num maxDistance = 5.0;
              double progress = (distance / maxDistance).clamp(0.0, 1.0) as double;
              return Padding(
                padding: const EdgeInsets.only(right: 35.0, bottom: 0, top: 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Column(
                          children: [
                            Icon(Icons.military_tech, color: Colors.amber, size: 90),
                            Text(
                              "",
                              style: TextStyle(
                                fontSize: 13,
                                color: Theme.of(context).primaryColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "BEST RECORD",
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 15,
                                  color: Theme.of(context).primaryColor,
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "$formattedDistance",
                                    style: TextStyle(
                                      fontSize: 35,
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(context).primaryColor,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Stack(
                                    children: [
                                      Container(
                                        height: 12.0,
                                        decoration: BoxDecoration(
                                          color: Colors.transparent,
                                          borderRadius: BorderRadius.circular(10.0),
                                        ),
                                      ),
                                      LayoutBuilder(
                                        builder: (context, constraints) {
                                          return Container(
                                            height: 12.0,
                                            width: constraints.maxWidth * progress,
                                            decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                begin: Alignment.centerLeft,
                                                end: Alignment.centerRight,
                                                colors: [
                                                  Color(0xFF9BB9FD),
                                                  Color(0xFF5574CC),
                                                ],
                                              ),
                                              borderRadius: BorderRadius.circular(10.0),
                                            ),
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                  // const SizedBox(height: 5),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      // Text(
                                      //   " $steps steps",
                                      //   style: TextStyle(fontSize: 12),
                                      // ),
                                      Text(
                                        formattedDate,
                                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (!_isLoadingAchievements && index != childDataList.length - 1)
                      Divider(height: 20, thickness: 1),
                  ],
                ),
              );
            },
          )
              : Center(
            child: Text(
              "No running achievements yet",
              style: TextStyle(color: Colors.grey),
            ),
          ),
        ),
        SizedBox(height: 5),
      ],
    );
  }

  Widget _buildScrolledLayout(BuildContext context, BoxConstraints constraints) {
    double maxHeight = constraints.maxHeight * 0.25;
    return Container(
      height: maxHeight.clamp(180.0, 200.0),
      width: double.infinity,
      child: Row(
        children: [
          Expanded(
            flex: 6,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      "RUNNING",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).primaryColor,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CategoryChallengePage(
                              challengeType: "Running",
                              childId: currentChild,
                            ),
                          ),
                        );
                      },
                      icon: Icon(Icons.leaderboard, color: Color(0xFF00800D), size: 16),
                      label: Text(
                        "Leaderboard",
                        style: TextStyle(color: Color(0xFF00800D), fontSize: 12),
                      ),
                      style: TextButton.styleFrom(padding: EdgeInsets.zero),
                    ),
                    const SizedBox(height: 8),
                    Skeletonizer(
                      enabled: _isLoadingAchievements,
                      child: childDataList.isNotEmpty || _isLoadingAchievements
                          ? ListView.builder(
                        shrinkWrap: true,
                        physics: NeverScrollableScrollPhysics(),
                        itemCount: _isLoadingAchievements ? 1 : childDataList.length,
                        itemBuilder: (context, index) {
                          var achievement = _isLoadingAchievements
                              ? {
                            'distance': 0.0,
                            // 'steps': 0,
                            'date': DateTime.now().toIso8601String(),
                          }
                              : childDataList[index];
                          num distance;
                          try {
                            distance = achievement['distance'] is String
                                ? num.tryParse(achievement['distance']) ?? 0.0
                                : achievement['distance']?.toDouble() ?? 0.0;
                          } catch (e) {
                            distance = 0.0;
                          }
                          String formattedDistance;
                          if (distance < 1) {
                            formattedDistance = "${(distance * 1000).toStringAsFixed(0)} m";
                          } else {
                            formattedDistance = "${distance.toStringAsFixed(2)} m";
                          }
                          int steps;
                          try {
                            steps = achievement['steps'] is String
                                ? int.tryParse(achievement['steps']) ?? 0
                                : achievement['steps']?.toInt() ?? 0;
                          } catch (e) {
                            steps = 0;
                          }
                          String formattedDate;
                          try {
                            formattedDate = DateFormat('MMM d, y').format(
                              DateTime.parse(achievement['date'] ?? achievement['createdAt']),
                            );
                          } catch (e) {
                            formattedDate = "Unknown date";
                          }
                          num maxDistance = 5.0;
                          double progress = (distance / maxDistance).clamp(0.0, 1.0) as double;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.military_tech, color: Colors.amber, size: 30),
                                  SizedBox(width: 5),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          "BEST RECORD",
                                          style: TextStyle(
                                            fontWeight: FontWeight.w900,
                                            fontSize: 12,
                                            color: Theme.of(context).primaryColor,
                                          ),
                                        ),
                                        Text(
                                          "$formattedDistance",
                                          style: TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.bold,
                                            color: Theme.of(context).primaryColor,
                                          ),
                                        ),
                                        // const SizedBox(height: 3),
                                        Stack(
                                          children: [
                                            Container(
                                              height: 8.0,
                                              decoration: BoxDecoration(
                                                color: Colors.transparent,
                                                borderRadius: BorderRadius.circular(8.0),
                                              ),
                                            ),
                                            LayoutBuilder(
                                              builder: (context, constraints) {
                                                return Container(
                                                  height: 8.0,
                                                  width: constraints.maxWidth * progress,
                                                  decoration: BoxDecoration(
                                                    gradient: LinearGradient(
                                                      begin: Alignment.centerLeft,
                                                      end: Alignment.centerRight,
                                                      colors: [
                                                        Color(0xFF90EE90),
                                                        Color(0xFF00800D),
                                                      ],
                                                    ),
                                                    borderRadius: BorderRadius.circular(8.0),
                                                  ),
                                                );
                                              },
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 3),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            // Text(
                                            //   " $steps steps",
                                            //   style: TextStyle(fontSize: 10),
                                            // ),
                                            Text(
                                              formattedDate,
                                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          );
                        },
                      )
                          : Text(
                        "No running achievements yet",
                        style: TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            flex: 4,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset(
                  'assets/Running.png',
                  height: double.infinity,
                  width: double.infinity,
                  fit: BoxFit.fitHeight,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> _generateDummyHistoryList() {
    // Generate dummy data for skeleton loading
    return List.generate(
      3,
          (index) => {
        'distance': 1.5 + index * 0.5,
        'steps': 2000 + index * 500,
        'date': DateTime.now().subtract(Duration(days: index)).toIso8601String(),
      },
    );
  }

  Widget _buildGroupedRunningHistory(List<dynamic> runs) {
    Map<String, List<dynamic>> groupedRuns = {};
    final displayFormat = DateFormat('MMMM d, y');
    for (var run in runs) {
      try {
        DateTime date = DateTime.parse(run['date'] ?? run['datetime']);
        String dateKey = displayFormat.format(date);
        groupedRuns.putIfAbsent(dateKey, () => []).add(run);
      } catch (e) {
        debugPrint('Failed to process date: ${run['date']}');
        debugPrint('Error: $e');
      }
    }
    var sortedDates = groupedRuns.keys.toList()
      ..sort((a, b) => displayFormat.parse(b).compareTo(displayFormat.parse(a)));
    return ListView.builder(
      shrinkWrap: true,
      physics: NeverScrollableScrollPhysics(),
      itemCount: sortedDates.length,
      itemBuilder: (context, index) {
        String date = sortedDates[index];
        var dateRuns = groupedRuns[date]!;
        double totalDistance = dateRuns.fold(0.0, (sum, run) {
          double distance = run['distance'] is String
              ? double.tryParse(run['distance']) ?? 0.0
              : (run['distance'] as num?)?.toDouble() ?? 0.0;
          return sum + distance;
        });
        int totalSteps = dateRuns.fold(0, (sum, run) => sum + (run['steps'] as int));
        return Card(
          margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          elevation: 0,
          color: Colors.transparent.withOpacity(0.5),
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      date,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Chip(
                          backgroundColor: Theme.of(context).primaryColor.withOpacity(0.2),
                          label: Text(
                            "${totalDistance >= 1 ? totalDistance.toStringAsFixed(2) + ' m' : (totalDistance * 1000).toInt().toString() + ' m'}",
                            style: TextStyle(
                              color: Theme.of(context).primaryColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        SizedBox(height: 4),
                        // Text(
                        //   "$totalSteps steps",
                        //   style: TextStyle(
                        //     fontSize: 12,
                        //     color: Colors.grey[400],
                        //   ),
                        // ),
                      ],
                    ),
                  ],
                ),
                SizedBox(height: 12),
                ...dateRuns.map((run) {
                  double distance = run['distance'] is String
                      ? double.tryParse(run['distance']) ?? 0.0
                      : (run['distance'] as num?)?.toDouble() ?? 0.0;
                  String distanceDisplay = distance >= 1
                      ? "${distance.toStringAsFixed(2)} m"
                      : "${(distance * 1000).toInt()} m";
                  DateTime time = DateTime.parse(run['date'] ?? run['datetime']);
                  double progress = (distance / 5.0).clamp(0.0, 1.0);
                  return Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 4,
                              height: 40,
                              color: Theme.of(context).primaryColor,
                            ),
                            SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  RichText(
                                    text: TextSpan(
                                      children: [
                                        TextSpan(
                                          text: '${distanceDisplay.split(' ')[0]}',
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                            color: Theme.of(context).primaryColor,
                                          ),
                                        ),
                                        TextSpan(
                                          text: ' ${distanceDisplay.split(' ')[1]}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.normal,
                                            color: Theme.of(context).primaryColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(10.0),
                                    child: LinearProgressIndicator(
                                      value: progress,
                                      minHeight: 6.0,
                                      backgroundColor: Colors.transparent,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.white30,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(width: 12),
                            run['isPosted'] == "Draft"
                                ? TextButton.icon(
                              icon: isLoading
                                  ? SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.orange,
                                  strokeWidth: 2,
                                ),
                              )
                                  : Icon(Icons.publish, color: Colors.orange),
                              label: isLoading
                                  ? Text("Posting...", style: TextStyle(color: Colors.orange))
                                  : Text("Post", style: TextStyle(color: Colors.orange)),
                              onPressed: isLoading
                                  ? null // Disable button while loading
                                  : () {
                                debounce(
                                  Duration(milliseconds: 500), // Debounce delay
                                      () => _postRun(run['localId'], run['childId']),
                                );
                              },
                            )
                                : TextButton.icon(
                              icon: Icon(Icons.publish, color: Color(0xFF00800D)),
                              label: Text("Posted", style: TextStyle(color: Color(0xFF00800D))),
                              onPressed: () => {},
                            ),

                            SizedBox(width: 20),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                // Text(
                                //   "${run['steps']} steps",
                                //   style: TextStyle(
                                //     fontSize: 12,
                                //     color: Colors.grey[400],
                                //   ),
                                // ),
                                SizedBox(height: 4),
                                Text(
                                  DateFormat('hh:mm a').format(time),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[400],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ],
            ),
          ),
        );
      },
    );
  }

 }
