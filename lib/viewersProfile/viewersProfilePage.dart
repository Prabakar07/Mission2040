import 'package:cached_network_image/cached_network_image.dart';
import 'package:dietplanner/GetX/PrePlanController.dart';
import 'package:dietplanner/GetX/GetXController.dart';
import 'package:dietplanner/Services/Services.dart';
import 'package:dietplanner/viewersProfile/ViewersPostScreen.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'ViewersFollowFollowingPage.dart';

class ViewersProfilePage extends StatefulWidget {
  final String userId;
  final Map<String, dynamic> profileDetails;

  const ViewersProfilePage({
    super.key,
    required this.userId,
    required this.profileDetails,
  });

  @override
  State<ViewersProfilePage> createState() => _ViewersProfilePageState();
}

class _ViewersProfilePageState extends State<ViewersProfilePage>
    with TickerProviderStateMixin {
  final FoodController controller = Get.put(FoodController());
  final PlanController controller1 = Get.put(PlanController());
  Map<String, dynamic> profileDetails = {};
  List<Map<String, dynamic>> childAchievements = [];
  late TabController _tabController;
  List<Map<String, dynamic>> dailyChallenges = [];
  bool isLoading = true;
  bool hasError = false;
  List<Map<String, dynamic>> childrenList = [];
  Map<String, dynamic>? selectedChild;
  String myId = "";
  bool isFollowing = false;
  bool isFollower = false;
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 1, vsync: this);
    getProfileDetails();
    final myId = controller.childId.value;
    final otherFollowers = List<String>.from(profileDetails['followers'] ?? []);
    isFollowing = otherFollowers.contains(myId);
  }

  Future<void> getProfileDetails() async {
    try {
      setState(() {
        isLoading = true;
        hasError = false;
      });

      Map<String, dynamic> fetchedData =
      await Services.getViewersProfile(widget.userId);

      if (fetchedData['success'] == true && fetchedData['data'] != null) {
        final data = fetchedData['data'];

        if (mounted) {
          setState(() {
            profileDetails = data;
            isFollowing = fetchedData['isFollowing'] ?? false;
            isFollower = fetchedData['isFollower'] ?? false;
            isLoading = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            isLoading = false;
            hasError = true;
          });
        }
      }
    } catch (e) {
      print("❌ Error fetching profile details: $e");
      if (mounted) {
        setState(() {
          isLoading = false;
          hasError = true;
        });
      }
    }
  }



  Future<void> _loadDataFaster() async {
    try {
      await Future.wait([
        getAchievements(),
        fetchDailyChallenges(),
      ]);
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    } catch (e) {
      print("Error loading data: $e");
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Future<void> getAchievements() async {
    try {
      final data = await Services.getAchievements(widget.userId);
      if (mounted) {
        setState(() {
          childAchievements = data;
        });
      }
    } catch (e) {
      print("Error fetching achievements: $e");
    }
  }

  Future<void> fetchDailyChallenges() async {
    try {
      final today = DateTime.now();
      final oneMonthAgo = today.subtract(Duration(days: 30));
      final todayStr = today.toIso8601String().split('T')[0];
      final oneMonthAgoStr = oneMonthAgo.toIso8601String().split('T')[0];
      final challenges = await Services.getChallengesByDate(
        childId: controller.childId.value,
        startDate: oneMonthAgoStr,
        endDate: todayStr,
        challengeType: "",
      );

      if (mounted) {
        setState(() {
          dailyChallenges = challenges;
        });
      }
    } catch (e) {
      print("Error fetching daily challenges: $e");
    }
  }

  Widget _buildBioWithLinks(String bioText, ThemeData theme) {
    List<TextSpan> textSpans = [];

    final lines = bioText.split('\n');
    for (int i = 0; i < lines.length; i++) {
      final line = lines[i];
      final words = line.split(' ');

      for (var word in words) {
        if (word.startsWith('@') || word.startsWith('#')) {
          textSpans.add(TextSpan(
            text: '$word ',
            style: theme.textTheme.bodyMedium?.copyWith(
              fontSize: 14,
              height: 1.4,
              color: Colors.blue,
              fontWeight: FontWeight.w500,
            ),
          ));
        } else if (Uri.tryParse(word)?.hasAbsolutePath ?? false) {
          textSpans.add(TextSpan(
            text: '$word ',
            style: theme.textTheme.bodyMedium?.copyWith(
              fontSize: 14,
              height: 1.4,
              color: Colors.blue,
              fontWeight: FontWeight.w500,
            ),
          ));
        } else {
          textSpans.add(TextSpan(
            text: '$word ',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.white,
              fontSize: 14,
              height: 1.4,
            ),
          ));
        }
      }
      if (i < lines.length - 1) {
        textSpans.add(const TextSpan(text: '\n'));
      }
    }

    return RichText(
      text: TextSpan(children: textSpans),
      textAlign: TextAlign.left,
    );
  }


  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      bottom: true,
      top: true,
      child: Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          appBar: AppBar(
            title: Text(
              profileDetails["username"] ?? "",
              style: TextStyle(
                color: theme.primaryColor,
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),

            backgroundColor: theme.scaffoldBackgroundColor,
          ),
          body: SafeArea(child:isLoading
              ? Center(
            child:      Padding(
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
            ),)
              : hasError
              ? Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 48, color: Colors.red),
                SizedBox(height: 16),
                Text(
                  "Failed to load profile",
                  style: theme.textTheme.titleMedium,
                ),
                SizedBox(height: 8),
                TextButton(
                  onPressed: () => getProfileDetails(),
                  child: Text("Retry"),
                ),
              ],
            ),
          )
              : SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4.0),
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: theme.cardColor,
                    ),
                    child: _buildProfileHeader(theme),
                  ),
                ),
                SizedBox(height: 5),
                Column(
                  children: [
                    _buildSectionHeader(
                      title: "Posts",
                      icon: Icons.post_add_rounded,
                      theme: theme,
                      context: context,
                      destination:
                      ViewersPostScreen(userId: widget.userId),
                    ),
                  ],
                ),
              ],
            ),
          ),)
      ),
    );
  }

  Widget _buildSectionHeader({
    required String title,
    required IconData icon,
    required ThemeData theme,
    required BuildContext context,
    required Widget destination,
  }) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => destination,
          ),
        );
      },
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        child: Container(
          width: double.infinity,
          color: theme.cardColor,
          height: 65,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
          child: Row(
            children: [
              Icon(icon, color:Color(0XFF045b31), size: 24),
              SizedBox(width: 8),
              Text(
                title,
                style: theme.textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w500),
              ),
              Spacer(),
              IconButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => destination,
                    ),
                  );
                },
                icon: Icon(Icons.chevron_right, color: theme.primaryColor),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileHeader(ThemeData theme) {
    final currentChildId = controller.childId.value;
    final otherFollowers = List<String>.from(profileDetails['followers'] ?? []);
    final otherFollowings = List<String>.from(profileDetails['myfollowings'] ?? []);
    final myId = controller.childId.value;

    return Skeletonizer(
      enabled: isLoading,
      effect: ShimmerEffect(
        baseColor: theme.brightness == Brightness.dark ? Colors.grey[700]! : Colors.grey[300]!,
        highlightColor: theme.brightness == Brightness.dark ? Colors.grey[500]! : Colors.grey[100]!,
        duration: Duration(milliseconds: 800),
      ),
      child: Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.transparent, width: 2),
                  ),
                  child: ClipOval(
                    child: profileDetails["image"]?.isNotEmpty == true
                        ? CachedNetworkImage(
                      imageUrl: "${Services.baseURL}${profileDetails["image"]}".replaceAll("//api", "/api"),
                      fit: BoxFit.cover,
                      placeholder: (context, url) => CircularProgressIndicator(),
                      errorWidget: (context, url, error) => Icon(Icons.person, size: 50),
                    )
                        : Icon(Icons.person, size: 50),
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 15.0),
                        child: Row(
                          children: [
                            Text(
                              profileDetails["name"] ?? "",
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                fontSize: 18,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          InkWell(
                            onTap: isLoading ? null : () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => Viewersfollowfollowingpage(
                                    profileDetails: profileDetails,
                                    initialTabIndex: 0,
                                  ),
                                ),
                              );
                            },
                            child: _ProfileStat(
                              value: (profileDetails["followers"]?.length ?? 0).toString(),
                              label: "followers",
                              theme: theme,
                            ),
                          ),
                          SizedBox(width: 16),
                          InkWell(
                            onTap: isLoading ? null : () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => Viewersfollowfollowingpage(
                                    profileDetails: profileDetails,
                                    initialTabIndex: 1,
                                  ),
                                ),
                              );
                            },
                            child: _ProfileStat(
                              value: (profileDetails["myfollowings"]?.length ?? 0).toString(),
                              label: "following",
                              theme: theme,
                            ),
                          ),
                        ],
                      ),

                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 5),

            Align(
              alignment: Alignment.centerLeft,
              child: _buildBioWithLinks(profileDetails["bio"].toString(), theme),
            ),

            Padding(
              padding: EdgeInsets.symmetric(horizontal: 4.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  StatefulBuilder(
                    builder: (BuildContext context, StateSetter setButtonState) {
                      String buttonText = "Follow";
                      IconData buttonIcon = Icons.person_add;

                      if (isFollowing) {
                        buttonText = "Unfollow";
                        buttonIcon = Icons.person_remove;
                      } else if (!isFollowing && isFollower) {
                        buttonText = "Follow back";
                        buttonIcon = Icons.person_add;
                      }

                      return GestureDetector(
                        // onTap: () async {
                        //   if (isLoading) return;
                        //   final originalState = isFollowing;
                        //
                        //   setState(() {
                        //     isFollowing = !isFollowing;
                        //   });
                        //
                        //   final input = {
                        //     "id": controller.childId.value,
                        //     "childId": widget.userId,
                        //     "status": isFollowing ? "following" : "Unfollowing",
                        //   };
                        //
                        //   try {
                        //     final result = await Services.updateFollowingStatus(input);
                        //     if (result.isEmpty) {
                        //       // Revert state on failure
                        //       setState(() {
                        //         isFollowing = originalState;
                        //       });
                        //       if (context.mounted) {
                        //         ScaffoldMessenger.of(context).
                        //         SnackBar(
                        //           SnackBar(content: Text("Failed to update follow status")),
                        //         );
                        //       }
                        //     }
                        //   } catch (e) {
                        //     setState(() {
                        //       isFollowing = originalState;
                        //     });
                        //   }
                        // },
                        onTap: () async {
                          if (isLoading) return;
                          final originalState = isFollowing;

                          setState(() {
                            isFollowing = !isFollowing;

                            // ✅ Instantly update the followers count
                            if (isFollowing) {
                              // add myId to followers list if not already there
                              if (!(profileDetails['followers'] as List).contains(controller.childId.value)) {
                                (profileDetails['followers'] as List).add(controller.childId.value);
                              }
                            } else {
                              // remove myId from followers list
                              (profileDetails['followers'] as List).remove(controller.childId.value);
                            }
                          });

                          final input = {
                            "id": controller.childId.value,
                            "childId": widget.userId,
                            "status": isFollowing ? "following" : "Unfollowing",
                          };

                          try {
                            final result = await Services.updateFollowingStatus(input);
                            if (result.isEmpty) {
                              // revert state if API fails
                              setState(() {
                                isFollowing = originalState;
                                if (isFollowing) {
                                  (profileDetails['followers'] as List).add(controller.childId.value);
                                } else {
                                  (profileDetails['followers'] as List).remove(controller.childId.value);
                                }
                              });
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text("Failed to update follow status")),
                                );
                              }
                            }
                          } catch (e) {
                            // revert state on error
                            setState(() {
                              isFollowing = originalState;
                            });
                          }
                        },

                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: isFollowing ? Colors.redAccent : Colors.green,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              Icon(buttonIcon, color: Colors.white, size: 16),
                              SizedBox(width: 6),
                              Text(
                                buttonText,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  SizedBox(width: 12),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileStat extends StatelessWidget {
  final String value;
  final String label;
  final ThemeData theme;

  const _ProfileStat({
    required this.value,
    required this.label,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: Colors.transparent),
      child: Padding(
        padding: EdgeInsets.all(5.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            Align(

              child: Text(
                value,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: theme.primaryColor,
                  fontSize: 20,
                ),
              ),
            ),  Align(
              alignment: Alignment.centerLeft,
              child: Text(
                label,
                style: TextStyle(
                  color: theme.primaryColor,
                  fontSize: 14,
                ),
              ),
            ),

          ],
        ),
      ),
    );
  }
}

class _PostGrid extends StatefulWidget {
  final List<Map<String, dynamic>> childAchievements;

  const _PostGrid({super.key, required this.childAchievements});

  @override
  State<_PostGrid> createState() => _PostGridState();
}

class _PostGridState extends State<_PostGrid> {
  final FoodController controller = Get.put(FoodController());

  static const Map<String, String> challengeIcons = {
    'squats': 'assets/Squats.png',
    'running': 'assets/Running.png',
    'pushups': 'assets/Pushups.png',
    'pullups': 'assets/Pullups.png',
    'plank': 'assets/Plank.png',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (widget.childAchievements.isEmpty) {
      return SafeArea(
        bottom: true,
        top: true,
        child: Scaffold(
          appBar: AppBar(
            leading: IconButton(
              onPressed: () {
                Navigator.pop(context);
              },
              icon:
              Icon(Icons.arrow_back_ios_outlined, color: theme.primaryColor),
            ),
            backgroundColor: theme.scaffoldBackgroundColor,
            title: Text('Activities', style: theme.textTheme.titleMedium),
          ),
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.emoji_events, size: 48, color: theme.disabledColor),
                SizedBox(height: 16),
                Text("No activities yet", style: theme.textTheme.titleMedium),
                SizedBox(height: 8),
                Text("Complete challenges to earn activities",
                    style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ),
      );
    }

    return DefaultTabController(
      length: challengeIcons.length,
      child: SafeArea(
        bottom: true,
        top: true,
        child: Scaffold(
          appBar: AppBar(
            leading: IconButton(
              onPressed: () {
                Navigator.pop(context);
              },
              icon:
              Icon(Icons.arrow_back_ios_outlined, color: theme.primaryColor),
            ),
            backgroundColor: theme.scaffoldBackgroundColor,
            title: Text('Activities', style: theme.textTheme.titleMedium),
            bottom: TabBar(
              isScrollable: true,
              tabs: challengeIcons.entries.map((entry) {
                return Tab(
                  child: Row(
                    children: [
                      Image.asset(entry.value,
                          width: 24, height: 24, color: Colors.lightBlueAccent),
                      SizedBox(width: 8),
                      Text(
                        entry.key[0].toUpperCase() + entry.key.substring(1),
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
          body: TabBarView(
            children: challengeIcons.keys.map((challengeType) {
              final capitalizedChallengeType =
                  challengeType[0].toUpperCase() + challengeType.substring(1);
              return _buildChallengeView(
                  context, challengeType, capitalizedChallengeType);
            }).toList(),
          ),
        ),
      ),
    );
  }

  Widget _buildChallengeView(BuildContext context, String displayChallengeType,
      String apiChallengeType) {
    final theme = Theme.of(context);
    final isRunning = displayChallengeType.toLowerCase() == 'running';

    return FutureBuilder<List<Map<String, dynamic>>>(
      future: isRunning
          ? Services.getRunningHistoryByProfileChild()
          : Services.getChildByChallenge(challengeType: apiChallengeType),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(
              child: CircularProgressIndicator(color: theme.primaryColor));
        }
        if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.fitness_center, size: 48, color: theme.disabledColor),
              SizedBox(height: 16),
              Text(
                "No $displayChallengeType data available",
                style: theme.textTheme.titleMedium,
              ),
              SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text("Back to profile"),
              ),
            ],
          );
        }

        final now = DateTime.now();
        final todayStart = DateTime(now.year, now.month, now.day);
        final yearStart = DateTime(now.year, 1, 1);

        if (isRunning) {
          final runs = snapshot.data!;
          if (runs.isEmpty) {
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.fitness_center,
                    size: 48, color: theme.disabledColor),
                SizedBox(height: 16),
                Text(
                  "No Running data available",
                  style: theme.textTheme.titleMedium,
                ),
                SizedBox(height: 8),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text("Back to profile"),
                ),
              ],
            );
          }

          double calculateTime(Map<String, dynamic> run) {
            try {
              final startTime = run['startTime'] as String;
              final endTime = run['endTime'] as String;
              final startParts = startTime.split(':').map(int.parse).toList();
              final endParts = endTime.split(':').map(int.parse).toList();
              final startSeconds = startParts[0] * 3600 + startParts[1] * 60;
              final endSeconds = endParts[0] * 3600 + endParts[1] * 60;
              final seconds = endSeconds >= startSeconds
                  ? endSeconds - startSeconds
                  : (24 * 3600 - startSeconds) + endSeconds;
              return seconds.toDouble();
            } catch (e) {
              return 0.0;
            }
          }

          final todayRuns = runs.where((run) {
            final date = DateTime.parse(run['date']);
            return date.year == todayStart.year &&
                date.month == todayStart.month &&
                date.day == todayStart.day;
          }).toList();
          final todayRunsCount = todayRuns.length.toDouble();
          final todaySteps = todayRuns.fold<double>(
              0.0, (sum, run) => sum + (run['steps'] as num).toDouble());
          final todayDistance = todayRuns.fold<double>(0.0,
                  (sum, run) => sum + ((run['distance'] as num).toDouble() * 1000));
          final todayTime = todayRuns.fold<double>(
              0.0, (sum, run) => sum + calculateTime(run));

          final yearToDateRuns = runs
              .where((run) => DateTime.parse(run['date']).isAfter(yearStart))
              .toList();
          final yearToDateRunsCount = yearToDateRuns.length.toDouble();
          final yearToDateSteps = yearToDateRuns.fold<double>(
              0.0, (sum, run) => sum + (run['steps'] as num).toDouble());
          final yearToDateDistance = yearToDateRuns.fold<double>(0.0,
                  (sum, run) => sum + ((run['distance'] as num).toDouble() * 1000));
          final yearToDateTime = yearToDateRuns.fold<double>(
              0.0, (sum, run) => sum + calculateTime(run));

          final allTimeRunsCount = runs.length.toDouble();
          final allTimeSteps = runs.fold<double>(
              0.0, (sum, run) => sum + (run['steps'] as num).toDouble());
          final allTimeDistance = runs.fold<double>(0.0,
                  (sum, run) => sum + ((run['distance'] as num).toDouble() * 1000));
          final allTimeTime =
          runs.fold<double>(0.0, (sum, run) => sum + calculateTime(run));

          Widget buildMetricRow(String label, String value) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    label,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(fontWeight: FontWeight.w500),
                  ),
                  Text(
                    value,
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            );
          }

          Widget buildMetricCard(String title, List<Widget> rows) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 16, top: 16, bottom: 8),
                  child: Text(
                    title,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                Card(
                  color: theme.cardColor,
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  child: Column(children: rows),
                ),
                SizedBox(height: 16),
              ],
            );
          }

          List<Widget> buildRunningCardContent(String period, double runs,
              double steps, double distance, double time) {
            final timeInHours = time / 3600;
            if (period == 'today') {
              return [
                buildMetricRow(
                    'Runs', todayRuns.isEmpty ? '0' : runs.toStringAsFixed(0)),
                buildMetricRow('Steps',
                    todayRuns.isEmpty ? '0' : steps.toStringAsFixed(0)),
                buildMetricRow(
                    'Distance',
                    todayRuns.isEmpty
                        ? '0'
                        : '${distance.toStringAsFixed(0)} meters'),
                buildMetricRow(
                    'Time',
                    todayRuns.isEmpty
                        ? '0'
                        : '${timeInHours.toStringAsFixed(2)} hours'),
              ];
            }
            return [
              buildMetricRow('Runs', runs.toStringAsFixed(0)),
              buildMetricRow('Steps', steps.toStringAsFixed(0)),
              buildMetricRow(
                  'Distance', '${distance.toStringAsFixed(0)} meters'),
              buildMetricRow('Time', '${timeInHours.toStringAsFixed(2)} hours'),
            ];
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              buildMetricCard(
                'Today\'s Activity',
                buildRunningCardContent('today', todayRunsCount, todaySteps,
                    todayDistance, todayTime),
              ),
              buildMetricCard(
                'Year-to-Date',
                buildRunningCardContent('yearToDate', yearToDateRunsCount,
                    yearToDateSteps, yearToDateDistance, yearToDateTime),
              ),
              buildMetricCard(
                'All-Time',
                buildRunningCardContent('allTime', allTimeRunsCount,
                    allTimeSteps, allTimeDistance, allTimeTime),
              ),
            ],
          );
        } else {
          final childData = snapshot.data![0];
          final challenges =
          List<Map<String, dynamic>>.from(childData['challenges'] ?? []);
          if (challenges.isEmpty) {
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.fitness_center,
                    size: 48, color: theme.disabledColor),
                SizedBox(height: 16),
                Text(
                  "No $displayChallengeType data available",
                  style: theme.textTheme.titleMedium,
                ),
                SizedBox(height: 8),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text("Back to profile"),
                ),
              ],
            );
          }

          final todayChallenges = challenges.where((entry) {
            final date = DateTime.parse(entry['datetime']);
            return date.year == todayStart.year &&
                date.month == todayStart.month &&
                date.day == todayStart.day;
          }).toList();
          final todayCount = todayChallenges.fold<double>(
              0.0, (sum, entry) => sum + (entry['count'] as num).toDouble());
          final todayReps = todayChallenges.length.toDouble();

          final yearToDateChallenges = challenges
              .where((entry) =>
              DateTime.parse(entry['datetime']).isAfter(yearStart))
              .toList();
          final yearToDateCount = yearToDateChallenges.fold<double>(
              0.0, (sum, entry) => sum + (entry['count'] as num).toDouble());
          final yearToDateReps = yearToDateChallenges.length.toDouble();

          final allTimeCount = challenges.fold<double>(
              0.0, (sum, entry) => sum + (entry['count'] as num).toDouble());
          final allTimeReps = challenges.length.toDouble();

          Widget buildMetricRow(String label, String value) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    label,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(fontWeight: FontWeight.w500),
                  ),
                  Text(
                    value,
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            );
          }

          Widget buildMetricCard(String title, List<Widget> rows) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 16, top: 16, bottom: 8),
                  child: Text(
                    title,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                Card(
                  color: theme.cardColor,
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  child: Column(children: rows),
                ),
                SizedBox(height: 16),
              ],
            );
          }

          List<Widget> buildCardContent(
              String period, double count, double reps) {
            final isPlank = displayChallengeType.toLowerCase() == 'plank';
            final countStr = count.toStringAsFixed(0);
            final repsStr = reps.toStringAsFixed(0);

            if (isPlank) {
              return [
                buildMetricRow('Reps', repsStr),
                buildMetricRow('Time', '$countStr seconds'),
              ];
            } else {
              return [
                buildMetricRow('Count', countStr),
                buildMetricRow('Reps', repsStr),
              ];
            }
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              buildMetricCard(
                'Today\'s Activity',
                buildCardContent('today', todayCount, todayReps),
              ),
              buildMetricCard(
                'Year-to-Date',
                buildCardContent('yearToDate', yearToDateCount, yearToDateReps),
              ),
              buildMetricCard(
                'All-Time',
                buildCardContent('allTime', allTimeCount, allTimeReps),
              ),
            ],
          );
        }
      },
    );
  }
}
