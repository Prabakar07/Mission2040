import 'dart:convert';
import 'package:dietplanner/UI/MobileNumber.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:http/http.dart' as http;

import '../Chat/Feeds.dart';
import '../Feed/PostModel.dart';
import '../GetX/GetXController.dart';
import '../GetX/PrePlanController.dart';
import '../GetX/WaterIntake1.dart';
import '../Services/Services.dart';
import '../UI/ProfileSelection.dart';
import 'PostScreenDetail.dart';
import 'UpdateProfile.dart';


class AccountSettingsPage extends StatefulWidget {
  final dynamic profileDetails;
  final dynamic controller;

  const AccountSettingsPage({
    Key? key,
    required this.profileDetails,
    required this.controller,
  }) : super(key: key);

  @override
  State<AccountSettingsPage> createState() => _AccountSettingsPageState();
}

class _AccountSettingsPageState extends State<AccountSettingsPage> {
  final FoodController controller = Get.put(FoodController());
  final PlanController controller1 = Get.put(PlanController());
  final WaterIntakeController controller3 = Get.put(WaterIntakeController());
  bool isPublic = false; // Example default, update this from your backend if needed

  Future<void> _handleDelete(BuildContext context) async {
    bool confirm = await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titlePadding: const EdgeInsets.only(top: 20),
        contentPadding: const EdgeInsets.fromLTRB(24, 10, 24, 24),
        title: Column(
          children:  [
            Icon(Icons.warning_amber_rounded, size: 50, color: Colors.deepOrange),
            SizedBox(height: 12),
            Text(
              "Delete Your Profile",
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                  color: Theme.of(context).primaryColor
              ),
            ),
          ],
        ),
        content:  Text(
          "Are you sure you want to delete your account? This action cannot be undone.",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16, color:Theme.of(context).primaryColor),
        ),
        actionsAlignment: MainAxisAlignment.spaceEvenly,
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context, false),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.grey[300],
              foregroundColor: Colors.black87,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child:  Text("Cancel",style: TextStyle(color: Colors.black),),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              elevation: 3,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child:  Text("Delete",style: TextStyle(color: Theme.of(context).primaryColor),),
          ),
        ],
      ),
    );

    if (!confirm) return;

    final childId = controller.childId.value.trim();
    print("Attempting to delete child with ID: $childId");

    if (childId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Child ID not found.")),
      );
      return;
    }

    try {
      final response = await http.post(
        Uri.parse("${Services.baseURL}api/deletebyidchild"),
        headers: {
          "Content-Type": "application/json",
        },
        body: jsonEncode({"id": childId}),
      );

      print("Response status: ${response.statusCode}");
      print("Response body: ${response.body}");

      final result = jsonDecode(response.body);

      if (response.statusCode == 200 && result["Message"] == "Document deleted successfully") {
        print("Deletion successful and navigating to login.");
        Get.offAll(() => ProfileSelectionScreen(key: UniqueKey()));
      } else {
        final errorMsg = result["Message"] ?? "Unexpected error occurred";
        print("Deletion failed: $errorMsg");
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed: $errorMsg")),
        );
      }
    } catch (e) {
      print("Exception caught: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    }
  }

  // Future<void> _handleLogout(BuildContext context) async {
  //
  //   bool confirm = await showDialog(
  //     context: context,
  //     barrierDismissible: false,
  //     builder: (context) => AlertDialog(
  //       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
  //       titlePadding: const EdgeInsets.only(top: 20),
  //       contentPadding: const EdgeInsets.fromLTRB(24, 10, 24, 24),
  //       title: Column(
  //         children:  [
  //           Icon(Icons.logout, size: 48, color: Colors.redAccent),
  //           SizedBox(height: 12),
  //           Text("Logout",
  //               style: TextStyle(
  //                   fontWeight: FontWeight.bold,
  //                   fontSize: 20,
  //                   color: Theme.of(context).primaryColor
  //               )),
  //         ],
  //       ),
  //       content:  Text(
  //         "Are you sure you want to logout?",
  //         textAlign: TextAlign.center,
  //         style: TextStyle(fontSize: 16, color: Theme.of(context).primaryColor),
  //       ),
  //       actionsAlignment: MainAxisAlignment.spaceEvenly,
  //       actions: [
  //         ElevatedButton(
  //           onPressed: () => Navigator.pop(context, false),
  //           style: ElevatedButton.styleFrom(
  //             backgroundColor: Colors.grey[300],
  //             foregroundColor: Colors.black87,
  //             shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
  //           ),
  //           child:  Text("Cancel",style: TextStyle(color:Colors.black),),
  //         ),
  //         ElevatedButton(
  //           onPressed: () => Navigator.pop(context, true),
  //           style: ElevatedButton.styleFrom(
  //             backgroundColor: Colors.redAccent,
  //             foregroundColor: Colors.white,
  //             shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
  //           ),
  //           child:  Text("Logout",style: TextStyle(color:Theme.of(context).primaryColor)),
  //         ),
  //       ],
  //     ),
  //   );
  //
  //   if (confirm) {
  //     FeedsPage.clearCache();
  //     await PostDetailScreen.clearCache();
  //     final foodController = Get.find<FoodController>();
  //     Services.RemoveDeviceID(foodController.childId.toString()??"");
  //
  //     foodController.clearProfileData();
  //     foodController.clearChild();
  //     await Services.pref.clear();
  //     foodController.clearMyFoods();
  //     final postBox = await Hive.openBox<Post1>('postBox');
  //     await postBox.clear();
  //
  //     Get.offAll(() => NovaLoginScreen());
  //   }
  // }

  Future<void> _handleLogout(BuildContext context) async {
    bool confirm = await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titlePadding: const EdgeInsets.only(top: 20),
        contentPadding: const EdgeInsets.fromLTRB(24, 10, 24, 24),
        title: Column(
          children:  [
            Icon(Icons.logout, size: 48, color: Colors.redAccent),
            SizedBox(height: 12),
            Text("Logout",
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                    color: Theme.of(context).primaryColor
                )),
          ],
        ),
        content:  Text(
          "Are you sure you want to logout?",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16, color: Theme.of(context).primaryColor),
        ),
        actionsAlignment: MainAxisAlignment.spaceEvenly,
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context, false),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.grey[300],
              foregroundColor: Colors.black87,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child:  Text("Cancel",style: TextStyle(color:Colors.black),),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child:  Text("Logout",style: TextStyle(color:Theme.of(context).primaryColor)),
          ),
        ],
      ),
    );

    if (confirm) {
      // Show loading overlay
      Get.dialog(
        WillPopScope(
          onWillPop: () async => false,
          child: Center(
            child: Container(
              padding:  EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                   CircularProgressIndicator(color:Theme.of(context).scaffoldBackgroundColor),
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

      try {
        // Start a timer to ensure loading is visible for at least 1.5 seconds
        final minimumLoadingTime = Future.delayed(const Duration(milliseconds: 1500));
        final foodController = Get.find<FoodController>();
       await Services.RemoveDeviceID(foodController.childId.toString()??"");

        // Perform logout operations
        FeedsPage.clearCache();
        await PostDetailScreen.clearCache();


        foodController.clearProfileData();
        foodController.clearChild();
        await Services.pref.clear();
        foodController.clearMyFoods();
        final postBox = await Hive.openBox<Post1>('postBox');
        await postBox.clear();

        // Wait for both operations to complete
        await Future.wait([minimumLoadingTime]);

        // Close loading dialog before navigation
        if (Get.isDialogOpen!) Get.back();

        Get.offAll(() => NovaLoginScreen());
      } catch (e) {
        // Close loading dialog if there's an error
        if (Get.isDialogOpen!) Get.back();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error during logout: $e")),
        );
      }
    }
  }

  void _handleEditProfile() {
    Get.to(
          () => EditProfileScreen(profileDetails: widget.profileDetails),
      transition: Transition.rightToLeft,
      duration: const Duration(milliseconds: 400),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      bottom: true,
      top: true,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          automaticallyImplyLeading: false,
          leading: IconButton(onPressed: (){
            Get.back();
          }, icon: Icon(CupertinoIcons.back,color: Theme.of(context).primaryColor,)),
          title: Text("Account Settings",style: TextStyle(color: Theme.of(context).primaryColor),),
        ),
        body: ListView(
          children: [
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text("Edit Profile"),
              onTap: _handleEditProfile,
            ),
            // ListTile(
            //   leading: const Icon(Icons.privacy_tip_outlined),
            //   title: const Text("Pending "),
            //   onTap: _handleEditProfile,
            // ),
            // SwitchListTile(
            //
            //   secondary: const Icon(Icons.privacy_tip_outlined),
            //   title: const Text("Privacy Settings"),
            //   subtitle: Text(isPublic ? "Public" : "Private"),
            //   value: isPublic,
            //   onChanged: (newValue) async {
            //     bool? confirm = await showDialog(
            //       context: context,
            //       builder: (BuildContext context) {
            //         return AlertDialog(
            //           title: const Text("Change Privacy"),
            //           content: Text(
            //             isPublic
            //                 ? "Are you sure you want to make your profile Public?"
            //                 : "Are you sure you want to make your profile Private?",
            //           ),
            //           actions: [
            //             TextButton(
            //               onPressed: () => Navigator.of(context).pop(false),
            //               child: const Text("Cancel"),
            //             ),
            //             TextButton(
            //               onPressed: () => Navigator.of(context).pop(true),
            //               child: const Text("Yes"),
            //             ),
            //           ],
            //         );
            //       },
            //     );
            //
            //     if (confirm == true) {
            //       setState(() {
            //         isPublic = newValue;
            //       });
            //
            //       // TODO: Call your API to update privacy setting
            //       // Example:
            //       // await http.post(
            //       //   Uri.parse("${Services.baseURL}api/updatePrivacy"),
            //       //   body: jsonEncode({"userId": ..., "isPublic": newValue}),
            //       // );
            //     }
            //   },
            // ),

            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text("Log Out"),
              onTap: () => _handleLogout(context),
            ),
            ListTile(
              leading: const Icon(Icons.delete),
              title: const Text("Delete Profile"),
              textColor: Colors.red,
              iconColor: Colors.red,
              onTap: () => _handleDelete(context),
            ),
          ],
        ),
      ),
    );
  }
}
