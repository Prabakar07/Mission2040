import 'package:cached_network_image/cached_network_image.dart';
import 'package:dietplanner/Chat/chatScreen_test.dart';
import 'package:dietplanner/Services/Services.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../BottomNavigation/BottomNavigation.dart';
import '../GetX/GetXController.dart';
import '../viewersProfile/viewersProfilePage.dart';

// Utility class for action button widgets
class ActionButtonUtils {
  static Widget buildActionButton({
    required String text,
    required IconData icon,
    required VoidCallback onPressed,
    required Color primaryColor, // Pass primaryColor explicitly
    bool isFollowing = false,
  }) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        constraints: BoxConstraints(minWidth: 70, maxWidth: 100),
        padding: EdgeInsets.all(10),
        // margin: EdgeInsets.symmetric(horizontal: 2),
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

  static Widget buildActionButton1({
    required String text,
    required VoidCallback onPressed,
    required Color primaryColor, // Pass primaryColor explicitly
    bool isFollowing = false,
  }) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        constraints: BoxConstraints(minWidth: 70, maxWidth: 100),
        padding: EdgeInsets.all(10),
        // margin: EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey[300]!),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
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
}

class FollowersFollowingPage extends StatefulWidget {
  final Map<String, dynamic> profileDetails;
  final int initialTabIndex;

  const FollowersFollowingPage({
    super.key,
    required this.profileDetails,
    this.initialTabIndex = 0,
  });

  @override
  State<FollowersFollowingPage> createState() => _FollowersFollowingPageState();
}

class _FollowersFollowingPageState extends State<FollowersFollowingPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final FoodController controller = Get.put(FoodController());
  @override
  void initState() {
    super.initState();
    _tabController = TabController(
        length: 2, vsync: this, initialIndex: widget.initialTabIndex);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor =
        Theme.of(context).primaryColor; // Get primaryColor here
    return WillPopScope(
      onWillPop: () async {
        await Get.offAll(
          () => BottomNavigation(
            index: 6,
            tab: 5,
            age: controller.age.value,
            gender: controller.gender.value ?? "",
            bmi: controller.bmi.value,
            childId: widget.profileDetails["_id"],
          ),
          transition: Transition.rightToLeft,
          duration: Duration(milliseconds: 400),
        );
        return false; // Prevent default back navigation
      },
      child: SafeArea(
        bottom: true,
        top: true,
        child: Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            leading: IconButton(
                onPressed: () {
                  Get.offAll(
                    () => BottomNavigation(
                      index: 6,
                      tab: 5,
                      age: controller.age.value,
                      gender: controller.gender.value ?? "",
                      bmi: controller.bmi.value,
                      childId: widget.profileDetails["_id"],
                    ),
                    transition: Transition.rightToLeft,
                    duration: Duration(milliseconds: 400),
                  );
                  //  Navigator.pop(context);
                },
                icon: Icon(
                  CupertinoIcons.back,
                  color: Theme.of(context).primaryColor,
                )),
            title: Text(
              "Who's With You",
              style: TextStyle(color: Theme.of(context).primaryColor),
            ),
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
                    _FollowersListWidget(
                        childId: "${widget.profileDetails["_id"]}",
                        primaryColor: primaryColor),
                    _FollowingListWidget(
                        childId: "${widget.profileDetails["_id"]}",
                        primaryColor: primaryColor),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FollowersListWidget extends StatefulWidget {
  final String childId;
  final Color primaryColor;

  const _FollowersListWidget(
      {required this.childId, required this.primaryColor});

  @override
  State<_FollowersListWidget> createState() => _FollowersListWidgetState();
}

class _FollowersListWidgetState extends State<_FollowersListWidget> {
  List<dynamic> followers = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchFollowers();
  }

  Future<void> fetchFollowers() async {
    try {
      final result = await Services.getFollowersOrFollowings({
        "childid": widget.childId,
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
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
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
                    style: TextStyle(
                        fontWeight: FontWeight.normal,
                        color: widget.primaryColor),
                  ),
                  subtitle: Text(
                    "Age: 0, Gender",
                    style: TextStyle(
                        fontWeight: FontWeight.normal,
                        color: widget.primaryColor),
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
      return Center(
          child: Text("No followers found.",
              style: TextStyle(color: widget.primaryColor)));
    }

    return ListView.builder(
      itemCount: followers.length,
      itemBuilder: (context, index) {
        final item = followers[index];
        return Padding(
          padding: EdgeInsets.symmetric(vertical: 0.0, horizontal: 5.0),
          child: Card(
              color: Theme.of(context).cardColor,
              elevation: 0,
              margin: EdgeInsets.symmetric(vertical: 8),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: Container(
                margin: EdgeInsets.symmetric(vertical: 2, horizontal: 0),
                padding: EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Theme.of(context)
                          .scaffoldBackgroundColor
                          .withOpacity(0.1),
                      blurRadius: 2,
                      offset: Offset(0, 0),
                    ),
                  ],
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Profile Image
                    GestureDetector(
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
                          imageUrl: "${Services.baseURL}${item['image']}"
                              .replaceAll("//api", "/api"),
                          width: 50,
                          height: 50,
                          fit: BoxFit.cover,
                          placeholder: (ctx, url) =>
                              CircularProgressIndicator(strokeWidth: 2),
                          errorWidget: (ctx, url, err) => Icon(Icons.person,
                              size: 50, color: widget.primaryColor),
                        ),
                      ),
                    ),
                    SizedBox(width: 12),
                    // Name, Age, Gender, Follow Actions
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item['name'] ?? 'Unknown',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: widget.primaryColor,
                            ),
                          ),
                          // SizedBox(height: 4),
                          // Text(
                          //   "Age: ${item['age']}, ${item['gender']}",
                          //   style: TextStyle(
                          //     fontSize: 14,
                          //     color: widget.primaryColor,
                          //   ),
                          // ),
                        ],
                      ),
                    ),
                    // Follow/Unfollow + X button
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        item['isFollowing'] == true
                            ? ActionButtonUtils.buildActionButton(
                                text: "Following",
                                icon: Icons.check,
                                primaryColor: widget.primaryColor,
                                isFollowing: true,
                                onPressed: () async {
                                  bool wasFollowing =
                                      item["isFollowing"] ?? false;
                                  setState(() {
                                    followers
                                        .removeWhere((id) => id == item["_id"]);
                                    item["isFollowing"] = !wasFollowing;
                                  });

                                  try {
                                    final input = {
                                      "id": widget.childId,
                                      "childId": item["_id"],
                                      "status": "Unfollowing",
                                    };
                                    final result =
                                        await Services.updateFollowingStatus(
                                            input);
                                    if (result.isEmpty) {
                                      setState(() {
                                        if (!followers.contains(item["_id"])) {
                                          followers.add(item["_id"]);
                                        }

                                        item["isFollowing"] = wasFollowing;
                                      });
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                            content: Text(
                                                "Failed to update follow status")),
                                      );
                                    }
                                  } catch (e) {
                                    setState(() {
                                      item["isFollowing"] = wasFollowing;
                                    });
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                          content: Text(
                                              "Failed to update follow status")),
                                    );
                                  }
                                },
                              )
                            : Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  ActionButtonUtils.buildActionButton1(
                                    text: "Follow back",
                                    primaryColor: widget.primaryColor,
                                    isFollowing: false,
                                    onPressed: () async {
                                      bool wasFollowing =
                                          item["isFollowing"] ?? false;
                                      setState(() {
                                        item["isFollowing"] = !wasFollowing;
                                      });
                                      try {
                                        final input = {
                                          "id": widget.childId,
                                          "childId": item["_id"],
                                          "status": "following",
                                        };
                                        final result = await Services
                                            .updateFollowingStatus(input);
                                        if (result.isEmpty) {
                                          setState(() {
                                            item["isFollowing"] = wasFollowing;
                                          });
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                                content: Text(
                                                    "Failed to update follow status")),
                                          );
                                        }
                                      } catch (e) {
                                        setState(() {
                                          item["isFollowing"] = wasFollowing;
                                        });
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                              content: Text(
                                                  "Failed to update follow status")),
                                        );
                                      }
                                    },
                                  ),
                                  SizedBox(width: 6),
                                  IconButton(
                                      onPressed: () async {
                                        setState(() {
                                          // Optimistically remove from list
                                          followers.removeAt(index);
                                        });
                                        try {
                                          final input = {
                                            "id": widget.childId,
                                            "childId": item["_id"],
                                            "status": "Unfollowers",
                                          };
                                          final result =
                                              await Services.updateFollowStatus(
                                                  input);
                                          if (result.isEmpty) {
                                            setState(() {
                                              followers.insert(index,
                                                  item); // Revert on error
                                            });
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(
                                                  content: Text(
                                                      "Failed to remove follower")),
                                            );
                                          }
                                        } catch (e) {
                                          setState(() {
                                            followers.insert(
                                                index, item); // Revert on error
                                          });
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                                content: Text(
                                                    "Failed to remove follower")),
                                          );
                                        }
                                      },
                                      icon: Icon(Icons.close))
                                ],
                              ),
                        SizedBox(
                          width: 5,
                        ),
                        GestureDetector(
                          onTap: () {
                            Get.to(ChatTest(
                              recipientId: item['_id'] ?? "",
                              imgepath: item['image'] ?? "",
                              name: item['name'] ?? "",
                            ));
                          },
                          child: Center(
                              child: Icon(
                            Icons.message_outlined,
                            color: Colors.white,
                          )),
                        )
                      ],
                    ),
                  ],
                ),
              )),
        );
      },
    );
  }
}

class _FollowingListWidget extends StatefulWidget {
  final String childId;
  final Color primaryColor;

  const _FollowingListWidget(
      {required this.childId, required this.primaryColor});

  @override
  State<_FollowingListWidget> createState() => _FollowingListWidgetState();
}

class _FollowingListWidgetState extends State<_FollowingListWidget> {
  List<dynamic> following = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchFollowing();
  }

  Future<void> fetchFollowing() async {
    try {
      final result = await Services.getFollowersOrFollowings({
        "childid": widget.childId,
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
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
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
                    style: TextStyle(
                        fontWeight: FontWeight.normal,
                        color: widget.primaryColor),
                  ),
                  subtitle: Text(
                    "Age: 0, Gender",
                    style: TextStyle(
                        fontWeight: FontWeight.normal,
                        color: widget.primaryColor),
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
      return Center(
          child: Text("No followings found.",
              style: TextStyle(color: widget.primaryColor)));
    }

    return ListView.builder(
      itemCount: following.length,
      itemBuilder: (context, index) {
        final item = following[index];
        return Padding(
          padding: EdgeInsets.symmetric(vertical: 0.0, horizontal: 16.0),
          child: Card(
              color: Theme.of(context).cardColor,
              elevation: 0,
              margin: const EdgeInsets.symmetric(vertical: 8),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: Container(
                margin: EdgeInsets.symmetric(vertical: 2, horizontal: 0),
                padding: EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Theme.of(context)
                          .scaffoldBackgroundColor
                          .withOpacity(0.1),
                      blurRadius: 2,
                      offset: Offset(0, 0),
                    ),
                  ],
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Profile Image
                    GestureDetector(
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
                          imageUrl: "${Services.baseURL}${item['image']}"
                              .replaceAll("//api", "/api"),
                          width: 50,
                          height: 50,
                          fit: BoxFit.cover,
                          placeholder: (ctx, url) =>
                              CircularProgressIndicator(strokeWidth: 2),
                          errorWidget: (ctx, url, err) => Icon(Icons.person,
                              size: 50, color: widget.primaryColor),
                        ),
                      ),
                    ),
                    SizedBox(width: 12),
                    // Name, Age, Gender, Follow Actions
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item['name'] ?? 'Unknown',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: widget.primaryColor,
                            ),
                          ),
                          // SizedBox(height: 4),
                          // Text(
                          //   "Age: ${item['age']}, ${item['gender']}",
                          //   style: TextStyle(
                          //     fontSize: 14,
                          //     color: widget.primaryColor,
                          //   ),
                          // ),
                        ],
                      ),
                    ),
                    // Follow/Unfollow + X button
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ActionButtonUtils.buildActionButton(
                          text: item['isFollowing'] == true
                              ? "Following"
                              : "Follow",
                          icon: item['isFollowing'] == true
                              ? Icons.check
                              : Icons.person_add,
                          primaryColor: widget.primaryColor,
                          isFollowing: item['isFollowing'] == true,
                          onPressed: () async {
                            bool wasFollowing = item["isFollowing"] ?? false;
                            setState(() {
                              item["isFollowing"] = !wasFollowing;
                            });
                            try {
                              final input = {
                                "id": widget.childId,
                                "childId": item["_id"],
                                "status":
                                    wasFollowing ? "Unfollowing" : "following",
                              };
                              final result =
                                  await Services.updateFollowingStatus(input);
                              if (result.isEmpty) {
                                setState(() {
                                  item["isFollowing"] = wasFollowing;
                                });
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                      content: Text(
                                          "Failed to update follow status")),
                                );
                              }
                            } catch (e) {
                              setState(() {
                                item["isFollowing"] = wasFollowing;
                              });
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                    content:
                                        Text("Failed to update follow status")),
                              );
                            }
                          },
                        ),
                        if (item['isFollowing'] == true) ...[
                          SizedBox(width: 6),
                          IconButton(
                            onPressed: () async {
                              bool wasFollowing = item["isFollowing"] ?? false;
                              setState(() {
                                item["isFollowing"] = !wasFollowing;
                              });
                              try {
                                final input = {
                                  "id": widget.childId,
                                  "childId": item["_id"],
                                  "status": "Unfollowing",
                                };
                                final result =
                                    await Services.updateFollowingStatus(input);
                                if (result.isEmpty) {
                                  setState(() {
                                    item["isFollowing"] = wasFollowing;
                                  });
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                        content: Text(
                                            "Failed to update follow status")),
                                  );
                                }
                              } catch (e) {
                                setState(() {
                                  item["isFollowing"] = wasFollowing;
                                });
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                      content: Text(
                                          "Failed to update follow status")),
                                );
                              }
                            },
                            icon: Icon(Icons.close),
                          ),
                          SizedBox(
                            width: 5,
                          ),
                          GestureDetector(
                            onTap: () {
                              Get.to(ChatTest(
                                recipientId: item['_id'] ?? "",
                                imgepath: item['image'] ?? "",
                                name: item['name'] ?? "",
                              ));
                            },
                            child: Center(
                                child: Icon(
                              Icons.message_outlined,
                              color: Colors.white,
                            )),
                          )
                        ],
                      ],
                    ),
                  ],
                ),
              )),
        );
      },
    );
  }
}
