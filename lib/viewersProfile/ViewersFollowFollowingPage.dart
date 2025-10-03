
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dietplanner/Services/Services.dart';
import 'package:dietplanner/viewersProfile/viewersProfilePage.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../BottomNavigation/BottomNavigation.dart';
import '../GetX/GetXController.dart';

// Utility class for action button widgets
class ActionButtonUtils {
  static Widget buildActionButton({
    required String text,
    required IconData icon,
    required VoidCallback onPressed,
    required Color primaryColor, // Pass primaryColor explicitly
    bool isFollowing = false,
    bool disabled = false
  }) {
    return GestureDetector(
      onTap: disabled ? null : onPressed,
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
            Icon(icon, size: 14, color: primaryColor),
            SizedBox(width: 4),
            Flexible(
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: primaryColor,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget buildActionButtonSkeleton() {
    return Container(
      constraints: BoxConstraints(maxWidth: 65),
      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        "Loading",
        style: TextStyle(color: Colors.grey[500], fontSize: 10),
      ),
    );
  }
}

class Viewersfollowfollowingpage extends StatefulWidget {
  final Map<String, dynamic> profileDetails;
  final int initialTabIndex;


  const Viewersfollowfollowingpage({
    super.key,
    required this.profileDetails,
    this.initialTabIndex = 0,
  });

  @override
  State<Viewersfollowfollowingpage> createState() => _ViewersfollowfollowingpageState();
}

class _ViewersfollowfollowingpageState extends State<Viewersfollowfollowingpage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final FoodController controller = Get.put(FoodController());
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this, initialIndex: widget.initialTabIndex);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor; // Get primaryColor here
    return SafeArea(
      bottom: true,
      top: true,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          leading: IconButton(onPressed: (){
            // Get.offAll(
            //       () => BottomNavigation(
            //     index: 5,
            //     tab: 5,
            //     age: controller.age.value,
            //     gender: controller.gender.value ?? "",
            //     bmi: controller.bmi.value,
            //     childId: widget.profileDetails["_id"],
            //   ),
            //   transition: Transition.rightToLeft,
            //   duration: Duration(milliseconds: 400),
            // );

            Get.back();
          }, icon: Icon(CupertinoIcons.back,color: Theme.of(context).primaryColor,)),
          title: Text("Who's With You"),
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          bottom: TabBar(
            controller: _tabController,
            indicatorWeight: 5.0,
            indicatorColor: Colors.deepOrangeAccent,
            labelColor: primaryColor,
            tabAlignment: TabAlignment.center,
            unselectedLabelColor: Colors.grey,
            isScrollable: true,
            tabs: [
              Tab(text: "Followers"
                // "${(widget.profileDetails["followers"]?.length ?? 0).toString()}"
              ),
              Tab(text: "Following"),
              // ${(widget.profileDetails["myfollowings"]?.length ?? 0).toString()}""
              //       "),
            ],
          ),
        ),
        body: Column(
          children: [
            SizedBox(height: 10),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _FollowersListWidget(childId: "${widget.profileDetails["_id"]}", primaryColor: primaryColor),
                  _FollowingListWidget(childId: "${widget.profileDetails["_id"]}", primaryColor: primaryColor),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FollowersListWidget extends StatefulWidget {
  final String childId;
  final Color primaryColor;


  const _FollowersListWidget({required this.childId, required this.primaryColor});

  @override
  State<_FollowersListWidget> createState() => _FollowersListWidgetState();
}

class _FollowersListWidgetState extends State<_FollowersListWidget> {
  List<dynamic> followers = [];
  final FoodController controller = Get.put(FoodController());
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchFollowers();
  }

  Future<void> fetchFollowers() async {
    try {
      final result = await Services.getViewersFollowersOrFollowings({
        "childId": controller.childId.value,
        "viewerId": widget.childId,
        "type": "followers",
      });
      setState(() {
        followers = result;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        isLoading = false;
      });
      print("Error fetching followers: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Skeletonizer(
        enabled: true,
        child: ListView.builder(
          itemCount: 5,
          itemBuilder: (context, index) {
            return Padding(
              padding: EdgeInsets.symmetric(vertical: 0.0, horizontal: 16.0),
              child: Card(
                color: Theme.of(context).cardColor,
                elevation: 0,
                margin: EdgeInsets.symmetric(vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: ListTile(
                  leading: ClipOval(
                    child: Container(
                      width: 50,
                      height: 50,
                      color: Colors.grey[300],
                    ),
                  ),
                  title: Text(
                    "Name",
                    style: TextStyle(fontWeight: FontWeight.normal, color: widget.primaryColor),
                  ),
                  subtitle: Text(
                    "Age: 0, Gender",
                    style: TextStyle(fontWeight: FontWeight.normal, color: widget.primaryColor),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ActionButtonUtils.buildActionButtonSkeleton(),
                      SizedBox(width: 6),
                      ActionButtonUtils.buildActionButtonSkeleton(),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      );
    }

    if (followers.isEmpty) {
      return Center(child: Text("No followers found.", style: TextStyle(color: widget.primaryColor)));
    }

    return ListView.builder(
      itemCount: followers.length,
      itemBuilder: (context, index) {
        final item = followers[index];
        final isCurrentUser = item["_id"] == controller.childId.value;
        return Padding(
          padding: EdgeInsets.symmetric(vertical: 0.0, horizontal: 16.0),
          child: Card(
            color: Theme.of(context).cardColor,
            elevation: 0,
            margin: EdgeInsets.symmetric(vertical: 8),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: ListTile(
              leading: GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ViewersProfilePage(
                        userId: item["_id"],
                        profileDetails: {},
                      ),
                    ),
                  );
                },
                child: ClipOval(
                  child: CachedNetworkImage(
                    imageUrl: "${Services.baseURL}${item['image']}".replaceAll("//api", "/api"),
                    width: 50,
                    height: 50,
                    fit: BoxFit.cover,
                    placeholder: (ctx, url) => CircularProgressIndicator(strokeWidth: 2),
                    errorWidget: (ctx, url, err) => Icon(Icons.person, size: 50, color: widget.primaryColor),
                  ),
                ),
              ),
              title: Text(
                item['name'] ?? 'Unknown',
                style: TextStyle(fontWeight: FontWeight.normal, color: widget.primaryColor),
              ),
              subtitle: Text(
                "Age: ${item['age']}, ${item['gender']}",
                style: TextStyle(fontWeight: FontWeight.normal, color: widget.primaryColor),
              ),
              trailing: isCurrentUser
                  ? const SizedBox()
              : item['isFollowing'] == true
                  ? ActionButtonUtils.buildActionButton(
                text: "Following",
                icon: Icons.check,
                primaryColor: widget.primaryColor,
                isFollowing: true,
                onPressed: () async {
                  bool wasFollowing = item["isFollowing"] ?? false;
                  setState(() {
                    followers.removeWhere((id) => id == item["_id"]);
                    item["isFollowing"] = !wasFollowing;
                  });
                  try {
                    final input = {
                      "id": controller.childId.value,
                      "childId": item["_id"],
                      "status": "Unfollowing",
                    };
                    final result = await Services.updateFollowingStatus(input);
                    if (result.isEmpty) {
                      setState(() {
                        if (!followers.contains(item["_id"])) {
                          followers.add(item["_id"]);
                        }
                        item["isFollowing"] = wasFollowing;
                      });
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("Failed to update follow status")),
                      );
                    }
                  } catch (e) {
                    setState(() {
                      item["isFollowing"] = wasFollowing;
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text("Failed to update follow status")),
                    );
                  }
                },
              )
                  : item['isFollowing'] == false && item['isFollower'] == true
                  ? ActionButtonUtils.buildActionButton(
                text: "Follow back",
                icon: Icons.person_add,
                primaryColor: widget.primaryColor,
                isFollowing: false,
                onPressed: () async {
                  bool wasFollowing = item["isFollowing"] ?? false;
                  setState(() {
                    item["isFollowing"] = !wasFollowing;
                  });
                  try {
                    final input = {
                      "id": controller.childId.value,
                      "childId": item["_id"],
                      "status": "following",
                    };
                    final result = await Services.updateFollowingStatus(input);
                    if (result.isEmpty) {
                      setState(() {
                        item["isFollowing"] = wasFollowing;
                      });
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("Failed to update follow status")),
                      );
                    }
                  } catch (e) {
                    setState(() {
                      item["isFollowing"] = wasFollowing;
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text("Failed to update follow status")),
                    );
                  }
                },
              )
                  : item['isFollowing'] == false && item['isFollower'] == false
                  ? ActionButtonUtils.buildActionButton(
                text: "Follow",
                icon: Icons.person_add_alt,
                primaryColor: widget.primaryColor,
                isFollowing: false,
                onPressed: () async {
                  bool wasFollowing = item["isFollowing"] ?? false;
                  setState(() {
                    item["isFollowing"] = !wasFollowing;
                  });
                  try {
                    final input = {
                      "id": controller.childId.value,
                      "childId": item["_id"],
                      "status": "following",
                    };
                    final result = await Services.updateFollowingStatus(input);
                    if (result.isEmpty) {
                      setState(() {
                        item["isFollowing"] = wasFollowing;
                      });
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("Failed to update follow status")),
                      );
                    }
                  } catch (e) {
                    setState(() {
                      item["isFollowing"] = wasFollowing;
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text("Failed to update follow status")),
                    );
                  }
                },
              )
                  : const SizedBox(), // fallback in case data is missing


            ),
          ),
        );
      },
    );
  }
}
class _FollowingListWidget extends StatefulWidget {
  final String childId;
  final Color primaryColor;

  const _FollowingListWidget({required this.childId, required this.primaryColor});

  @override
  State<_FollowingListWidget> createState() => _FollowingListWidgetState();
}

class _FollowingListWidgetState extends State<_FollowingListWidget> {
  final FoodController controller = Get.put(FoodController());
  List<dynamic> following = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchFollowing();
  }

  Future<void> fetchFollowing() async {
    try {
      final result = await Services.getViewersFollowersOrFollowings({
        "childId": controller.childId.value,
        "viewerId": widget.childId,
        "type": "myfollowings",
      });
      setState(() {
        following = result;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        isLoading = false;
      });
      print("Error fetching following: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Skeletonizer(
        enabled: true,
        child: ListView.builder(
          itemCount: 5,
          itemBuilder: (context, index) {
            return Padding(
              padding: EdgeInsets.symmetric(vertical: 0.0, horizontal: 16.0),
              child: Card(
                color: Theme.of(context).scaffoldBackgroundColor,
                elevation: 0,
                margin: EdgeInsets.symmetric(vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: ListTile(
                  leading: ClipOval(
                    child: Container(
                      width: 50,
                      height: 50,
                      color: Colors.grey[300],
                    ),
                  ),
                  title: Text(
                    "Name",
                    style: TextStyle(fontWeight: FontWeight.normal, color: widget.primaryColor),
                  ),
                  subtitle: Text(
                    "Age: 0, Gender",
                    style: TextStyle(fontWeight: FontWeight.normal, color: widget.primaryColor),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ActionButtonUtils.buildActionButtonSkeleton(),
                      SizedBox(width: 6),
                      ActionButtonUtils.buildActionButtonSkeleton(),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      );
    }

    if (following.isEmpty) {
      return Center(child: Text("No followings found.", style: TextStyle(color: widget.primaryColor)));
    }

    return ListView.builder(
      itemCount: following.length,
      itemBuilder: (context, index) {
        final item = following[index];
        final isCurrentUser = item["_id"] == controller.childId.value;
        return Padding(
          padding: EdgeInsets.symmetric(vertical: 0.0, horizontal: 16.0),
          child: Card(
            color: Colors.transparent.withOpacity(0.1),
            elevation: 0,
            margin: const EdgeInsets.symmetric(vertical: 8),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: ListTile(
              leading: GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ViewersProfilePage(
                        userId: item["_id"],
                        profileDetails: {},
                      ),
                    ),
                  );
                },
                child: ClipOval(
                  child: CachedNetworkImage(
                    imageUrl: "${Services.baseURL}${item['image']}".replaceAll("//api", "/api"),
                    width: 50,
                    height: 50,
                    fit: BoxFit.cover,
                    placeholder: (ctx, url) => CircularProgressIndicator(strokeWidth: 2),
                    errorWidget: (ctx, url, err) => Icon(Icons.person, size: 50, color: Colors.grey),
                  ),
                ),
              ),
              title: Text(
                item['name'] ?? 'Unknown',
                style: TextStyle(fontWeight: FontWeight.normal, color: Colors.white70),
              ),
              subtitle: Text(
                "Age: ${item['age']}, ${item['gender']}",
                style: TextStyle(fontWeight: FontWeight.normal, color: Colors.blueGrey.shade100),
              ),
              trailing:isCurrentUser
                  ? const SizedBox()
              : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if ((item['isFollowing'] ?? false) == true) ...[
                    ActionButtonUtils.buildActionButton(
                      text: "Following",
                      icon: Icons.check,
                      primaryColor: widget.primaryColor,
                      isFollowing: true,
                      onPressed: () {},
                    ),
                    const SizedBox(width: 6),
                    ActionButtonUtils.buildActionButton(
                      text: "Unfollow",
                      icon: Icons.person_remove,
                      primaryColor: widget.primaryColor,
                      isFollowing: true,
                      onPressed: () async {
                        bool wasFollowing = item["isFollowing"] ?? false;
                        setState(() {
                          item["isFollowing"] = !wasFollowing;
                        });
                        try {
                          final input = {
                            "id": controller.childId.value,
                            "childId": item["_id"],
                            "status": "Unfollowing",
                          };
                          final result = await Services.updateFollowingStatus(input);
                          if (result.isEmpty) {
                            setState(() {
                              item["isFollowing"] = wasFollowing;
                            });
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text("Failed to update follow status")),
                            );
                          }
                        } catch (e) {
                          setState(() {
                            item["isFollowing"] = wasFollowing;
                          });
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text("Failed to update follow status")),
                          );
                        }
                      },
                    ),
                  ] else if ((item['isFollowing'] ?? false) == false && (item['isFollower'] ?? false) == true) ...[
                    ActionButtonUtils.buildActionButton(
                      text: "Follow Back",
                      icon: Icons.person_add,
                      primaryColor: widget.primaryColor,
                      isFollowing: false,
                      onPressed: () async {
                        bool wasFollowing = item["isFollowing"] ?? false;
                        setState(() {
                          item["isFollowing"] = !wasFollowing;
                        });
                        try {
                          final input = {
                            "id": controller.childId.value,
                            "childId": item["_id"],
                            "status": "following",
                          };
                          final result = await Services.updateFollowingStatus(input);
                          if (result.isEmpty) {
                            setState(() {
                              item["isFollowing"] = wasFollowing;
                            });
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text("Failed to update follow status")),
                            );
                          }
                        } catch (e) {
                          setState(() {
                            item["isFollowing"] = wasFollowing;
                          });
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text("Failed to update follow status")),
                          );
                        }
                      },
                    ),
                  ] else if ((item['isFollowing'] ?? false) == false && (item['isFollower'] ?? false) == false) ...[
                    ActionButtonUtils.buildActionButton(
                      text: "Follow",
                      icon: Icons.person_add_alt,
                      primaryColor: widget.primaryColor,
                      isFollowing: false,
                      onPressed: () async {
                        bool wasFollowing = item["isFollowing"] ?? false;
                        setState(() {
                          item["isFollowing"] = !wasFollowing;
                        });
                        try {
                          final input = {
                            "id": controller.childId.value,
                            "childId": item["_id"],
                            "status": "following",
                          };
                          final result = await Services.updateFollowingStatus(input);
                          if (result.isEmpty) {
                            setState(() {
                              item["isFollowing"] = wasFollowing;
                            });
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text("Failed to update follow status")),
                            );
                          }
                        } catch (e) {
                          setState(() {
                            item["isFollowing"] = wasFollowing;
                          });
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text("Failed to update follow status")),
                          );
                        }
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

