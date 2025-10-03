import 'package:get/get.dart';

import '../Services/Services.dart';

// Existing FoodController code remains unchanged...

class FoodController extends GetxController {
  // Observable list for my foods
  var myFoods = <Map<String, dynamic>>[].obs;
// var isWaterTargetSet =false.obs;
  var followersCount = 0.obs;
  var followingCount = 0.obs;
  // var lastFollowUpdate = DateTime(1970).obs;

  // final Map<String, Map<String, dynamic>> _profileCache = {};
  // DateTime? _lastFullProfileUpdate;

  // Optimized follow counts update
  // In FoodController.dart

  @override
  void onInit() {
    super.onInit();
    loadIntakePrefs(); // ✅ restore saved prefs when controller is created
  }

  void loadIntakePrefs() {
    if (Services.pref == null) return; // skip on first time
    final protein = Services.pref.getString("ProteinTarget") ?? "false";
    final water = Services.pref.getString("WaterTarget") ?? "false";

    isProteinIntake.value = protein == "true";
    isWaterIntake.value = water == "true";
  }

  Future<void> updateFollowCounts({bool forceRefresh = false}) async {
    try {
      if (childId.value.isEmpty) {
        print("Child ID is empty - skipping follow counts update");
        return;
      }

      final response = await Services.getFollowCounts(childId.value);
      if (response['success'] == true) {
        followersCount.value =
            response['data']['followerscount'] ?? followersCount.value;
        followingCount.value =
            response['data']['myfollowingscount'] ?? followingCount.value;
      } else {
        print("Failed to get follow counts: ${response['message']}");
      }
    } catch (e) {
      print("Error updating follow counts: $e");
      // Consider adding retry logic here
    }
  }

  Future<void> updateFollowCounts1() async {
    try {
      if (childId.value.isEmpty) {
        print("Child ID is empty - skipping follow counts update");
        return;
      }

      final response = await Services.getFollowCounts(childId.value);
      if (response['success'] == true) {
        followersCount.value = response['data']['followerscount'] ?? 0;
        followingCount.value = response['data']['myfollowingscount'] ?? 0;
      } else {
        print("Failed to get follow counts: ${response['message']}");
      }
    } catch (e) {
      print("Error updating follow counts: $e");
      // Consider adding retry logic here
    }
  }

  void addMyFood(Map<String, dynamic> foodItem) {
    int index = myFoods.indexWhere((food) => food['_id'] == foodItem['_id']);

    if (index != -1) {
      myFoods[index] = {
        ...myFoods[index],
        "count": myFoods[index]["count"] + 1
      };
      print(
          "Food count updated for _id: ${foodItem['_id']} to ${myFoods[index]["count"]}");
    } else {
      myFoods.add({...foodItem, "count": 1});
      print("Food added with _id: ${foodItem['_id']} and count: 1");
    }

    myFoods.refresh(); // ✅ Ensure UI updates
  }

  void removeMyFood(String foodId) {
    int index = myFoods.indexWhere((food) => food['_id'] == foodId);

    if (index != -1) {
      if (myFoods[index]["count"] > 1) {
        // ✅ Decrease count properly
        myFoods[index] = {
          ...myFoods[index],
          "count": myFoods[index]["count"] - 1
        };
        print(
            "Food count decreased for _id: $foodId to ${myFoods[index]["count"]}");
      } else {
        // ✅ Remove item only when count is 0
        myFoods.removeAt(index);
        print("Food removed with _id: $foodId");
      }

      myFoods.refresh(); // ✅ Ensure UI updates
    }
  }

  void addMyFoods(List<Map<String, dynamic>> foods) {
    for (var food in foods) {
      int index = myFoods.indexWhere((item) => item["_id"] == food["_id"]);

      if (index != -1) {
        // If food already exists, update the count
        myFoods[index]["count"] = (myFoods[index]["count"] ?? 0) +
            (food["qty"] / _extractQuantity(food["quantity"]));
      } else {
        // If new food, add it with calculated count
        myFoods.add({
          ...food,
          "count": food["qty"] / _extractQuantity(food["quantity"])
        });
      }
    }

    print("Updated Food List: $myFoods");
  }

  void addMyFoodsFromAPI(List<Map<String, dynamic>> foods) {
    for (var food in foods) {
      int index = myFoods.indexWhere((item) => item["_id"] == food["_id"]);

      if (index != -1) {
        // ✅ Update existing food count
        myFoods[index]["count"] = (myFoods[index]["count"] ?? 0) +
            (food["qty"] / _extractQuantity(food["quantity"]));
      } else {
        // ✅ Add new food with calculated count
        myFoods.add({
          ...food,
          "count": food["qty"] / _extractQuantity(food["quantity"])
        });
      }
    }

    myFoods.refresh(); // ✅ UI updates
    print("Updated Food List from API: $myFoods");
  }

  // ✅ Extracts numerical quantity from the 'quantity' string
  double _extractQuantity(String quantity) {
    if (quantity.contains("(")) {
      return double.tryParse(quantity.split("(")[0].trim()) ?? 1.0;
    }
    return double.tryParse(quantity.replaceAll(RegExp(r'\D'), '')) ?? 1.0;
  }

  // ✅ Clear all foods
  void clearMyFoods() {
    myFoods.clear();
    print("All foods cleared.");
  }

  // ✅ Get all foods
  List<Map<String, dynamic>> getMyFoods() {
    return myFoods.toList();
  }

  var username = "".obs;
  var bio = ''.obs;
  var childId = "".obs;
  var name = "".obs;
  var parentId = "".obs;
  var age = 0.obs;
  var gender = "".obs;
  var height = "".obs;
  var weight = "".obs;
  var bmi = "".obs;
  var image = "".obs;
  var waterTarget = 0.obs;
  var isWaterIntake = false.obs;
  var isProteinIntake = false.obs;

  // Update Data
  void updateChild({
    String? newUsername,
    String? newBio,
    String? newChildId,
    String? newParentId,
    String? newName,
    int? newAge,
    String? newGender,
    String? newHeight,
    String? newWeight,
    String? newBmi,
    String? newImage,
    int? newWaterTarget,
    bool? isWaterIntakeTarget,
    bool? isProteinTarget,
  }) {
    if (newUsername != null) username.value = newUsername;
    if (newBio != null) bio.value = newBio;
    if (newChildId != null) childId.value = newChildId;

    if (newName != null) name.value = newName;
    if (newParentId != null) parentId.value = newParentId;
    if (newAge != null) age.value = newAge;
    if (newGender != null) gender.value = newGender;
    if (newHeight != null) height.value = newHeight;
    if (newWeight != null) weight.value = newWeight;
    if (newBmi != null) bmi.value = newBmi;
    if (newImage != null) image.value = newImage;
    if (newWaterTarget != null) waterTarget.value = newWaterTarget;
    if (isWaterIntakeTarget != null) isWaterIntake.value = isWaterIntakeTarget;
    if (isProteinTarget != null) isProteinIntake.value = isProteinTarget;
    // ✅ Keep both observable and prefs in sync
    final waterIntake = isWaterIntakeTarget ?? false;
    final proteinIntake = isProteinTarget ?? false;

    isWaterIntake.value = waterIntake;
    isProteinIntake.value = proteinIntake;

    Services.pref.setString("WaterTarget", waterIntake.toString());
    Services.pref.setString("ProteinTarget", proteinIntake.toString());
  }

  // Clear Data
  void clearChild() {

    username.value = "";
    bio.value ="";
    childId.value = "";
    name.value = "";
    parentId.value = "";
    age.value = 0;
    gender.value = "";
    height.value = "";
    weight.value = "";
    bmi.value = "";
    image.value = "";
    waterTarget.value = 0;
    isWaterIntake.value = false;
    isProteinIntake.value = false;

    // ✅ also reset stored prefs
    Services.pref.setString("ProteinTarget", "false");
    Services.pref.setString("WaterTarget", "false");

  }

  // Function to mark protein intake as true
  void markProteinIntakeAsTrue() {
    isProteinIntake.value = true;
    Services.pref.setString("ProteinTarget", "true");
  }

// Function to mark water intake as true
  void markWaterIntakeAsTrue() {
    isWaterIntake.value = true;
    Services.pref.setString("WaterTarget", "true");
  }

  var parentName = "".obs;
  var parentMobile = "".obs;

  // Update Data
  void updateParent({
    String? newparentName,
    String? newparentMobile,
    String? newparentId,
  }) {
    if (newparentName != null) parentName.value = newparentName;
    if (newparentMobile != null) parentMobile.value = newparentMobile;
    if (newparentId != null) parentId.value = newparentId;
    print("currentParentName,${parentName.value}");
    print("currentParentMobile,${parentMobile.value}");
    print("currentParentId,${parentId.value}");
  }

  // Clear Data
  void clearParent() {
    parentName.value = "";
    parentMobile.value = "";
    parentId.value = "";
  }

  // --- Extra Additions Start Here ---

  // Observable profile-related data
  var profileDetails = <String, dynamic>{}.obs; // Store full profile data
  var followers = <String>[].obs;
  var myFollowings = <String>[].obs;
  var achievements = <Map<String, dynamic>>[].obs;
  var dailyChallenges = <Map<String, dynamic>>[].obs; // Store daily challenges

  var challenges = <Map<String, dynamic>>[].obs;
  var isLoadingChallenges = false.obs;
  Future<void> fetchChallenges(String childId) async {
    if (childId.isEmpty) return;

    try {
      isLoadingChallenges.value = true;
      final data = await Services.getCustomizedChallengesByChildId(childId);
      challenges.assignAll(data); // ✅ updates Obx automatically
    } catch (e) {
      Get.snackbar(snackPosition:SnackPosition.BOTTOM,"Note", "Retry Some Other Time with Good Network: $e");
    } finally {
      isLoadingChallenges.value = false;
    }
  }
  Future<void> updateProfileData({bool forceRefresh = false}) async {
    try {
      final data =
      await Services.getProfile();
      if (data.isNotEmpty) {
        profileDetails.value = data;
        // profileDetails.value = data;
        followers.value = List<String>.from(data["followers"] ?? []);
        myFollowings.value = List<String>.from(data["myfollowings"] ?? []);
        image.value = data["image"] ?? image.value;
        // Sync with existing child data
        bio.value = data['bio'] ?? bio.value;
        username.value = data["username"] ?? username.value;
        name.value = data["name"] ?? name.value;
        age.value = int.tryParse(data["age"]?.toString() ?? "0") ?? age.value;
        gender.value = data["gender"] ?? gender.value;
        height.value = data["height"] ?? height.value;
        weight.value = data["weight"] ?? weight.value;
        followersCount.value =
            profileDetails["followerscount"] ?? followersCount.value;
        followingCount.value =
            profileDetails["myfollowingscount"] ?? followingCount.value;
        bmi.value = data["bmi"] ?? bmi.value;
        waterTarget.value =
            int.tryParse(data["waterInTakeTarget"]?.toString() ?? "0") ??
                waterTarget.value;
        isWaterIntake.value =data["isWaterIntakeTarget"] ?? isWaterIntake.value;
        isProteinIntake.value =data["isProteinTarget"] ?? isProteinIntake.value;
        print("Profile data updated silently: $profileDetails");

        // ✅ Keep both observable and prefs in sync
        final waterIntake = data["isWaterIntakeTarget"] ?? false;
        final proteinIntake = data["isProteinTarget"] ?? false;

        isWaterIntake.value = waterIntake;
        isProteinIntake.value = proteinIntake;

        Services.pref.setString("WaterTarget", waterIntake.toString());
        Services.pref.setString("ProteinTarget", proteinIntake.toString());
      }
    } catch (e) {
      print("Error updating profile data: $e");
    }
  }

  // Clear profile data
  void clearAll() {
    myFoods.clear();
    clearChild();
    clearParent();
    clearProfileData();
    // ✅ also reset stored prefs
    Services.pref.setString("ProteinTarget", "false");
    Services.pref.setString("WaterTarget", "false");
  }

  void clearProfileData() {
    profileDetails.clear();
    followers.clear();
    myFollowings.clear();
    achievements.clear();
    dailyChallenges.clear();
    // ✅ also reset stored prefs
    Services.pref.setString("ProteinTarget", "false");
    Services.pref.setString("WaterTarget", "false");
    print("All profile data cleared.");
  }
// --- Extra Additions End Here ---
}


// import 'package:get/get.dart';
//
// import '../Services/Services.dart';
//
// // Existing FoodController code remains unchanged...
//
// class FoodController extends GetxController {
//   // Observable list for my foods
//   var myFoods = <Map<String, dynamic>>[].obs;
// // var isWaterTargetSet =false.obs;
//   var followersCount = 0.obs;
//   var followingCount = 0.obs;
//   // var lastFollowUpdate = DateTime(1970).obs;
//
//   // final Map<String, Map<String, dynamic>> _profileCache = {};
//   // DateTime? _lastFullProfileUpdate;
//
//   // Optimized follow counts update
//   // In FoodController.dart
//
//
//   Future<void> updateFollowCounts({bool forceRefresh = false}) async {
//     try {
//       if (childId.value.isEmpty) {
//         print("Child ID is empty - skipping follow counts update");
//         return;
//       }
//
//       final response = await Services.getFollowCounts(childId.value);
//       if (response['success'] == true) {
//         followersCount.value =
//             response['data']['followerscount'] ?? followersCount.value;
//         followingCount.value =
//             response['data']['myfollowingscount'] ?? followingCount.value;
//       } else {
//         print("Failed to get follow counts: ${response['message']}");
//       }
//     } catch (e) {
//       print("Error updating follow counts: $e");
//       // Consider adding retry logic here
//     }
//   }
//
//   Future<void> updateFollowCounts1() async {
//     try {
//       if (childId.value.isEmpty) {
//         print("Child ID is empty - skipping follow counts update");
//         return;
//       }
//
//       final response = await Services.getFollowCounts(childId.value);
//       if (response['success'] == true) {
//         followersCount.value = response['data']['followerscount'] ?? 0;
//         followingCount.value = response['data']['myfollowingscount'] ?? 0;
//       } else {
//         print("Failed to get follow counts: ${response['message']}");
//       }
//     } catch (e) {
//       print("Error updating follow counts: $e");
//       // Consider adding retry logic here
//     }
//   }
//
//   void addMyFood(Map<String, dynamic> foodItem) {
//     int index = myFoods.indexWhere((food) => food['_id'] == foodItem['_id']);
//
//     if (index != -1) {
//       myFoods[index] = {
//         ...myFoods[index],
//         "count": myFoods[index]["count"] + 1
//       };
//       print(
//           "Food count updated for _id: ${foodItem['_id']} to ${myFoods[index]["count"]}");
//     } else {
//       myFoods.add({...foodItem, "count": 1});
//       print("Food added with _id: ${foodItem['_id']} and count: 1");
//     }
//
//     myFoods.refresh(); // ✅ Ensure UI updates
//   }
//
//   void removeMyFood(String foodId) {
//     int index = myFoods.indexWhere((food) => food['_id'] == foodId);
//
//     if (index != -1) {
//       if (myFoods[index]["count"] > 1) {
//         // ✅ Decrease count properly
//         myFoods[index] = {
//           ...myFoods[index],
//           "count": myFoods[index]["count"] - 1
//         };
//         print(
//             "Food count decreased for _id: $foodId to ${myFoods[index]["count"]}");
//       } else {
//         // ✅ Remove item only when count is 0
//         myFoods.removeAt(index);
//         print("Food removed with _id: $foodId");
//       }
//
//       myFoods.refresh(); // ✅ Ensure UI updates
//     }
//   }
//
//   void addMyFoods(List<Map<String, dynamic>> foods) {
//     for (var food in foods) {
//       int index = myFoods.indexWhere((item) => item["_id"] == food["_id"]);
//
//       if (index != -1) {
//         // If food already exists, update the count
//         myFoods[index]["count"] = (myFoods[index]["count"] ?? 0) +
//             (food["qty"] / _extractQuantity(food["quantity"]));
//       } else {
//         // If new food, add it with calculated count
//         myFoods.add({
//           ...food,
//           "count": food["qty"] / _extractQuantity(food["quantity"])
//         });
//       }
//     }
//
//     print("Updated Food List: $myFoods");
//   }
//
//   void addMyFoodsFromAPI(List<Map<String, dynamic>> foods) {
//     for (var food in foods) {
//       int index = myFoods.indexWhere((item) => item["_id"] == food["_id"]);
//
//       if (index != -1) {
//         // ✅ Update existing food count
//         myFoods[index]["count"] = (myFoods[index]["count"] ?? 0) +
//             (food["qty"] / _extractQuantity(food["quantity"]));
//       } else {
//         // ✅ Add new food with calculated count
//         myFoods.add({
//           ...food,
//           "count": food["qty"] / _extractQuantity(food["quantity"])
//         });
//       }
//     }
//
//     myFoods.refresh(); // ✅ UI updates
//     print("Updated Food List from API: $myFoods");
//   }
//
//   // ✅ Extracts numerical quantity from the 'quantity' string
//   double _extractQuantity(String quantity) {
//     if (quantity.contains("(")) {
//       return double.tryParse(quantity.split("(")[0].trim()) ?? 1.0;
//     }
//     return double.tryParse(quantity.replaceAll(RegExp(r'\D'), '')) ?? 1.0;
//   }
//
//   // ✅ Clear all foods
//   void clearMyFoods() {
//     myFoods.clear();
//     print("All foods cleared.");
//   }
//
//   // ✅ Get all foods
//   List<Map<String, dynamic>> getMyFoods() {
//     return myFoods.toList();
//   }
//
//   var username = "".obs;
//   var bio = ''.obs;
//   var childId = "".obs;
//   var name = "".obs;
//   var parentId = "".obs;
//   var age = 0.obs;
//   var gender = "".obs;
//   var height = "".obs;
//   var weight = "".obs;
//   var bmi = "".obs;
//   var image = "".obs;
//   var waterTarget = 0.obs;
//   var isWaterIntake = false.obs;
//   var isProteinIntake = false.obs;
//
//   // Update Data
//   void updateChild({
//     String? newUsername,
//     String? newBio,
//     String? newChildId,
//     String? newParentId,
//     String? newName,
//     int? newAge,
//     String? newGender,
//     String? newHeight,
//     String? newWeight,
//     String? newBmi,
//     String? newImage,
//     int? newWaterTarget,
//     bool? isWaterIntakeTarget,
//     bool? isProteinTarget,
//
//   }) {
//     if (newUsername != null) username.value = newUsername;
//     if (newBio != null) bio.value = newBio;
//     if (newChildId != null) childId.value = newChildId;
//
//     if (newName != null) name.value = newName;
//     if (newParentId != null) parentId.value = newParentId;
//     if (newAge != null) age.value = newAge;
//     if (newGender != null) gender.value = newGender;
//     if (newHeight != null) height.value = newHeight;
//     if (newWeight != null) weight.value = newWeight;
//     if (newBmi != null) bmi.value = newBmi;
//     if (newImage != null) image.value = newImage;
//     if (newWaterTarget != null) waterTarget.value = newWaterTarget;
//     if (isWaterIntakeTarget != null) isWaterIntake.value = isWaterIntakeTarget;
//     if (isProteinTarget != null) isProteinIntake.value = isProteinTarget;
//   }
//
//   // Clear Data
//   void clearChild() {
//
//     username.value = "";
//     bio.value ="";
//     childId.value = "";
//     name.value = "";
//     parentId.value = "";
//     age.value = 0;
//     gender.value = "";
//     height.value = "";
//     weight.value = "";
//     bmi.value = "";
//     image.value = "";
//     waterTarget.value = 0;
//     isWaterIntake.value = false;
//     isProteinIntake.value = false;
//   }
//
//   // Function to mark protein intake as true
//   void markProteinIntakeAsTrue() {
//     isProteinIntake.value = true;
//   }
//
// // Function to mark water intake as true
//   void markWaterIntakeAsTrue() {
//     isWaterIntake.value = true;
//   }
//
//   var parentName = "".obs;
//   var parentMobile = "".obs;
//
//   // Update Data
//   void updateParent({
//     String? newparentName,
//     String? newparentMobile,
//     String? newparentId,
//   }) {
//     if (newparentName != null) parentName.value = newparentName;
//     if (newparentMobile != null) parentMobile.value = newparentMobile;
//     if (newparentId != null) parentId.value = newparentId;
//     print("currentParentName,${parentName.value}");
//     print("currentParentMobile,${parentMobile.value}");
//     print("currentParentId,${parentId.value}");
//   }
//
//   // Clear Data
//   void clearParent() {
//     parentName.value = "";
//     parentMobile.value = "";
//     parentId.value = "";
//   }
//
//   // --- Extra Additions Start Here ---
//
//   // Observable profile-related data
//   var profileDetails = <String, dynamic>{}.obs; // Store full profile data
//   var followers = <String>[].obs;
//   var myFollowings = <String>[].obs;
//   var achievements = <Map<String, dynamic>>[].obs;
//   var dailyChallenges = <Map<String, dynamic>>[].obs; // Store daily challenges
//
//   var challenges = <Map<String, dynamic>>[].obs;
//   var isLoadingChallenges = false.obs;
//   Future<void> fetchChallenges(String childId) async {
//     if (childId.isEmpty) return;
//
//     try {
//       isLoadingChallenges.value = true;
//       final data = await Services.getCustomizedChallengesByChildId(childId);
//       challenges.assignAll(data); // ✅ updates Obx automatically
//     } catch (e) {
//       Get.snackbar(snackPosition:SnackPosition.BOTTOM,"Note", "Retry Some Other Time with Good Network: $e");
//     } finally {
//       isLoadingChallenges.value = false;
//     }
//   }
//   Future<void> updateProfileData({bool forceRefresh = false}) async {
//     try {
//       final data =
//       await Services.getProfile();
//       if (data.isNotEmpty) {
//         profileDetails.value = data;
//         // profileDetails.value = data;
//         followers.value = List<String>.from(data["followers"] ?? []);
//         myFollowings.value = List<String>.from(data["myfollowings"] ?? []);
//         image.value = data["image"] ?? image.value;
//         // Sync with existing child data
//         bio.value = data['bio'] ?? bio.value;
//         username.value = data["username"] ?? username.value;
//         name.value = data["name"] ?? name.value;
//         age.value = int.tryParse(data["age"]?.toString() ?? "0") ?? age.value;
//         gender.value = data["gender"] ?? gender.value;
//         height.value = data["height"] ?? height.value;
//         weight.value = data["weight"] ?? weight.value;
//         followersCount.value =
//             profileDetails["followerscount"] ?? followersCount.value;
//         followingCount.value =
//             profileDetails["myfollowingscount"] ?? followingCount.value;
//         bmi.value = data["bmi"] ?? bmi.value;
//         waterTarget.value =
//             int.tryParse(data["waterInTakeTarget"]?.toString() ?? "0") ??
//                 waterTarget.value;
//         isWaterIntake.value =data["isWaterIntakeTarget"] ?? isWaterIntake.value;
//         isProteinIntake.value =data["isProteinTarget"] ?? isProteinIntake.value;
//         print("Profile data updated silently: $profileDetails");
//       }
//     } catch (e) {
//       print("Error updating profile data: $e");
//     }
//   }
//
//   // Clear profile data
//   void clearAll() {
//     myFoods.clear();
//     clearChild();
//     clearParent();
//     clearProfileData();
//   }
//
//   void clearProfileData() {
//     profileDetails.clear();
//     followers.clear();
//     myFollowings.clear();
//     achievements.clear();
//     dailyChallenges.clear();
//     print("All profile data cleared.");
//   }
// // --- Extra Additions End Here ---
// }
//
