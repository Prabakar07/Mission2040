import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dietplanner/Chat/viewChatList.dart';
import 'package:dietplanner/Profile/PostScreenDetail.dart';
import 'package:dietplanner/Screens/WaterIntake.dart';
import 'package:double_back_to_close_app/double_back_to_close_app.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../BottomNavigation/BottomNavigation.dart';
import '../Chat/Feeds.dart';
import '../CustomizedChallenges/category/createcategorypage.dart';
import '../Feed/PostModel.dart';
import '../GetX/GetXController.dart';
import '../GetX/PrePlanController.dart';
import '../GetX/WaterIntake1.dart';
import '../ProteinDetailedScreen.dart';
import '../Services/Services.dart';
import '../UI/AddChild.dart';
import 'FollowersFollowingPage.dart';
import 'SettingsPage.dart';
import 'UpdateProfile.dart';

class ProfilePage extends StatefulWidget {
  final int initialTabIndex;
  bool apiCallNeeded;
  ProfilePage({super.key, this.initialTabIndex = 0, this.apiCallNeeded = true});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage>
    with TickerProviderStateMixin {
  final FoodController controller = Get.put(FoodController());
  final PlanController controller1 = Get.put(PlanController());
  final WaterIntakeController controller3 = Get.put(WaterIntakeController());
  var profileDetails = <String, dynamic>{}.obs;
  var childAchievements = <Map<String, dynamic>>[].obs;
  late TabController _tabController;
  List<Map<String, dynamic>> challengeHistory = [];
  String selectedChallengeType = '';
  bool isLoadingHistory = false;
  var dailyChallenges = <Map<String, dynamic>>[].obs; // Cha
  bool isLoading = false;
  List<Map<String, dynamic>> categories = [];
  bool isLoadingCategories = false;
  List<Map<String, dynamic>> childrenList = [];
  Map<String, dynamic>? selectedChild;
  bool _isDataLoaded = false;
  bool _showHealthSummary = false;
  bool _showWaterIntake = false;
  bool _showQuickActions = false;
  bool _isRefreshing = false;
  @override
  void initState() {
    super.initState();
    // _tabController = TabController(
    //     length: 1, vsync: this, initialIndex: widget.initialTabIndex);
    getProfileDetails(); //
    if (widget.apiCallNeeded == true) {
      getController();
    }

    _initializeData(
        forceRefresh: true); // This should handle all initial data loading
  }

  void getController() async {
    await controller.updateFollowCounts();
  }

  void _initializeData({bool forceRefresh = false}) async {
    setState(() => isLoading = true);

    try {

      await controller.updateProfileData(forceRefresh: forceRefresh);

      // Then load follow counts (after childId is confirmed set)
      if (controller.childId.value.isNotEmpty) {
        await controller.updateFollowCounts(forceRefresh: forceRefresh);
      }

      // Then load children list
      await getChildrenList();
    } catch (e) {
      print("Error initializing data: $e");
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> sendDeviceIdToApi(String childId) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? deviceToken = prefs.getString('device_token');

    if (deviceToken != null) {
      final url = Uri.parse("${Services.baseURL}api/deviceIdByChildId");

      final response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "childId": childId,
          "deviceId": deviceToken,
        }),
      );

      if (response.statusCode == 200) {
        print("Device ID sent successfully");
      } else {
        print("Failed to send device ID: ${response.statusCode}");
        print("Response body: ${response.body}");
      }
    } else {
      print("Device token not found in SharedPreferences");
    }
  }

  Future<void> _loadDataFaster() async {
    print("Loading profile, achievements, and daily challenges...");
    if (!mounted) return;
    setState(() => isLoading = true);
    try {
      await Future.wait([
        // getAchievements(),
        //  fetchDailyChallenges(),
      ]);
    } catch (e) {
      print("Error in loading data: $e");
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> getChildrenList() async {
    String? mob = Services.pref.getString("mobileno");
    if (mob == null) return;
    try {
      final data = await Services.getChildren(mob);
      if (mounted) {
        final currentChildId = controller.childId.value;
        final matchingChild = data.firstWhere(
              (child) => child["_id"] == currentChildId,
          orElse: () => data.isNotEmpty ? data[0] : {},
        );

        setState(() {
          childrenList = data;
          selectedChild = matchingChild.isNotEmpty ? matchingChild : null;
        });
      }
      if (selectedChild != null && selectedChild!.isNotEmpty) {
        print("Before clearing: ${controller.myFoods.length}");
        controller.myFoods.clear();
        print("After clearing: ${controller.myFoods.length}");

        print("Before clearing: ${controller1.myFoods.length}");
        controller1.myFoods.clear();
        print("After clearing: ${controller1.myFoods.length}");

        controller.childId.value = selectedChild!["_id"];
        controller1.childId.value = selectedChild!["_id"];
        await _loadDataFaster();
      }
    } catch (e) {
      print("Error fetching children list: $e");
    }
  }

  // Future<void> getAchievements() async {
  //   try {
  //     final data = await Services.getAchievements(controller.childId.value);
  //     if (mounted) {
  //       setState(
  //           () => childAchievements.value = data); // Assign to RxList value
  //       controller.achievements.value = data; //he in controller
  //     }
  //   } catch (e) {
  //     print("Error fetching achievements: $e");
  //   }
  // }

  // Future<void> fetchDailyChallenges() async {
  //   try {
  //     final today = DateTime.now();
  //     final oneMonthAgo = today.subtract(Duration(days: 30));
  //     final todayStr = today.toIso8601String().split('T')[0];
  //     final oneMonthAgoStr = oneMonthAgo.toIso8601String().split('T')[0];
  //     final challenges = await Services.getChallengesByDate(
  //       childId: controller.childId.value,
  //       startDate: oneMonthAgoStr,
  //       endDate: todayStr,
  //       challengeType: "",
  //     );
  //
  //     if (mounted) {
  //       setState(
  //           () => dailyChallenges.value = challenges); // Assign to RxList value
  //       controller.dailyChallenges.value = challenges; // Assign to RxList value
  //     }
  //   } catch (e) {
  //     print("Error fetching daily challenges: $e");
  //   } finally {
  //     if (mounted) setState(() => isLoading = false);
  //   }
  // }

  Future<void> getChallengeHistory(String challengeType) async {
    try {
      setState(() {
        isLoadingHistory = true;
        selectedChallengeType = challengeType;
      });

      final data = await Services.getChallengeHistory(
        childId: controller.childId.value,
        challengeType: challengeType,
      );

      if (mounted) {
        setState(() {
          challengeHistory = data;
          isLoadingHistory = false;
        });
      }
    } catch (e) {
      print("Error fetching challenge history: $e");
      if (mounted) setState(() => isLoadingHistory = false);
    }
  }

  // Future<void> getProfileDetails() async {
  //   try {
  //     Map<String, dynamic> fetchedData = await Services.getProfile();
  //     if (mounted) {
  //       if (mounted) {
  //         setState(() {
  //           profileDetails.value = fetchedData;
  //           controller.profileDetails.value = fetchedData;
  //           controller.image.value = profileDetails["image"] ?? "";
  //         });
  //       }
  //     }
  //   } catch (e) {
  //     print("❌ Error fetching profile details: $e");
  //     if (mounted) setState(() => isLoading = false);
  //   }
  // }
  Future<void> getProfileDetails({bool forceRefresh = false}) async {
    try {
      Map<String, dynamic> fetchedData = await Services.getProfile();
      if (mounted) {
        setState(() {
          profileDetails.value = fetchedData;
          controller.profileDetails.value = fetchedData;
          controller.image.value =
              profileDetails["image"] ?? controller.image.value;
          controller.followersCount.value = profileDetails["followerscount"] ??
              controller.followersCount.value;
          controller.followingCount.value =
              profileDetails["myfollowingscount"] ??
                  controller.followingCount.value;
          controller.bio.value =
              profileDetails["bio"] ?? controller.bio.value;
        });
      }
    } catch (e) {
      print("❌ Error fetching profile details: $e");
      if (mounted) setState(() => isLoading = false);
    }
  }

  void _showAccountSwitcher(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      builder: (context) {
        return SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.max,
            children: [
              SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[400],
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              SizedBox(height: 10),
              Text(
                "Switch Account",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 10),
              Divider(),
              ...List.generate(childrenList.length, (index) {
                return ListTile(
                  leading: CircleAvatar(
                    backgroundImage: (childrenList[index]['image'] != null &&
                        childrenList[index]['image']!.isNotEmpty)
                        ? NetworkImage(childrenList[index]['image']!)
                        : AssetImage('assets/profile.png') as ImageProvider,
                  ),
                  title: Text(childrenList[index]['name']!),
                  trailing:
                  childrenList[index]['_id'] == controller.childId.value
                      ? Icon(
                    Icons.check_circle,
                    color: Theme.of(context).primaryColor,
                  )
                      : Icon(
                    Icons.radio_button_unchecked,
                    color: Colors.grey,
                  ),
                  onTap: () async {
                    setState(() => isLoading = true);

                    String gender = childrenList[index]["gender"] == "Female"
                        ? "Girls"
                        : "Boys";

                    await Services.pref
                        .setString("lastChildId", childrenList[index]["_id"]);
                    await Services.RemoveDeviceID(
                        controller.childId.toString() ?? "");

                    controller.clearChild();
                    controller.clearMyFoods();
                    controller1.clearChild();
                    controller1.clearMyFoods();
                    controller3.clearWaterData();
                    await PostDetailScreen.clearCache();
                    final postBox = Hive.box<Post1>('postsBox');
                    await postBox.clear();
                    FeedsPage.clearCache();

                    controller.childId.value = childrenList[index]["_id"];
                    await controller.updateProfileData(forceRefresh: true);
                    await controller.updateFollowCounts();
                    controller.updateChild(
                      newChildId: childrenList[index]["_id"],
                      newName: childrenList[index]["name"],
                      newAge:
                      int.tryParse(childrenList[index]["age"].toString()) ??
                          0,
                      newGender: childrenList[index]["gender"],
                      newHeight: childrenList[index]["height"].toString(),
                      newWeight: childrenList[index]["weight"].toString(),
                      newBmi: childrenList[index]["bmi"].toString(),
                      newImage: childrenList[index]["image"] ?? "",
                      newWaterTarget: int.tryParse(childrenList[index]
                      ["waterInTakeTarget"]
                          .toString()) ??
                          0,
                      isWaterIntakeTarget:
                      childrenList[index]["isWaterIntakeTarget"] ?? false,
                      isProteinTarget:
                      childrenList[index]["isProteinTarget"] ?? false,
                    );
                    await sendDeviceIdToApi(controller.childId.value);
                    controller1.updateChild(
                      newChildId: childrenList[index]["_id"],
                      newName: childrenList[index]["name"],
                      newAge:
                      int.tryParse(childrenList[index]["age"].toString()) ??
                          0,
                      newGender: childrenList[index]["gender"],
                      newHeight: childrenList[index]["height"].toString(),
                      newWeight: childrenList[index]["weight"].toString(),
                      newBmi: childrenList[index]["bmi"].toString(),
                      newImage: childrenList[index]["image"] ?? "",
                      isWaterIntakeTarget:
                      childrenList[index]["isWaterIntakeTarget"] ?? false,
                      isProteinTarget:
                      childrenList[index]["isProteinTarget"] ?? false,
                    );
                    await Services.AddDeviceID(
                        childrenList[index]["_id"].toString() ?? "");

                    await Get.offAll(
                          () => BottomNavigation(
                        index: 5,
                        age: int.tryParse(
                            childrenList[index]["age"].toString()) ??
                            0,
                        gender: gender,
                        bmi: childrenList[index]["bmi"].toString(),
                        childId: childrenList[index]["_id"].toString(),
                      ),
                      duration: const Duration(milliseconds: 600),
                      transition: Transition.rightToLeft,
                    );

                    setState(() {
                      isLoading = false;
                      _tabController = TabController(
                          length: 1,
                          vsync: this,
                          initialIndex: widget.initialTabIndex);
                      _initializeData();
                    });
                    Navigator.pop(context);
                  },
                );
              }),
              Divider(),
              ListTile(
                leading: Icon(Icons.add),
                title: Text("Add Account"),
                onTap: () async {
                  setState(() => isLoading = true);
                  var result = await Get.to(
                        () => AddChildPage1(),
                    duration: const Duration(milliseconds: 600),
                    transition: Transition.rightToLeft,
                  );
                  setState(() {
                    isLoading = false;
                    if (result != null) {
                      _tabController = TabController(
                          length: 1,
                          vsync: this,
                          initialIndex: widget.initialTabIndex);
                      _initializeData();
                    }
                  });
                },
              ),
              SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }

  void _startSilentUpdateListener() {
    Future.doWhile(() async {
      if (mounted) {
        await controller.updateProfileData(); // Silent update
        setState(() {
          profileDetails = controller.profileDetails;
          childAchievements = controller.achievements;
          dailyChallenges = controller.dailyChallenges;
        });
      }
      await Future.delayed(Duration(minutes: 1)); // Poll every minute
      return true;
    });
  }

  Widget _buildMetricItem(String label, String value, String unit) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).primaryColor,
          ),
        ),
        Text(
          "$label ($unit)",
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  Widget _buildHealthMetricsSection(ThemeData theme) {
    return _buildCollapsibleSection(
      title: "Health Summary",
      icon: Icons.monitor_heart,
      isExpanded: _showHealthSummary,
      onToggle: () => setState(() => _showHealthSummary = !_showHealthSummary),
      content: _buildHealthMetricsContent(theme),
    );
  }

  Widget _buildHealthMetricsContent(ThemeData theme) {
    return Container(
      padding: EdgeInsets.all(16),
      width: double.infinity,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildMetricItem("BMI", controller.bmi.value, "kg/m²"),
          _buildMetricItem("Weight", controller.weight.value, "kg"),
          _buildMetricItem("Height", controller.height.value, "cm"),
        ],
      ),
    );
  }

  Widget _buildWaterIntakeSection() {
    return _buildCollapsibleSection(
      title: "Today's Water Intake",
      icon: Icons.water_drop,
      isExpanded: _showWaterIntake,
      onToggle: () => setState(() => _showWaterIntake = !_showWaterIntake),
      content: _buildWaterIntakeContent(),
    );
  }

  Widget _buildWaterIntakeContent() {
    final intake = controller3.apiIntakeAmount.value;
    final target = controller3.dailyTarget.value;
    final progress =
    (target == 0 || target.isNaN) ? 0.0 : (intake / target).clamp(0.0, 1.0);

    return Padding(
      padding: EdgeInsets.all(16),
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.symmetric(horizontal: 30),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: Colors.grey[800],
              color: Colors.lightBlueAccent,
              minHeight: 45,
              borderRadius: BorderRadius.circular(100),
            ),
          ),
          SizedBox(height: 8),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 30),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "${(intake / target * 100).toStringAsFixed(0)}%",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  "${controller3.apiIntakeAmount.value}ml / ${controller3.dailyTarget.value}ml",
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionsSection() {
    return _buildCollapsibleSection(
      title: "Quick Actions",
      icon: Icons.flash_on,
      isExpanded: _showQuickActions,
      onToggle: () => setState(() => _showQuickActions = !_showQuickActions),
      content: _buildQuickActionsContent(),
    );
  }

  Widget _buildQuickActionsContent() {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildActionButton(Icons.fitness_center, "Custom Challenge",
              ChallengeCreationPage()),
          // _buildActionButton(Icons.restaurant, "Add Meal", ProteinDetailedPage()),
          // _buildActionButton(Icons.water_drop, "Log Water", WaterIntakePage()),
        ],
      ),
    );
  }

// Reusable collapsible section widget
  Widget _buildCollapsibleSection({
    required String title,
    required IconData icon,
    required bool isExpanded,
    required VoidCallback onToggle,
    required Widget content,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: InkWell(
        onTap: onToggle,
        child: Container(
          width: double.infinity,
          color: Theme.of(context).scaffoldBackgroundColor,
          child: Column(
            children: [
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                height: 65,
                child: Row(
                  children: [
                    Icon(icon, color: Colors.green.shade500, size: 24),
                    SizedBox(width: 8),
                    Text(
                      title,
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(fontWeight: FontWeight.w500),
                    ),
                    Spacer(),
                    IconButton(
                      onPressed: onToggle,
                      icon: Icon(
                        isExpanded ? Icons.expand_less : Icons.expand_more,
                        color: Theme.of(context).primaryColor,
                      ),
                    ),
                  ],
                ),
              ),
              if (isExpanded) content,
            ],
          ),
        ),
      ),
    );
  }
// Add this helper function to parse and style the bio text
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

  Widget _buildRecentAchievements() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text(
            "Recent Achievements",
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        SizedBox(
          height: 100,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: 8),
            itemCount: min(5, childAchievements.length),
            itemBuilder: (context, index) {
              final achievement = childAchievements[index];
              return Padding(
                padding: EdgeInsets.all(8),
                child: CircleAvatar(
                  radius: 40,
                  backgroundColor: Colors.blueAccent.withOpacity(0.2),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.emoji_events, color: Colors.amber),
                      Text(
                        achievement['challengeType'] ?? '',
                        style: TextStyle(fontSize: 10),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton(IconData icon, String label, Widget page) {
    return Column(
      children: [
        IconButton(
          icon: Icon(icon, size: 30),
          onPressed: () {
            // ✅ Navigate to respective page
            // Navigator.push(
            //   context,
            //   MaterialPageRoute(builder: (context) => page),
            // );
            // If using GetX:
            Get.to(() => page);
          },
        ),
        Text(label, style: TextStyle(fontSize: 12)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    print("isLoading in build: $isLoading");
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;

    return SafeArea(
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          automaticallyImplyLeading: true,
          title: Text(
            // "${profileDetails["username"] ?? ""}",
            controller.username.value,
            style: TextStyle(
              color: Theme.of(context).primaryColor,
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    icon: Icon(Icons.group_add_outlined,
                        color: Theme.of(context).primaryColor),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => FollowersFollowingPage(
                            profileDetails: profileDetails,
                          ),
                        ),
                      );
                    },
                  ),
                  IconButton(
                    icon: Icon(Icons.settings,
                        color: Theme.of(context).primaryColor),
                    onPressed: () {
                      Get.to(() => AccountSettingsPage(
                        profileDetails: profileDetails,
                        controller: controller,
                      ));
                    },
                  ),
                ],
              ),
            ),
          ],
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        ),
        body: DoubleBackToCloseApp(
          snackBar: SnackBar(
            content: Row(
              children: [
                Icon(Icons.arrow_back_ios_new, color: Colors.red),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Heading out? Tap back again to exit...',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).primaryColor,
                    ),
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.grey,
            behavior: SnackBarBehavior.floating,
            margin: EdgeInsets.all(16),
            shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            duration: Duration(seconds: 2),
          ),
          child: RefreshIndicator(
            color: Colors.green,
            backgroundColor: Theme.of(context).cardColor,
            strokeWidth: 3,
            onRefresh: () async {
              if (_isRefreshing) return;
              setState(() => _isRefreshing = true);

              try {
                await controller.updateProfileData(forceRefresh: true);
                // await controller.updateFollowCounts(forceRefresh: true);
                // getProfileDetails();
                await getChildrenList();
              } catch (e) {
                print("Refresh error: $e");
              } finally {
                setState(() => _isRefreshing = false);
              }
            },
            child: ListView(
              physics: AlwaysScrollableScrollPhysics(),

              children: [

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4.0),
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Theme.of(context).scaffoldBackgroundColor,
                    ),
                    child: _buildProfileHeader(theme, isLoading: false),
                  ),
                ),
                // SizedBox(height: 5),
                Column(
                  spacing: 0.0,
                  children: [
                    _buildHealthMetricsSection(theme),
                    _buildWaterIntakeSection(),
                    // _buildQuickActionsSection(),

                    _buildSectionHeader(
                      title: "Activities",
                      icon: Icons.local_activity_rounded,
                      theme: theme,
                      context: context,
                      destination: _PostGrid(),
                    ),
                    _buildSectionHeader(
                      title: "Posts",
                      icon: Icons.podcasts_sharp,
                      theme: theme,
                      context: context,
                      destination: PostDetailScreen(),
                    ),
                    // _buildSectionHeader(
                    //   title: "Chat",
                    //   icon: Icons.message_outlined,
                    //   theme: theme,
                    //   context: context,
                    //   destination: ChatListScreen(),
                    // ),
                    SizedBox(
                      height: 15,
                    ),
                    // _buildRecentAchievements()

                    // Card(
                    //   elevation: 2,
                    //   shape: RoundedRectangleBorder(
                    //       borderRadius: BorderRadius.circular(10)),
                    //   child: Container(
                    //     width: double.infinity,
                    //     color: Theme.of(context).cardColor,
                    //     padding: EdgeInsets.fromLTRB(16, 16, 0, 6),
                    //     child: Column(
                    //       children: [
                    //         Row(
                    //           children: [
                    //             Icon(Icons.podcasts_sharp,
                    //                 color: Colors.yellow.shade900, size: 24),
                    //             SizedBox(width: 8),
                    //             Text(
                    //               "My Posts",
                    //               style: theme.textTheme.titleSmall
                    //                   ?.copyWith(fontWeight: FontWeight.w500),
                    //             ),
                    //             Spacer(),
                    //           ],
                    //         ),
                    //         SizedBox(height: 16),
                    //         PostDetailScreen(),
                    //       ],
                    //     ),
                    //   ),
                    // ),
                  ],
                ),
              ],

            ),
          ),
        ),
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
          color: Theme.of(context).scaffoldBackgroundColor,
          height: 65,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
          child: Row(
            children: [
              Icon(icon, color: Colors.green.shade500, size: 24),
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

  Widget _buildProfileHeader(ThemeData theme, {bool isLoading = false}) {
    return Obx(() => Skeletonizer(
      enabled: isLoading,
      effect: ShimmerEffect(
        baseColor: theme.brightness == Brightness.dark
            ? Colors.grey[700]!
            : Colors.grey[300]!,
        highlightColor: theme.brightness == Brightness.dark
            ? Colors.grey[500]!
            : Colors.grey[100]!,
        duration: Duration(milliseconds: 800),
      ),
      child: Container(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border:
                        Border.all(color: Colors.transparent, width: 2),
                      ),
                      child: ClipOval(
                        child: controller.image.value.isNotEmpty
                            ? CachedNetworkImage(
                          imageUrl:
                          "${Services.baseURL}${controller.image.value}"
                              .replaceAll("//api", "/api"),
                          fit: BoxFit.cover,
                        )
                            : Icon(Icons.person, size: 50),
                      ),
                    ),
                    if (!isLoading)
                      InkWell(
                        onTap: () {
                          Get.to(
                                () => EditProfileScreen(
                                profileDetails: profileDetails),
                            transition: Transition.rightToLeft,
                            duration: Duration(milliseconds: 400),
                          );
                        },
                        child: Container(
                          padding: EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: Theme.of(context).primaryColor,
                            shape: BoxShape.circle,
                            border: Border.all(width: 1),
                          ),
                          child: Icon(CupertinoIcons.pencil_outline,
                              size: 20,
                              color: Theme.of(context)
                                  .scaffoldBackgroundColor),
                        ),
                      ),
                  ],
                ),
                SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GestureDetector(
                        onTap: isLoading
                            ? null
                            : () async {
                          _showAccountSwitcher(context);
                        },
                        child: Padding(
                          padding:
                          const EdgeInsets.only(top: 15.0, bottom: 0),
                          child: Row(
                            children: [
                              Expanded(
                                child: Tooltip(
                                  message: controller.name.value,
                                  child: Text(
                                    controller.name.value,
                                    style: theme.textTheme.headlineSmall
                                        ?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 18,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 1,
                                  ),
                                ),
                              ),
                              SizedBox(width: 5),
                              if (!isLoading)
                                Icon(
                                  CupertinoIcons.chevron_down,
                                  size: 16,
                                  color: theme.primaryColor,
                                ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: 8),
                      Obx(() => Row(
                        children: [
                          InkWell(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      FollowersFollowingPage(
                                        profileDetails: profileDetails,
                                        initialTabIndex: 0,
                                      ),
                                ),
                              ).then((_) {
                                // Refresh counts after returning from followers page
                                controller.updateFollowCounts();
                              });
                            },
                            child: _ProfileStat(
                              value: controller.followersCount.value
                                  .toString(),
                              label: "followers",
                              theme: theme,
                            ),
                          ),
                          // SizedBox(width: 16),
                          InkWell(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      FollowersFollowingPage(
                                        profileDetails: profileDetails,
                                        initialTabIndex: 1,
                                      ),
                                ),
                              ).then((_) {
                                // Refresh counts after returning from following page
                                controller.updateFollowCounts();
                              });
                            },
                            child: _ProfileStat(
                              value: controller.followingCount.value
                                  .toString(),
                              label: "Following",
                              theme: theme,
                            ),
                          ),
                        ],
                      )),
                    ],
                  ),
                ),
              ],
            ),
            (controller.bio.value != null &&
                controller.bio.value.toString().trim().isNotEmpty)
                ? Padding(
              padding: const EdgeInsets.only(top: 16.0, bottom: 0.0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: _buildBioWithLinks(controller.bio.value.toString(), theme),
              ),
            )
                : const SizedBox(height: 10),



            // Add Instagram-style action buttons
            if (!isLoading)
              Padding(
                padding:  EdgeInsets.only(top: 0.0),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Get.to(
                                () => EditProfileScreen(
                                profileDetails: profileDetails),
                            transition: Transition.rightToLeft,
                            duration: Duration(milliseconds: 400),
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: Text(
                          "Edit Profile",
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    // SizedBox(width: 8),
                    // Container(
                    //   padding: EdgeInsets.all(8),
                    //   decoration: BoxDecoration(
                    //     shape: BoxShape.rectangle,
                    //     borderRadius: BorderRadius.circular(8),
                    //     border: Border.all(
                    //       color: theme.dividerColor,
                    //       width: 1,
                    //     ),
                    //   ),
                    //   child: Icon(
                    //     Icons.person_add_outlined,
                    //     size: 20,
                    //   ),
                    // ),
                  ],
                ),
              ),
          ],
        ),
      ),
    ));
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
      width: MediaQuery.of(context).size.width * 0.20,
      decoration: BoxDecoration(color: Colors.transparent),
      child: Padding(
        padding: EdgeInsets.all(5.0),
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: theme.primaryColor,
                  fontSize: 20,
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                label,
                style: TextStyle(
                  color: Theme.of(context).primaryColor,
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
  //final List<Map<String, dynamic>> childAchievements;
  const _PostGrid({super.key});

  @override
  State<_PostGrid> createState() => _PostGridState();
}

class _PostGridState extends State<_PostGrid> {
  final FoodController controller = Get.put(FoodController());
  var childAchievements = <Map<String, dynamic>>[].obs;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    getAchievements();
  }

  Future<void> getAchievements() async {
    try {
      final data = await Services.getAchievements(controller.childId.value);
      if (mounted) {
        setState(() {
          childAchievements.value = data;
          controller.achievements.value = data;
          isLoading = false; // ✅ loading complete
        });
      }
    } catch (e) {
      print("Error fetching achievements: $e");
      if (mounted) {
        setState(() {
          isLoading = false; // ✅ even on error, stop loading
        });
      }
    }
  }

  static const Map<String, String> challengeIcons = {
    'squats': 'assets/Squats.png',
    'running': 'assets/Running.png',
    'pushups': 'assets/Pushups.png',
    'pullups': 'assets/Pullups.png',
    'plank': 'assets/Plank.png',
    'skipping': 'assets/Skipping.png',
    'cycling': 'assets/Cycling.png'
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (isLoading) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: theme.scaffoldBackgroundColor,
          title: Text('Activities', style: theme.textTheme.titleMedium),
          leading: IconButton(
            onPressed: () => Navigator.pop(context),
            icon:
            Icon(Icons.arrow_back_ios_outlined, color: theme.primaryColor),
          ),
        ),
        body: Center(
          child: Center(
              child: Padding(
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
              )),
        ),
      );
    }

    return DefaultTabController(
      length: challengeIcons.length,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            onPressed: () {
              Get.offAll(
                BottomNavigation(
                    index: 6,
                    age: int.tryParse(controller.age.value.toString()) ?? 0,
                    gender: controller.gender.value.toString(),
                    bmi: controller.bmi.value.toString(),
                    childId: controller.childId.value.toString()),
              );

              //Navigator.pop(context);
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
    );
  }

  // Widget _buildChallengeView(BuildContext context, String displayChallengeType,
  //     String apiChallengeType) {
  //   final theme = Theme.of(context);
  //   final isRunning = displayChallengeType.toLowerCase() == 'running';
  //   final isCycling = displayChallengeType.toLowerCase() == 'cycling';
  // return FutureBuilder<List<Map<String, dynamic>>>(
  //     future: isRunning||isCycling
  //         ? Services.getRunningHistoryByProfileChild()
  //         : Services.getChildByChallenge(challengeType: apiChallengeType),
  //     builder: (context, snapshot) {
  //       if (snapshot.connectionState == ConnectionState.waiting) {
  //         return Center(
  //             child: Text(""));
  //       }
  //       if (snapshot.hasError || !snapshot.hasData ) {
  //         return Column(
  //           mainAxisAlignment: MainAxisAlignment.center,
  //           children: [
  //             Icon(Icons.fitness_center, size: 48, color: theme.disabledColor),
  //             SizedBox(height: 16),
  //             Text(
  //               "No challenge data available",
  //               style: theme.textTheme.titleMedium,
  //             ),
  //             SizedBox(height: 8),
  //             TextButton(
  //               onPressed: () => Navigator.pop(context),
  //               child: Text("Back to profile"),
  //             ),
  //           ],
  //         );
  //       }
  //       final now = DateTime.now();
  //       final todayStart = DateTime(now.year, now.month, now.day);
  //       final yearStart = DateTime(now.year, 1, 1);
  //       if (isRunning || isCycling) {
  //         final runs = snapshot.data!;
  //         if (runs.isEmpty) {
  //           return Column(
  //             mainAxisAlignment: MainAxisAlignment.center,
  //             children: [
  //               Icon(Icons.fitness_center,
  //                   size: 48, color: theme.disabledColor),
  //               SizedBox(height: 16),
  //               Text(
  //                 "No Running data available",
  //                 style: theme.textTheme.titleMedium,
  //               ),
  //               SizedBox(height: 8),
  //               TextButton(
  //                 onPressed: () => Navigator.pop(context),
  //                 child: Text("Back to profile"),
  //               ),
  //             ],
  //           );
  //         }
  //         double calculateTime(Map<String, dynamic> run) {
  //           try {
  //             final startTime = run['startTime'] as String;
  //             final endTime = run['endTime'] as String;
  //             final startParts = startTime.split(':').map(int.parse).toList();
  //             final endParts = endTime.split(':').map(int.parse).toList();
  //             final startSeconds = startParts[0] * 3600 + startParts[1] * 60;
  //             final endSeconds = endParts[0] * 3600 + endParts[1] * 60;
  //             // Assume same day; handle midnight crossover
  //             final seconds = endSeconds >= startSeconds
  //                 ? endSeconds - startSeconds
  //                 : (24 * 3600 - startSeconds) + endSeconds;
  //             return seconds.toDouble();
  //           } catch (e) {
  //             return 0.0; // Return 0.0 if time parsing fails
  //           }
  //         }
  //
  //         final todayRuns = runs.where((run) {
  //           final date = DateTime.parse(run['date']);
  //           return date.year == todayStart.year &&
  //               date.month == todayStart.month &&
  //               date.day == todayStart.day;
  //         }).toList();
  //         final todayRunsCount = todayRuns.length.toDouble();
  //         final todaySteps = todayRuns.fold<double>(
  //             0.0, (sum, run) => sum + (run['steps'] as num).toDouble());
  //         final todayDistance = todayRuns.fold<double>(
  //             0.0, (sum, run) => sum + ((run['distance'] as num).toDouble()));
  //         final todayTime = todayRuns.fold<double>(
  //             0.0, (sum, run) => sum + calculateTime(run));
  //         final yearToDateRuns = runs
  //             .where((run) => DateTime.parse(run['date']).isAfter(yearStart))
  //             .toList();
  //         final yearToDateRunsCount = yearToDateRuns.length.toDouble();
  //         final yearToDateSteps = yearToDateRuns.fold<double>(
  //             0.0, (sum, run) => sum + (run['steps'] as num).toDouble());
  //         final yearToDateDistance = yearToDateRuns.fold<double>(
  //             0.0, (sum, run) => sum + ((run['distance'] as num).toDouble()));
  //         final yearToDateTime = yearToDateRuns.fold<double>(
  //             0.0, (sum, run) => sum + calculateTime(run));
  //         final allTimeRunsCount = runs.length.toDouble();
  //         final allTimeSteps = runs.fold<double>(
  //             0.0, (sum, run) => sum + (run['steps'] as num).toDouble());
  //         final allTimeDistance = runs.fold<double>(
  //             0.0, (sum, run) => sum + ((run['distance'] as num).toDouble()));
  //         final allTimeTime =
  //         runs.fold<double>(0.0, (sum, run) => sum + calculateTime(run));
  //
  //         // Helper to build metric rows
  //         Widget buildMetricRow(String label, String value) {
  //           return Padding(
  //             padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 20),
  //             child: Row(
  //               mainAxisAlignment: MainAxisAlignment.spaceBetween,
  //               children: [
  //                 Text(
  //                   label,
  //                   style: theme.textTheme.bodyMedium
  //                       ?.copyWith(fontWeight: FontWeight.w500),
  //                 ),
  //                 Text(
  //                   value,
  //                   style: theme.textTheme.bodyMedium,
  //                 ),
  //               ],
  //             ),
  //           );
  //         }
  //
  //         // Helper to build card
  //         Widget buildMetricCard(String title, List<Widget> rows) {
  //           return Column(
  //             crossAxisAlignment: CrossAxisAlignment.start,
  //             children: [
  //               Padding(
  //                 padding: const EdgeInsets.only(left: 16, top: 16, bottom: 8),
  //                 child: Text(
  //                   title,
  //                   style: theme.textTheme.titleMedium
  //                       ?.copyWith(fontWeight: FontWeight.bold),
  //                 ),
  //               ),
  //               Card(
  //                 color: theme.cardColor,
  //                 elevation: 2,
  //                 shape: RoundedRectangleBorder(
  //                     borderRadius: BorderRadius.circular(12)),
  //                 child: Column(children: rows),
  //               ),
  //               SizedBox(height: 16),
  //             ],
  //           );
  //         }
  //
  //         // Build card content for Running
  //         List<Widget> buildRunningCardContent(String period, double runs,
  //             double steps, double distance, double time) {
  //           final timeInHours = time / 3600; // Convert seconds to hours
  //           if (period == 'today') {
  //             return [
  //               buildMetricRow(
  //                   'Runs', todayRuns.isEmpty ? '0' : runs.toStringAsFixed(0)),
  //               buildMetricRow('Steps',
  //                   todayRuns.isEmpty ? '0' : steps.toStringAsFixed(0)),
  //               buildMetricRow(
  //                   'Distance',
  //                   todayRuns.isEmpty
  //                       ? '0'
  //                       : '${distance.toStringAsFixed(0)} m'),
  //               buildMetricRow(
  //                   'Time',
  //                   todayRuns.isEmpty
  //                       ? '0'
  //                       : '${timeInHours.toStringAsFixed(2)} hrs'),
  //             ];
  //           }
  //           return [
  //             buildMetricRow('Runs', runs.toStringAsFixed(0)),
  //             buildMetricRow('Steps', steps.toStringAsFixed(0)),
  //             buildMetricRow('Distance', '${distance.toStringAsFixed(0)} m'),
  //             buildMetricRow('Time', '${timeInHours.toStringAsFixed(2)} hrs'),
  //           ];
  //         }
  //
  //         return ListView(
  //           padding: const EdgeInsets.all(16),
  //           children: [
  //             buildMetricCard(
  //               'Today\'s Activity',
  //               buildRunningCardContent('today', todayRunsCount, todaySteps,
  //                   todayDistance, todayTime),
  //             ),
  //             buildMetricCard(
  //               'Year-to-Date',
  //               buildRunningCardContent('yearToDate', yearToDateRunsCount,
  //                   yearToDateSteps, yearToDateDistance, yearToDateTime),
  //             ),
  //             buildMetricCard(
  //               'All-Time',
  //               buildRunningCardContent('allTime', allTimeRunsCount,
  //                   allTimeSteps, allTimeDistance, allTimeTime),
  //             ),
  //           ],
  //         );
  //       } else {
  //         // Non-Running challenges
  //         final childData = snapshot.data![0];
  //         final challenges =
  //         List<Map<String, dynamic>>.from(childData['challenges'] ?? []);
  //         if (challenges.isEmpty) {
  //           return Column(
  //             mainAxisAlignment: MainAxisAlignment.center,
  //             children: [
  //               Icon(Icons.fitness_center,
  //                   size: 48, color: theme.disabledColor),
  //               SizedBox(height: 16),
  //               Text(
  //                 "No $displayChallengeType data available",
  //                 style: theme.textTheme.titleMedium,
  //               ),
  //               SizedBox(height: 8),
  //               TextButton(
  //                 onPressed: () => Navigator.pop(context),
  //                 child: Text("Back to profile"),
  //               ),
  //             ],
  //           );
  //         }
  //         final todayChallenges = challenges.where((entry) {
  //           final date = DateTime.parse(entry['datetime']);
  //           return date.year == todayStart.year &&
  //               date.month == todayStart.month &&
  //               date.day == todayStart.day;
  //         }).toList();
  //         final todayCount = todayChallenges.fold<double>(
  //             0.0, (sum, entry) => sum + (entry['count'] as num).toDouble());
  //         final todayReps = todayChallenges.length.toDouble();
  //         final yearToDateChallenges = challenges
  //             .where((entry) =>
  //             DateTime.parse(entry['datetime']).isAfter(yearStart))
  //             .toList();
  //         final yearToDateCount = yearToDateChallenges.fold<double>(
  //             0.0, (sum, entry) => sum + (entry['count'] as num).toDouble());
  //         final yearToDateReps = yearToDateChallenges.length.toDouble();
  //         final allTimeCount = challenges.fold<double>(
  //             0.0, (sum, entry) => sum + (entry['count'] as num).toDouble());
  //         final allTimeReps = challenges.length.toDouble();
  //         Widget buildMetricRow(String label, String value) {
  //           return Padding(
  //             padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
  //             child: Row(
  //               mainAxisAlignment: MainAxisAlignment.spaceBetween,
  //               children: [
  //                 Text(
  //                   label,
  //                   style: theme.textTheme.bodyMedium
  //                       ?.copyWith(fontWeight: FontWeight.w500),
  //                 ),
  //                 Text(
  //                   value,
  //                   style: theme.textTheme.bodyMedium,
  //                 ),
  //               ],
  //             ),
  //           );
  //         }
  //
  //         Widget buildMetricCard(String title, List<Widget> rows) {
  //           return Column(
  //             crossAxisAlignment: CrossAxisAlignment.start,
  //             children: [
  //               Padding(
  //                 padding: const EdgeInsets.only(left: 16, top: 16, bottom: 8),
  //                 child: Text(
  //                   title,
  //                   style: theme.textTheme.titleMedium
  //                       ?.copyWith(fontWeight: FontWeight.bold),
  //                 ),
  //               ),
  //               Card(
  //                 color: theme.cardColor,
  //                 elevation: 2,
  //                 shape: RoundedRectangleBorder(
  //                     borderRadius: BorderRadius.circular(12)),
  //                 child: Column(children: rows),
  //               ),
  //               SizedBox(height: 16),
  //             ],
  //           );
  //         }
  //
  //         List<Widget> buildCardContent(
  //             String period, double count, double reps) {
  //           final isPlank = displayChallengeType.toLowerCase() == 'plank';
  //           final countStr = count.toStringAsFixed(0);
  //           final repsStr = reps.toStringAsFixed(0);
  //
  //           if (isPlank) {
  //             return [
  //               // buildMetricRow('Count', countStr),
  //               buildMetricRow('Reps', repsStr),
  //               buildMetricRow('Time', '$countStr s'),
  //             ];
  //           } else {
  //             return [
  //               buildMetricRow('Count', countStr),
  //               buildMetricRow('Reps', repsStr),
  //             ];
  //           }
  //         }
  //
  //         return ListView(
  //           padding: const EdgeInsets.all(16),
  //           children: [
  //             buildMetricCard(
  //               'Today\'s Activity',
  //               buildCardContent('today', todayCount, todayReps),
  //             ),
  //             buildMetricCard(
  //               'Year-to-Date',
  //               buildCardContent('yearToDate', yearToDateCount, yearToDateReps),
  //             ),
  //             buildMetricCard(
  //               'All-Time',
  //               buildCardContent('allTime', allTimeCount, allTimeReps),
  //             ),
  //           ],
  //         );
  //       }
  //     },
  //   );
  // }

  Widget _buildChallengeView(BuildContext context, String displayChallengeType,
      String apiChallengeType) {
    final theme = Theme.of(context);
    final isRunning = displayChallengeType.toLowerCase() == 'running';
    final isCycling = displayChallengeType.toLowerCase() == 'cycling';

    return FutureBuilder<List<Map<String, dynamic>>>(
      future: isRunning
          ? Services.getRunningHistoryByProfileChild()
          : isCycling
          ? Services.getCyclingHistoryByProfileChild()
          : Services.getChildByChallenge(challengeType: apiChallengeType),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Padding(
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
          );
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

        // Helper widgets
        Widget buildMetricRow(String label, String value) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 20),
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

        if (isRunning || isCycling) {
          // Handle both running and cycling data
          final activities = snapshot.data!;

          if (activities.isEmpty) {
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.fitness_center,
                    size: 48, color: theme.disabledColor),
                SizedBox(height: 16),
                Text(
                  "No ${displayChallengeType} data available",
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

          double calculateTime(Map<String, dynamic> activity) {
            try {
              final startTime = activity['startTime'] as String? ?? '00:00';
              final endTime = activity['endTime'] as String? ?? '00:00';
              final startParts = startTime.split(':').map(int.parse).toList();
              final endParts = endTime.split(':').map(int.parse).toList();
              final startSeconds = startParts[0] * 3600 + startParts[1] * 60;
              final endSeconds = endParts[0] * 3600 + endParts[1] * 60;
              // Assume same day; handle midnight crossover
              final seconds = endSeconds >= startSeconds
                  ? endSeconds - startSeconds
                  : (24 * 3600 - startSeconds) + endSeconds;
              return seconds.toDouble();
            } catch (e) {
              return 0.0;
            }
          }

          final todayActivities = activities.where((activity) {
            try {
              final dateString = activity['date'] as String?;
              if (dateString == null) return false;
              final date = DateTime.parse(dateString);
              return date.year == todayStart.year &&
                  date.month == todayStart.month &&
                  date.day == todayStart.day;
            } catch (e) {
              return false;
            }
          }).toList();

          final todayActivitiesCount = todayActivities.length.toDouble();
          final todaySteps = isRunning
              ? todayActivities.fold<double>(
              0.0,
                  (sum, activity) =>
              sum + ((activity['steps'] as num?)?.toDouble() ?? 0.0))
              : 0.0;
          final todayDistance = todayActivities.fold<double>(
              0.0,
                  (sum, activity) =>
              sum + ((activity['distance'] as num?)?.toDouble() ?? 0.0));
          final todayTime = todayActivities.fold<double>(
              0.0, (sum, activity) => sum + calculateTime(activity));
          final yearToDateActivities = activities.where((activity) {
            try {
              final dateString = activity['date'] as String?;
              if (dateString == null) return false;
              return DateTime.parse(dateString).isAfter(yearStart);
            } catch (e) {
              return false;
            }
          }).toList();
          final yearToDateActivitiesCount =
          yearToDateActivities.length.toDouble();
          final yearToDateSteps = isRunning
              ? yearToDateActivities.fold<double>(
              0.0,
                  (sum, activity) =>
              sum + ((activity['steps'] as num?)?.toDouble() ?? 0.0))
              : 0.0;
          final yearToDateDistance = yearToDateActivities.fold<double>(
              0.0,
                  (sum, activity) =>
              sum + ((activity['distance'] as num?)?.toDouble() ?? 0.0));
          final yearToDateTime = yearToDateActivities.fold<double>(
              0.0, (sum, activity) => sum + calculateTime(activity));
          final allTimeActivitiesCount = activities.length.toDouble();
          final allTimeSteps = isRunning
              ? activities.fold<double>(
              0.0,
                  (sum, activity) =>
              sum + ((activity['steps'] as num?)?.toDouble() ?? 0.0))
              : 0.0;
          final allTimeDistance = activities.fold<double>(
              0.0,
                  (sum, activity) =>
              sum + ((activity['distance'] as num?)?.toDouble() ?? 0.0));
          final allTimeTime = activities.fold<double>(
              0.0, (sum, activity) => sum + calculateTime(activity));

          // Build card content for Running/Cycling
          List<Widget> buildActivityCardContent(String period,
              double activities, double steps, double distance, double time) {
            final timeInHours = time / 3600;
            //final distanceKm = distance / 1000;
            final distanceKm = distance; // Convert meters to kilometers

            return [
              buildMetricRow('Activities', activities.toStringAsFixed(0)),
              if (isRunning) buildMetricRow('Steps', steps.toStringAsFixed(0)),
              buildMetricRow('Distance', '${distanceKm.toStringAsFixed(2)} km'),
              buildMetricRow('Time', '${timeInHours.toStringAsFixed(2)} hrs'),
            ];
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              buildMetricCard(
                'Today\'s Activity',
                buildActivityCardContent('today', todayActivitiesCount,
                    todaySteps, todayDistance, todayTime),
              ),
              buildMetricCard(
                'Year-to-Date',
                buildActivityCardContent(
                    'yearToDate',
                    yearToDateActivitiesCount,
                    yearToDateSteps,
                    yearToDateDistance,
                    yearToDateTime),
              ),
              buildMetricCard(
                'All-Time',
                buildActivityCardContent('allTime', allTimeActivitiesCount,
                    allTimeSteps, allTimeDistance, allTimeTime),
              ),
            ],
          );
        } else {
          // Handle other challenge types (plank, pushups, etc.)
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
            try {
              final dateString = entry['datetime'] as String?;
              if (dateString == null) return false;
              final date = DateTime.parse(dateString);
              return date.year == todayStart.year &&
                  date.month == todayStart.month &&
                  date.day == todayStart.day;
            } catch (e) {
              return false;
            }
          }).toList();

          final todayCount = todayChallenges.fold<double>(
              0.0,
                  (sum, entry) =>
              sum + ((entry['count'] as num?)?.toDouble() ?? 0.0));
          final todayReps = todayChallenges.length.toDouble();

          final yearToDateChallenges = challenges.where((entry) {
            try {
              final dateString = entry['datetime'] as String?;
              if (dateString == null) return false;
              return DateTime.parse(dateString).isAfter(yearStart);
            } catch (e) {
              return false;
            }
          }).toList();

          final yearToDateCount = yearToDateChallenges.fold<double>(
              0.0,
                  (sum, entry) =>
              sum + ((entry['count'] as num?)?.toDouble() ?? 0.0));
          final yearToDateReps = yearToDateChallenges.length.toDouble();

          final allTimeCount = challenges.fold<double>(
              0.0,
                  (sum, entry) =>
              sum + ((entry['count'] as num?)?.toDouble() ?? 0.0));
          final allTimeReps = challenges.length.toDouble();

          List<Widget> buildCardContent(
              String period, double count, double reps) {
            final isPlank = displayChallengeType.toLowerCase() == 'plank';
            final countStr = count.toStringAsFixed(0);
            final repsStr = reps.toStringAsFixed(0);

            if (isPlank) {
              return [
                buildMetricRow('Reps', repsStr),
                buildMetricRow('Time', '$countStr s'),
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

///the below is the correct oine
