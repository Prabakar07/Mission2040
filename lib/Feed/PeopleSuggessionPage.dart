import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:loading_animation_widget/loading_animation_widget.dart';

import '../GetX/GetXController.dart';
import '../Services/Services.dart';
import '../viewersProfile/viewersProfilePage.dart';

class SuggestedFriendsPage extends StatefulWidget {
  const SuggestedFriendsPage({super.key});

  @override
  State<SuggestedFriendsPage> createState() => _SuggestedFriendsPageState();
}

class _SuggestedFriendsPageState extends State<SuggestedFriendsPage> {
  final FoodController controller = Get.put(FoodController());
  TextEditingController searchController = TextEditingController();
  bool isSearching = false;
  bool isLoad = false;
  var currentChild = "";
  List<PersonModel> people = [];
  List<PersonModel> searchResults = [];

  @override
  void initState() {
    super.initState();
    fetchSuggestedList(); }
  Future<void> fetchSuggestedList() async {
    final result = await Services.SuggestionList(controller.childId.value, 10, 0); // returns List<Map<String, dynamic>>

    setState(() {
      people = result.map((e) => PersonModel.fromJson(e)).toList();
    });
  }



  Future<void> _searchPeople(String query) async {
    final FoodController childController = Get.find();
    currentChild = childController.childId.value;
    print("Current Child ID: $currentChild"); // Debug current user
    if (query.isEmpty) return;

    setState(() {
      isLoad = true;
      isSearching = true;
    });

    final url = Uri.parse('${Services.baseURL}api/searchChild');
    final headers = {"Content-Type": "application/json; charset=utf-8"};
    final body = jsonEncode({"searchText": query, "childId": currentChild});

    Future.delayed(const Duration(seconds: 10), () {
      if (mounted && isLoad && searchResults.isEmpty) {
        setState(() {
          isLoad = false;
        });
      }
    });

    try {
      final response = await http.post(url, headers: headers, body: body);
      if (response.statusCode == 200) {
        final result = jsonDecode(utf8.decode(response.bodyBytes));
        print(jsonEncode(result)); // Debug API response
        final data = result["data"] ?? [];
        setState(() {
          searchResults = List<Map<String, dynamic>>.from(data)
              .map((e) => PersonModel.fromJson(e))
              .toList();
          isLoad = false;
        });
      } else {
        setState(() {
          isLoad = false;
        });
      }
    } catch (e) {
      setState(() {
        isLoad = false;
      });
      print("Error during search: $e");
    }
  }

  void _clearSearch() {
    setState(() {
      searchController.clear();
      isSearching = false;
      searchResults = [];
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: true,
      top: true,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          leading: BackButton(color: Theme.of(context).primaryColor),
          title: Text("Search", style: TextStyle(color: Theme.of(context).primaryColor)),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(50),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: Theme.of(context).primaryColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: TextField(
                      controller: searchController,
                      style: TextStyle(color: Theme.of(context).scaffoldBackgroundColor),
                      onChanged: (value) {
                        _searchPeople(value.trim());
                        setState(() {});
                        if (value.isEmpty) {
                          _clearSearch();
                        }
                      },
                      decoration: InputDecoration(
                        hintText: "Search people...",
                        hintStyle: TextStyle(color: Theme.of(context).scaffoldBackgroundColor),
                        suffixIcon: searchController.text.isNotEmpty
                            ? IconButton(
                          icon: Icon(Icons.clear, color: Theme.of(context).scaffoldBackgroundColor),
                          onPressed: () {
                            _clearSearch();
                            setState(() {});
                          },
                        )
                            : IconButton(
                          icon: Icon(Icons.search, color: Theme.of(context).scaffoldBackgroundColor),
                          onPressed: () {
                            _searchPeople(searchController.text.trim());
                          },
                        ),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        body: isSearching
            ? searchResults.isEmpty
            ? isLoad
            ? Center(
          child: LoadingAnimationWidget.fourRotatingDots(
            color: Theme.of(context).primaryColor,
            size: 50,
          ),
        )
            : Center(
          child: Text("No results found.", style: TextStyle(color: Theme.of(context).primaryColor)),
        )
            : Column(
          children: [
            // Padding(
            //   padding: EdgeInsets.all(12.0),
            //   child: Align(
            //     alignment: Alignment.centerLeft,
            //     child: Text(
            //       "PEOPLE YOU MAY KNOW",
            //       style: TextStyle(color: Theme.of(context).primaryColor, fontWeight: FontWeight.bold),
            //     ),
            //   ),
            // ),
            Expanded(
              child: ListView.builder(
                itemCount: searchResults.length,
                itemBuilder: (context, index) {
                  final person = searchResults[index];
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    leading: GestureDetector(
                      onTap: () {
                        if (person.id != controller.childId.value) {
                          Get.to(() => ViewersProfilePage(
                            userId: person.id,
                            profileDetails: {},
                          ));
                        }
                      },
                      child: CircleAvatar(
                        radius: 30,
                        backgroundColor: Colors.transparent,
                        child: ClipOval(
                          child: Image.network(
                            person.image != null ? "${Services.baseURL}${person.image}" : "",
                            width: 50,
                            height: 50,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Image.asset(
                                'assets/profile.jpeg',
                                width: 50,
                                height: 50,
                                fit: BoxFit.cover,
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                    title: Flexible(
                      child: Text(
                        person.username ?? "",
                        style: TextStyle(color: Theme.of(context).primaryColor,fontSize: 15),
                        softWrap: true,
                        maxLines: 1,
                        overflow: TextOverflow.visible,
                      ),
                    ),


                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("${person.followers.length} followers",
                            style: TextStyle(color: Theme.of(context).primaryColor, fontSize: 12)),
                      ],
                    ),
                    trailing: person.id != controller.childId.value
                        ? IntrinsicWidth(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 4.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.start,
                          children: [
                            StatefulBuilder(
                              builder: (BuildContext context, StateSetter setButtonState) {
                                String buttonText;
                                IconData buttonIcon;
                                Color buttonColor;

                                if (person.isFollowing) {
                                  buttonText = "Unfollow";
                                  buttonIcon = Icons.person_remove;
                                  buttonColor = Colors.black54;
                                } else if (person.isFollower && !person.isFollowing) {
                                  buttonText = "Follow back";
                                  buttonIcon = Icons.person_add;
                                  buttonColor = Colors.green.shade900;
                                } else {
                                  buttonText = "Follow";
                                  buttonIcon = Icons.person_add;
                                  buttonColor = Colors.green.shade900;
                                }

                                return GestureDetector(
                                  onTap: () async {
                                    final originalState = person.isFollowing;
                                    setButtonState(() {
                                      person.isFollowing = !person.isFollowing;
                                    });

                                    final input = {
                                      "id": controller.childId.value,
                                      "childId": person.id,
                                      "status": person.isFollowing
                                          ? "following"
                                          : "Unfollowing",
                                    };

                                    try {
                                      final result =
                                      await Services.updateFollowingStatus(input);
                                      if (result.isEmpty) {
                                        setButtonState(() {
                                          person.isFollowing = originalState;
                                        });
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content:
                                              Text("Failed to update follow status"),
                                            ),
                                          );
                                        }
                                      }
                                    } catch (e) {
                                      setButtonState(() {
                                        person.isFollowing = originalState;
                                      });
                                    }
                                  },
                                  child: Container(
                                    width: 140,
                                    padding:
                                    EdgeInsets.symmetric(horizontal: 5, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: buttonColor,
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(buttonIcon, color: Colors.white, size: 19),
                                        SizedBox(width: 6),
                                        Text(
                                          buttonText,
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 15,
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
                    )
                        : null,

                  );
                },
              ),
            ),
          ],
        )
            : Column(
          children: [
            SizedBox(
              height: 50,
              child: DefaultTabController(
                length: 2,
                child: TabBar(
                  labelColor: Theme.of(context).primaryColor,
                  unselectedLabelColor: Theme.of(context).primaryColor.withOpacity(0.5),
                  indicatorColor: Colors.orange,
                  tabs: [
                    Tab(icon: Icon(Icons.group), text: "Suggestions"),
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(12.0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "PEOPLE YOU MAY KNOW",
                  style: TextStyle(color: Theme.of(context).primaryColor, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: people.length,
                itemBuilder: (context, index) {
                  final person = people[index];
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    leading: CircleAvatar(
                      radius: 30,
                      backgroundColor: Colors.transparent,
                      child: GestureDetector(
                        onTap: () {
                          if (person.id == controller.childId.value) {
                            Get.to(ViewersProfilePage(userId: person.id, profileDetails: {}));
                          } else {
                            Get.to(ViewersProfilePage(userId: person.id, profileDetails: {}));
                          }
                        },
                        child: ClipOval(
                          child: Image.network(
                            person.image != null ? "${Services.baseURL}${person.image}" : "",
                            width: 50,
                            height: 50,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Image.asset(
                                'assets/profile.jpeg',
                                width: 50,
                                height: 50,
                                fit: BoxFit.cover,
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                    title: Flexible(
                      child: Text(
                        person.username ?? "",
                        style: TextStyle(color: Theme.of(context).primaryColor,fontSize: 15),
                        softWrap: true,
                        maxLines: 1,
                        overflow: TextOverflow.visible,
                      ),
                    ),

                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("${person.followersCount} followers",
                            style: TextStyle(color: Theme.of(context).primaryColor, fontSize: 12)),
                      ],
                    ),
                    trailing: person.id != controller.childId.value
                        ? IntrinsicWidth(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 4.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.start,
                          children: [
                            StatefulBuilder(
                              builder: (BuildContext context, StateSetter setButtonState) {
                                String buttonText;
                                IconData buttonIcon;
                                Color buttonColor;

                                if (person.isFollowing) {
                                  buttonText = "Unfollow";
                                  buttonIcon = Icons.person_remove;
                                  buttonColor = Colors.black54;
                                } else if (person.isFollower && !person.isFollowing) {
                                  buttonText = "Follow back";
                                  buttonIcon = Icons.person_add;
                                  buttonColor = Colors.green.shade900;
                                } else {
                                  buttonText = "Follow";
                                  buttonIcon = Icons.person_add;
                                  buttonColor = Colors.green.shade900;
                                }

                                return GestureDetector(
                                  onTap: () async {
                                    final originalState = person.isFollowing;
                                    setButtonState(() {
                                      person.isFollowing = !person.isFollowing;
                                    });

                                    final input = {
                                      "id": controller.childId.value,
                                      "childId": person.id,
                                      "status": person.isFollowing
                                          ? "following"
                                          : "Unfollowing",
                                    };

                                    try {
                                      final result =
                                      await Services.updateFollowingStatus(input);
                                      if (result.isEmpty) {
                                        setButtonState(() {
                                          person.isFollowing = originalState;
                                        });
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content:
                                              Text("Failed to update follow status"),
                                            ),
                                          );
                                        }
                                      }
                                    } catch (e) {
                                      setButtonState(() {
                                        person.isFollowing = originalState;
                                      });
                                    }
                                  },
                                  child: Container(
                                    width: 140,
                                    padding:
                                    EdgeInsets.symmetric(horizontal: 5, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: buttonColor,
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(buttonIcon, color: Colors.white, size: 19),
                                        SizedBox(width: 6),
                                        Text(
                                          buttonText,
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 15,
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
                    )
                        : null,
                  );
                },
              ),
            ),
            // Padding(
            //   padding: const EdgeInsets.all(16),
            //   child: Container(
            //     height: 50,
            //     width: double.infinity,
            //     decoration: BoxDecoration(
            //       color: Colors.deepOrange,
            //       borderRadius: BorderRadius.circular(10),
            //     ),
            //     child: Center(
            //       child: Text("Invite Friends", style: TextStyle(color: Theme.of(context).primaryColor)),
            //     ),
            //   ),
            // ),
          ],
        ),
      ),
    );
  }
}

class PersonModel {
  final String id;
  final String childId;
  final String name;
  final int age;
  final String username;
  final String gender;
  final String height;
  final String weight;
  final String bmi;
  final String userId;
  final int waterInTakeTarget;
  final int followersCount;
  final List<String> followers;
  final int myFollowingsCount;
  final List<String> myFollowings;
  final bool isMyself;
  final bool isPrivate;
  final bool isActive;
  final String status;
  final List<String> challengesCommented;
  final List<String> runningCommented;
  final String createdAt;
  final String updatedAt;
  final String? image;
  bool isFollowing;
  bool isFollower;

  PersonModel({
    required this.id,
    required this.childId,
    required this.name,
    required this.age,
    required this.username,
    required this.gender,
    required this.height,
    required this.weight,
    required this.bmi,
    required this.userId,
    required this.waterInTakeTarget,
    required this.followersCount,
    required this.followers,
    required this.myFollowingsCount,
    required this.myFollowings,
    required this.isMyself,
    required this.isPrivate,
    required this.isActive,
    required this.status,
    required this.challengesCommented,
    required this.runningCommented,
    required this.createdAt,
    required this.updatedAt,
    required this.image,
    required this.isFollowing,
    required this.isFollower,
  });

  factory PersonModel.fromJson(Map<String, dynamic> json) {
    return PersonModel(
      id: json['_id'] ?? '',
      childId: json['childid'] ?? '',
      name: json['name'] ?? '',
      age: json['age'] ?? 0,
      username: json['username'] ?? '',
      gender: json['gender'] ?? '',
      height: json['height'] ?? '',
      weight: json['weight'] ?? '',
      bmi: json['bmi'] ?? '',
      userId: json['userid'] ?? '',
      waterInTakeTarget: json['waterInTakeTarget'] ?? 0,
      followersCount: json['followerscount'] ?? 0,
      followers: List<String>.from(json['followers'] ?? []),
      myFollowingsCount: json['myfollowingscount'] ?? 0,
      myFollowings: List<String>.from(json['myfollowings'] ?? []),
      isMyself: json['isMyself'] ?? false,
      isPrivate: json['isPrivate'] ?? false,
      isActive: json['isActive'] ?? true,
      status: json['status'] ?? '',
      challengesCommented: List<String>.from(json['challengesCommented'] ?? []),
      runningCommented: List<String>.from(json['runningCommented'] ?? []),
      createdAt: json['createdAt'] ?? '',
      updatedAt: json['updatedAt'] ?? '',
      image: json['image'] ?? '',
      isFollowing: json['isFollowing'] is bool ? json['isFollowing'] : false,
      isFollower: json['isFollower'] is bool ? json['isFollower'] : false,
    );
  }
}