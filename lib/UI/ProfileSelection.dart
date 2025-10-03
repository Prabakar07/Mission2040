
import 'dart:convert';

import 'package:dietplanner/UI/AddChild.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:hive/hive.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skeletonizer/skeletonizer.dart';
import '../BottomNavigation/BottomNavigation.dart';
import '../Chat/Feeds.dart';
import '../Feed/PostModel.dart';
import '../GetX/GetXController.dart';
import '../GetX/PrePlanController.dart';
import '../GetX/WaterIntake1.dart';
import '../Profile/PostScreenDetail.dart';
import '../Services/Services.dart';
import 'MobileNumber.dart';

class ProfileSelectionScreen extends StatefulWidget {

  const ProfileSelectionScreen({
    super.key,
  });

  @override
  State<ProfileSelectionScreen> createState() => _ProfileSelectionScreenState();
}

class _ProfileSelectionScreenState extends State<ProfileSelectionScreen> {
  final FoodController childController = Get.put(FoodController());
  final PlanController controller1 = Get.put(PlanController());
  final WaterIntakeController controller3 = Get.put(WaterIntakeController());

  List children = [];
  bool isLoading = false;
  bool isAdding = false;

  @override
  void initState() {
    super.initState();
    _fetchChildren();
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
  Future<void> _fetchChildren() async {
    String? phoneNumber = Services.pref.getString("mobileno");

    if (phoneNumber == null || phoneNumber.isEmpty) {
      print("Error: phoneNumber is null or empty");
      return;
    }

    try {
      setState(() => isLoading = true);
      List<Map<String, dynamic>> childrenData = await Services.getChildren(phoneNumber);

      if (mounted) {
        setState(() {
          children = childrenData.where((child) => child["name"] != null).toList();
          isLoading = false;
        });
      }
    } catch (e) {
      print("Error fetching children: $e");
      Get.snackbar("Error", "Failed to load children data");
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: true,
      top: true,
      child: Scaffold(
        appBar: AppBar(
          actions: [
            PopupMenuButton<String>(
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              icon: Icon(Icons.more_vert, color: Colors.white),
              onSelected: (value) async {
                if (value == 'logout') {
                  final shouldLogout = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      titlePadding: const EdgeInsets.only(top: 20),
                      contentPadding: const EdgeInsets.fromLTRB(24, 10, 24, 24),
                      title: Column(
                        children: [
                          Icon(Icons.logout, size: 48, color: Colors.redAccent),
                          SizedBox(height: 12),
                          Text(
                            "Logout",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 20,
                              color: Theme.of(context).primaryColor,
                            ),
                          ),
                        ],
                      ),
                      content: Text(
                        "Are you sure you want to logout?",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          color: Theme.of(context).primaryColor,
                        ),
                      ),
                      actionsAlignment: MainAxisAlignment.spaceEvenly,
                      actions: [
                        ElevatedButton(
                          onPressed: () => Navigator.pop(context, false),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.grey[300],
                            foregroundColor: Colors.black87,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: Text(
                            "Cancel",
                            style: TextStyle(color: Colors.black),
                          ),
                        ),
                        ElevatedButton(
                          onPressed: () => Navigator.pop(context, true),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.redAccent,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: Text(
                            "Logout",
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  );

                  if (shouldLogout == true) {
                    Get.dialog(
                      WillPopScope(
                        onWillPop: () async => false,
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircularProgressIndicator(color: Theme.of(context).scaffoldBackgroundColor),
                                const SizedBox(height: 20),
                                Text(
                                  "Logging out...",
                                  style: TextStyle(
                                    color: Theme.of(context).scaffoldBackgroundColor,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      barrierDismissible: false,
                    );
                    await Future.delayed(const Duration(milliseconds: 1500));
                    await Services.pref.clear();
                    if (Get.isDialogOpen!) Get.back();
                    Get.offAll(() => NovaLoginScreen());
                  }
                } else if (value == 'delete') {
                  // handle delete action
                }
              },
              itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                PopupMenuItem<String>(
                  value: 'logout',
                  child: ListTile(
                    leading: Icon(Icons.logout, color: Colors.red),
                    title: Text(
                      'Logout',
                      style: TextStyle(color: Colors.black, fontSize: 18),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        backgroundColor: Colors.black,
        body: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(
                    'assets/missionlogo.jpg',
                    height: 60,
                  ),
                  SizedBox(width: 15),
                  Text(
                    "Welcome to Mission 2040",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Column(
                children: [
                  SizedBox(height: 50),
                  Text(
                    children.isEmpty && !isLoading ? "No Profile Found" : "Choose Any Profile..!",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 50),
                  Skeletonizer(
                    enabled: isLoading,
                    effect: ShimmerEffect(
                      baseColor: Colors.grey[700]!,
                      highlightColor: Colors.grey[300]!,
                      duration: Duration(milliseconds: 1000),
                    ),
                    child: Wrap(
                      spacing: 30,
                      runSpacing: 30,
                      alignment: WrapAlignment.center,
                      children: isLoading
                          ? _generateDummyProfiles().map<Widget>((childData) {
                        return buildProfile(
                          childData['name'],
                          childData['image'],
                        );
                      }).toList()
                          : children.map<Widget>((childData) {
                        return
                          GestureDetector(
                            onTap: isLoading || isAdding
                                ? null
                                : () async {
                              setState(() => isLoading = true);

                              String gender = childData["gender"] == "Female" ? "Girls" : "Boys";

                              await Services.pref.setString("lastChildId", childData["_id"]);
                              print("lastchildid");
                              print(Services.pref.getString("lastChildId"));
                              await Services.RemoveDeviceID(childController.childId.toString() ?? "");
                              childController.clearChild();
                              childController.clearMyFoods();

                              controller1.clearChild();
                              controller1.clearMyFoods();
                              controller3.clearWaterData();
                              controller1.clearChild();
                              controller1.clearMyFoods();
                              controller3.clearWaterData();
                              await PostDetailScreen.clearCache();
                              final postBox = Hive.box<Post1>('postsBox');
                              await postBox.clear();
                              FeedsPage.clearCache();

                              childController.updateChild(
                                newChildId: childData["_id"],
                                newName: childData["name"],
                                newAge: int.tryParse(childData["age"].toString()) ?? 0,
                                newGender: childData["gender"],
                                newHeight: childData["height"].toString(),
                                newWeight: childData["weight"].toString(),
                                newBmi: childData["bmi"].toString(),
                                newImage: childData["image"] ?? "",
                                newWaterTarget: int.tryParse(childData["waterInTakeTarget"].toString()) ?? 0,
                                isWaterIntakeTarget: childData["isWaterIntakeTarget"] ?? false,
                                isProteinTarget: childData["isProteinTarget"] ?? false,
                              );

                              controller1.updateChild(
                                newChildId: childData["_id"],
                                newName: childData["name"],
                                newAge: int.tryParse(childData["age"].toString()) ?? 0,
                                newGender: childData["gender"],
                                newHeight: childData["height"].toString(),
                                newWeight: childData["weight"].toString(),
                                newBmi: childData["bmi"].toString(),
                                newImage: childData["image"] ?? "",
                                isWaterIntakeTarget: childData["isWaterIntakeTarget"] ?? false,
                                isProteinTarget: childData["isProteinTarget"] ?? false,
                              );
                              await Services.AddDeviceID(childData["_id"].toString() ?? "");

                              await sendDeviceIdToApi(childData["_id"]);
                              await Get.off(
                                    () => BottomNavigation(
                                  age: int.tryParse(childData["age"].toString()) ?? 0,
                                  gender: gender,
                                  bmi: childData["bmi"].toString(),
                                  childId: childData["_id"].toString(),
                                ),
                                duration: const Duration(milliseconds: 600),
                                transition: Transition.rightToLeft,
                              );

                              setState(() => isLoading = false);
                            },
                            child: buildProfile(
                              childData['name'] ?? 'Unnamed',
                              childData['age'].toString() != "" &&
                                  childData['image'] != null &&
                                  childData['image'] != ""
                                  ? childData['image']
                                  : childData['age'] < 18
                                  ? 'assets/baby.png'
                                  : 'assets/avatar1.png',
                            ),
                          );
                      }).toList(),
                    ),
                  ),
                  SizedBox(height: 50),
                ],
              ),
              Skeletonizer(
                enabled: isAdding,
                effect: ShimmerEffect(
                  baseColor: Colors.grey[700]!, // Medium-dark grey for base
                  highlightColor: Colors.grey[300]!, // Light grey for highlight
                  duration: Duration(milliseconds: 1000), // Slower shimmer
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    buildAddChild(),
                    buildAddAdult(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Map<String, dynamic>> _generateDummyProfiles() {
    return List.generate(
      3,
          (index) => {
        'name': 'Profile $index',
        'image': index % 2 == 0 ? 'assets/baby.png' : 'assets/avatar1.png',
        'age': index % 2 == 0 ? 10 : 20,
      },
    );
  }

  Widget buildProfile(String name, String imagePath) {
    return Column(
      children: [
        CircleAvatar(
          radius: 50,
          backgroundImage: imagePath.startsWith("assets/")
              ? AssetImage(imagePath) as ImageProvider
              : NetworkImage("${Services.baseURL}$imagePath"),
        ),
        SizedBox(height: 10),
        Text(
          name,
          style: TextStyle(color: Colors.white, fontSize: 18),
        ),
      ],
    );
  }


  Widget buildAddChild() {
    return GestureDetector(
      onTap: isLoading || isAdding
          ? null
          : () async {
        setState(() => isAdding = true);
        await Get.to(() => AddChildPage1(isChild: true));
        setState(() => isAdding = false);
        _fetchChildren(); // Refresh children list after adding
      },
      child: Container(
        decoration: BoxDecoration(
          color: Color(0xFF045b31),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(10.0),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundImage: AssetImage("assets/baby.png"),
              ),
              const SizedBox(width: 10),
              const Text(
                "Add Kids",
                style: TextStyle(color: Colors.white, fontSize: 18),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildAddAdult() {
    return GestureDetector(
      onTap: isLoading || isAdding
          ? null
          : () async {
        setState(() => isAdding = true);
        await Get.to(() => AddChildPage1());
        setState(() => isAdding = false);
        _fetchChildren(); // Refresh children list after adding
      },
      child: Container(
        decoration: BoxDecoration(
          color: Color(0xFF045b31),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(10.0),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundImage: AssetImage("assets/avatar1.png"),
              ),
              const SizedBox(width: 10),
              const Text(
                "Add Adults",
                style: TextStyle(color: Colors.white, fontSize: 18),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
