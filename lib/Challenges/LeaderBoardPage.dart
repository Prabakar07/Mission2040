import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skeletonizer/skeletonizer.dart';
import '../GetX/GetXController.dart';
import '../Profile/ProfilePage.dart';
import '../Services/Services.dart';
import '../viewersProfile/viewersProfilePage.dart';

class CategoryChallengePage extends StatefulWidget {
  final String challengeType;
  final String childId;
  const CategoryChallengePage(
      {Key? key, required this.challengeType, required this.childId})
      : super(key: key);

  @override
  State<CategoryChallengePage> createState() => _CategoryChallengePageState();
}

class _CategoryChallengePageState extends State<CategoryChallengePage>
    with SingleTickerProviderStateMixin {
  final FoodController foodController = Get.find();
  late TabController _tabController;
  List<bool> isLoading = [false, false, false, false]; // Initialize as false
  List<List<dynamic>> challengeData = [[], [], [], []];
  final List<Map<String, dynamic>> ageRanges = [
    {"label": "All Users", "min": 0, "max": 100},
    {"label": "Under 11", "min": 0, "max": 10},
    {"label": "11–18", "min": 11, "max": 18},
    {"label": "Age 60+", "min": 60, "max": 120},
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: ageRanges.length, vsync: this);
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) return;
      _loadChallengesForTab(_tabController.index);
    });
    _loadChallengesForTab(0); // Load initial data for the first tab
  }

  Future<void> _loadChallengesForTab(int index) async {
    // Only set isLoading to true if there's no existing data
    if (challengeData[index].isEmpty) {
      setState(() {
        isLoading[index] = true;
      });
    }

    var input = {
      "challengeType": widget.challengeType,
      "minAge": ageRanges[index]["min"],
      "maxAge": ageRanges[index]["max"],
      "loggedInChildId": widget.childId,
    };
    try {
      final list = await Services.getChallengeByCategory(input);
      setState(() {
        challengeData[index] = list; // Update data only on success
        isLoading[index] = false;
      });
    } catch (e) {
      print("❌ Error loading challenges for tab $index: $e");
      setState(() {
        isLoading[index] = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: ageRanges.length,
      child: SafeArea(
        bottom: true,
        top: true,
        child: Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            leading: IconButton(
                onPressed: () {
                  Get.back();
                },
                icon: Icon(
                  Icons.arrow_back_ios_outlined,
                  color: Theme.of(context).primaryColor,
                )),
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            elevation: 4,
            title: Row(
              children: [
                Icon(Icons.emoji_events,
                    size: 28, color: Theme.of(context).primaryColor),
                SizedBox(width: 8),
                Text(
                  "${widget.challengeType} Leaderboard",
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).primaryColor,
                    letterSpacing: 1.1,
                  ),
                ),
              ],
            ),
            bottom: TabBar(
              controller: _tabController,
              indicator: UnderlineTabIndicator(
                borderSide: BorderSide(
                  width: 4,
                  color: Theme.of(context).primaryColor,
                ),
              ),
              labelColor: Theme.of(context).primaryColor,
              unselectedLabelColor: Colors.grey,
              isScrollable: true,
              labelStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              unselectedLabelStyle: TextStyle(fontSize: 14),
              tabs: ageRanges
                  .map((e) => Tab(
                        child: Container(
                          padding:
                              EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          child: Text(e["label"]),
                        ),
                      ))
                  .toList(),
            ),
          ),
          body: TabBarView(
            controller: _tabController,
            children: List.generate(ageRanges.length, (index) {
              final challenges = challengeData[index];
              return RefreshIndicator(
                onRefresh: () => _loadChallengesForTab(index),
                child: Stack(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: isLoading[index] && challenges.isEmpty
                          ? Skeletonizer(
                              effect: ShimmerEffect(
                                baseColor: Colors.grey[800]!,
                                highlightColor: Colors.grey[800]!,
                              ),
                              child: _buildSkeletonLoader(index),
                            )
                          : challenges.isEmpty && !isLoading[index]
                              ? Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.sentiment_dissatisfied,
                                          color: Theme.of(context).primaryColor,
                                          size: 50),
                                      SizedBox(height: 16),
                                      Text(
                                        "No Users in this age category.",
                                        style: TextStyle(
                                          color: Theme.of(context).primaryColor,
                                          fontSize: 18,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : _buildLeaderboard(index, challenges),
                    ),
                    if (isLoading[index] && !challenges.isEmpty)
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: LinearProgressIndicator(
                          backgroundColor: Colors.grey[800],
                          valueColor: AlwaysStoppedAnimation<Color>(
                              Theme.of(context).primaryColor),
                        ),
                      ),
                  ],
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _buildSkeletonLoader(int index) {
    return Column(
      children: [
        _buildLeaderboardHeader(index),
        SizedBox(height: 16),
        Expanded(
          child: ListView.builder(
            itemCount: 5,
            itemBuilder: (context, i) {
              return _buildLeaderboardCardSkeleton();
            },
          ),
        ),
      ],
    );
  }

  Widget _buildLeaderboardHeader(int index) {
    return RichText(
      textAlign: TextAlign.center,
      text: TextSpan(
        children: [
          TextSpan(
            text: "🏆 Leaderboard\n  ",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 24,
              color: Theme.of(context).primaryColor,
            ),
          ),
          TextSpan(
            text:
                "(${ageRanges[index]["min"]} - ${ageRanges[index]["max"]} years)",
            style: TextStyle(fontSize: 16, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildLeaderboard(int index, List<dynamic> challenges) {
    return Column(
      children: [
        _buildLeaderboardHeader(index),
        SizedBox(height: 16),
        Expanded(
          child: ListView.builder(
            itemCount: challenges.length,
            itemBuilder: (context, i) {
              final c = challenges[i];
              return _buildLeaderboardCard(c);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildLeaderboardCardSkeleton() {
    return Card(
      color: Colors.grey[900],
      elevation: 4,
      margin: EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                CircleAvatar(
                  radius: 25,
                  backgroundColor: Colors.grey[700],
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Rank Name",
                        style: TextStyle(color: Colors.grey[700], fontSize: 16),
                      ),
                      SizedBox(height: 5),
                      Row(
                        children: [
                          Icon(Icons.repeat, size: 14, color: Colors.grey[700]),
                          SizedBox(width: 4),
                          Text("Distance: 0 m",
                              style: TextStyle(
                                  color: Colors.grey[700], fontSize: 12)),
                          SizedBox(width: 12),
                        ],
                      ),

                    ],
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildActionButtonSkeleton(),
                    SizedBox(width: 6),
                    _buildActionButtonSkeleton(),
                  ],
                ),
              ],
            ),

          ],
        ),
      ),
    );
  }

  Widget _buildLeaderboardCard(dynamic c) {
    return GestureDetector(
      onTapDown: (_) => setState(() => c['scale'] = 0.97),
      onTapUp: (_) => setState(() => c['scale'] = 1.0),
      onTapCancel: () => setState(() => c['scale'] = 1.0),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeInOut,
        transform: Matrix4.identity()..scale(c['scale'] ?? 1.0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: Theme.of(context).cardColor,
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.2),
              blurRadius: 10,
              offset: Offset(0, 4),
            )
          ],
        ),
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                GestureDetector(
                  onTap: () {
                    c["childId"] == foodController.childId.value
                        ? Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ProfilePage(),
                            ),
                          )
                        : Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ViewersProfilePage(
                                userId: c["childId"],
                                profileDetails: {},
                              ),
                            ),
                          );
                    // Navigator.push(
                    //   context,
                    //   MaterialPageRoute(
                    //     builder: (context) => ViewersProfilePage(
                    //       userId: c["childId"],
                    //       profileDetails: {},
                    //     ),
                    //   ),
                    // );
                  },
                  child: CircleAvatar(
                    radius: 28,
                    backgroundColor: Colors.grey[100],
                    child: ClipOval(
                      child: CachedNetworkImage(
                        imageUrl: "${Services.baseURL}${c['image']}"
                            .replaceAll("//api", "/api"),
                        width: 56,
                        height: 56,
                        fit: BoxFit.cover,
                        placeholder: (ctx, url) =>
                            CircularProgressIndicator(strokeWidth: 2),
                        errorWidget: (ctx, url, err) =>
                            Icon(Icons.person, size: 28, color: Colors.grey),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "#${c['rank']} ${c['childName']}",
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context).primaryColor),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: 5),
                      Row(
                        children: [
                          Icon(Icons.fiber_smart_record_outlined,
                              size: 14, color: Theme.of(context).primaryColor),
                          SizedBox(width: 4),
                          Text(
                            widget.challengeType == "Running" ||
                                    widget.challengeType == "Cycling"
                                ? "Distance: ${c['distance']} m"
                                : widget.challengeType == "Plank"
                                    ? "MaxSec: ${c['count']} sec"
                                    : "Count: ${c['count']}",
                            style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context).primaryColor),
                          ),
                          SizedBox(width: 15),
                        ],
                      ),
                      // SizedBox(
                      //   height: 5,
                      // ),
                      // Row(
                      //   children: [
                      //     Icon(Icons.cake,
                      //         size: 14, color: Theme.of(context).primaryColor),
                      //     Text(" Age: ${c['age']}",
                      //         style: TextStyle(
                      //             fontSize: 12,
                      //             color: Theme.of(context).primaryColor)),
                      //   ],
                      // ),
                    ],
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    // Check for invalid childId or not logged-in user
                    if (foodController.childId.value.isEmpty ||
                        c["childId"] != foodController.childId.value) ...[
                      _buildActionButton(
                        text: c['isFollowing'] == true ? "Following" : "Follow",
                        icon: c['isFollowing'] == true
                            ? Icons.check
                            : Icons.person_add,
                        isFollowing: c['isFollowing'] == true,
                        onPressed: () async {
                          if (foodController.childId.value.isEmpty) {
                            print(
                                'Warning: Invalid logged-in childId, cannot update follow status');
                            return;
                          }
                          setState(() =>
                          c["isFollowing"] = !(c["isFollowing"] ?? false));
                          await Services.updateFollowingStatus({
                            "id": widget.childId,
                            "childId": c["childId"],
                            "status": c["isFollowing"] == true
                                ? "following"
                                : "Unfollowing",
                          });
                        },
                      ),
                      SizedBox(width: 10),
                    ],
                    // Show badge for logged-in user
                    if (c["childId"] == foodController.childId.value) ...[
                      Text(
                        "You",
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ), // Badge
                      SizedBox(width: 10), // Spacing to align with other buttons
                    ],
                  ],
                )

              ],
            ),
            // SizedBox(
            //   height: 10,
            // ),
            // Row(
            //   mainAxisAlignment: MainAxisAlignment.end,
            //   children: [
            //     // Check for invalid childId or not logged-in user
            //     if (foodController.childId.value.isEmpty ||
            //         c["childId"] != foodController.childId.value) ...[
            //       _buildActionButton(
            //         text: c['isFollowing'] == true ? "Following" : "Follow",
            //         icon: c['isFollowing'] == true
            //             ? Icons.check
            //             : Icons.person_add,
            //         isFollowing: c['isFollowing'] == true,
            //         onPressed: () async {
            //           if (foodController.childId.value.isEmpty) {
            //             print(
            //                 'Warning: Invalid logged-in childId, cannot update follow status');
            //             return;
            //           }
            //           setState(() =>
            //               c["isFollowing"] = !(c["isFollowing"] ?? false));
            //           await Services.updateFollowingStatus({
            //             "id": widget.childId,
            //             "childId": c["childId"],
            //             "status": c["isFollowing"] == true
            //                 ? "following"
            //                 : "Unfollowing",
            //           });
            //         },
            //       ),
            //       SizedBox(width: 10),
            //     ],
            //     // Show badge for logged-in user
            //     if (c["childId"] == foodController.childId.value) ...[
            //       Text(
            //         "You",
            //         style: TextStyle(fontWeight: FontWeight.bold),
            //       ), // Badge
            //       SizedBox(width: 10), // Spacing to align with other buttons
            //     ],
            //   ],
            // )
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required String text,
    required IconData icon,
    required VoidCallback onPressed,
    bool isFollowing = false,
  }) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        constraints: BoxConstraints(minWidth: 70, maxWidth: 100),
        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        margin: EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey[300]!),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: Theme.of(context).primaryColor),
            SizedBox(width: 4),
            Flexible(
              child: Text(
                text,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Theme.of(context).primaryColor),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtonSkeleton() {
    return Container(
      constraints: BoxConstraints(maxWidth: 65),
      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        "Loading",
        style: TextStyle(color: Colors.grey[800], fontSize: 10),
      ),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
}
