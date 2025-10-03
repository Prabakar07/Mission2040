import 'dart:async';
import 'dart:ui';
import 'package:dietplanner/Challenges/StartChallenge.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:skeletonizer/skeletonizer.dart';
import '../../GetX/GetXController.dart';
import '../../Services/Services.dart';
import '../LeaderBoardPage.dart';

class PullUpPageIntro extends StatefulWidget {
  const PullUpPageIntro({super.key});
  @override
  State<PullUpPageIntro> createState() => _PullUpPageIntroState();
}

class _PullUpPageIntroState extends State<PullUpPageIntro> with SingleTickerProviderStateMixin {
  late Future<List<dynamic>> _future;
  int maxCount = 1; // Initialize max count to avoid division by zero
  int top = 0;
  List achievementList = [];
  List historyList = [];
  String currentChild = "";
  final ScrollController _scrollController = ScrollController();
  bool _isScrolled = false;
  bool isLoading = false;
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
    _future = fetchTop3Report();
    fetchAchievementList();
    fetchChildCountHistory();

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
        fetchChildCountHistory();
      }
    });
  }

  Future<List<dynamic>> fetchTop3Report() async {
    try {
      var input = {"challengeType": "Pullups"};
      var response = await Services.getTop3BasedOnChallenge(input);
      if (response.isNotEmpty) {
        maxCount = response.map<int>((e) => e["count"] as int).reduce((a, b) => a > b ? a : b);
        print("🟢 Max Count: $maxCount");
        return response;
      } else {
        print("🟠 API returned an empty top 3 list");
        return [];
      }
    } catch (e) {
      print("❌ Error fetching top 3 data: $e");
      return [];
    }
  }

  Future<void> fetchAchievementList() async {
    setState(() {
      _isLoadingAchievements = true;
    });
    final FoodController childController = Get.find();
    currentChild = childController.childId.value;
    print(currentChild.toString());
    var input = {"childId": currentChild, "challengeType": "Pullups"};
    List<Map<String, dynamic>> data = await Services.getMaxAchievementCount(input);
    setState(() {
      achievementList = data;
      _isLoadingAchievements = false;
    });
    print("achievementList: $achievementList");
  }

  Future<void> fetchChildCountHistory() async {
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
      currentChild = childController.childId.value;

      var input = {
        "childid": currentChild,
        "challengeType": "Pullups",
        "skip": historyPageNumber,
        "limit": historyPageSize,
      };

      List<Map<String, dynamic>> data = await Services.getHistoryOfChildCount(input);

      setState(() {
        if (historyPageNumber == 1) {
          historyList = data;
        } else {
          historyList.addAll(data);
        }

        if (data.length < historyPageSize) {
          hasMoreHistory = false;
        } else {
          historyPageNumber++;
        }
        _isLoadingHistory = false;
        isFetchingMoreHistory = false;
      });

      print("historyList: $historyList");
    } catch (e) {
      print("Error fetching history: $e");
      setState(() {
        _isLoadingHistory = false;
        isFetchingMoreHistory = false;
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
        "challengeType": "Pullups",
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
                                                  "Count: ${challenge['count']}",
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
                                    ? _buildGroupedHistoryList(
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
                        Get.to(() => StartChallenge(name: 'Pullups', top: top.toString()));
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
            'assets/Pullups1.png',
            height: 260,
            width: double.infinity,
            fit: BoxFit.cover,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          "PULL UP",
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
                  challengeType: "Pullups",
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
          "The ultimate upper body endurance challenge. Test your strength by performing as many pull-ups "
              "as possible with perfect form, engaging your back, arms, and core.",
          style: TextStyle(
            color: Theme.of(context).primaryColor.withOpacity(0.7),
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 16),
        Skeletonizer(
          enabled: _isLoadingAchievements,
          child: achievementList.isNotEmpty || _isLoadingAchievements
              ? ListView.builder(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            itemCount: _isLoadingAchievements ? 1 : achievementList.length,
            itemBuilder: (context, index) {
              var achievement = _isLoadingAchievements
                  ? {'count': 0, 'datetime': DateTime.now().toIso8601String()}
                  : achievementList[index];
              double progress = maxCount > 0 ? (double.parse(achievement['count'].toString())).clamp(0.0, 1.0) : 0.0;
              top = achievement['count'];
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
                                    " ${achievement['count']} Reps",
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
                                                  Color(0xFF90EE90),
                                                  Color(0xFF00800D),
                                                ],
                                              ),
                                              borderRadius: BorderRadius.circular(10.0),
                                            ),
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    " ${DateFormat('MMM d, y hh:mm a').format(DateTime.parse(achievement['datetime']))}",
                                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          )
              : Center(child: Text("")),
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
                      "PULL UP",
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
                              challengeType: "Pullups",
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
                      child: achievementList.isNotEmpty || _isLoadingAchievements
                          ? ListView.builder(
                        shrinkWrap: true,
                        physics: NeverScrollableScrollPhysics(),
                        itemCount: _isLoadingAchievements ? 1 : achievementList.length,
                        itemBuilder: (context, index) {
                          var achievement = _isLoadingAchievements
                              ? {'count': 0, 'datetime': DateTime.now().toIso8601String()}
                              : achievementList[index];
                          double progress = maxCount > 0 ? (double.parse(achievement['count'].toString())).clamp(0.0, 1.0) : 0.0;
                          top = achievement['count'];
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
                                          " ${achievement['count']} Reps",
                                          style: TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.bold,
                                            color: Theme.of(context).primaryColor,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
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
                                        Text(
                                          " ${DateFormat('MMM d, y').format(DateTime.parse(achievement['datetime']))}",
                                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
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
                          : Text(""),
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
                  'assets/Pullups.png',
                  height: double.infinity,
                  width: double.infinity,
                  fit: BoxFit.fitWidth,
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
        'count': 5 + index * 2,
        'datetime': DateTime.now().subtract(Duration(days: index)).toIso8601String(),
      },
    );
  }

  Future<void> _postRun(String id) async {
    if (isLoading) return; // Prevent multiple calls if already loading

    setState(() {
      isLoading = true; // Show loading state
      for (var run in historyList) {
        if (run['_id'] == id) {
          run['isPosted'] = "Posted";
          break;
        }
      }
    });

    try {
      await Services.updateChallengeStatus(id, currentChild);
    } catch (e) {
      // Handle error (e.g., revert state or show snackbar)
      setState(() {
        for (var run in historyList) {
          if (run['_id'] == id) {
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

  Widget _buildGroupedHistoryList(List<dynamic> challenges) {
    Map<String, List<dynamic>> groupedChallenges = {};
    final displayFormat = DateFormat('MMMM d, y');
    for (var challenge in challenges) {
      try {
        DateTime date = DateTime.parse(challenge['datetime']);
        String dateKey = displayFormat.format(date);
        groupedChallenges.putIfAbsent(dateKey, () => []).add(challenge);
      } catch (e) {
        debugPrint('Failed to process date: ${challenge['datetime']}');
        debugPrint('Error: $e');
      }
    }
    var sortedDates = groupedChallenges.keys.toList()
      ..sort((a, b) => displayFormat.parse(b).compareTo(displayFormat.parse(a)));
    return ListView.builder(
      shrinkWrap: true,
      physics: NeverScrollableScrollPhysics(),
      itemCount: sortedDates.length,
      itemBuilder: (context, index) {
        String date = sortedDates[index];
        var dateChallenges = groupedChallenges[date]!;
        int totalReps = dateChallenges.fold(0, (sum, challenge) => sum + (challenge['count'] as int));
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
                    Chip(
                      backgroundColor: Theme.of(context).primaryColor.withOpacity(0.2),
                      label: Text(
                        "$totalReps Reps",
                        style: TextStyle(
                          color: Theme.of(context).primaryColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12),
                ...dateChallenges.map((challenge) {
                  DateTime time = DateTime.parse(challenge['datetime']);
                  return Padding(
                    padding: EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Container(
                          width: 4,
                          height: 24,
                          color: Theme.of(context).primaryColor,
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            "${challenge['count']} reps",
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        challenge['isPosted'] == "Draft"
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
                            print(challenge.toString());
                            debounce(
                              Duration(milliseconds: 500), // Debounce delay
                                  () => _postRun(challenge['_id']),
                            );
                          },
                        )
                            : TextButton.icon(
                          icon: Icon(Icons.publish, color: Color(0xFF00800D)),
                          label: Text("Posted", style: TextStyle(color: Color(0xFF00800D))),
                          onPressed: () => {},
                        ),
                        Text(
                          DateFormat('hh:mm a').format(time),
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[400],
                          ),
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


