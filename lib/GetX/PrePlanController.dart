import 'package:get/get.dart';

class PlanController extends GetxController {
  // Observable list for my foods
  var myFoods = <Map<String, dynamic>>[].obs;

  void addMyFood(Map<String, dynamic> foodItem) {
    int index = myFoods.indexWhere((food) => food['_id'] == foodItem['_id']);

    if (index != -1) {
      myFoods[index] = {
        ...myFoods[index],
        "count": myFoods[index]["count"] + 1
      };
      print("Food count updated for _id: ${foodItem['_id']} to ${myFoods[index]["count"]}");
      print("Food : ${foodItem} to ${myFoods[index]}");
    } else {
      myFoods.add({
        ...foodItem,
        "count": 1
      });
      print("Food added with _id: ${foodItem['_id']} and count: 1");
      print("Food : ${foodItem} to ${foodItem.toString()}");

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
        print("Food count decreased for _id: $foodId to ${myFoods[index]["count"]}");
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
        myFoods[index]["count"] =
            (myFoods[index]["count"] ?? 0)
                +
                (food["qty"] / _extractQuantity(food["quantity"]));
      }

      else {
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
        myFoods[index]["count"] =
            (myFoods[index]["count"] ?? 0)
                +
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

  var childId = "".obs;
  var name = "".obs;
  var age = 0.obs;
  var gender = "".obs;
  var height = "".obs;
  var weight = "".obs;
  var bmi = "".obs;
  var image = "".obs;
  var isWaterIntake = false.obs;
  var isProteinIntake = false.obs;


  // Update Data
  void updateChild({
    String? newChildId,
    String? newName,
    int? newAge,
    String? newGender,
    String? newHeight,
    String? newWeight,
    String? newBmi,
    String? newImage,
    bool? isWaterIntakeTarget,
    bool? isProteinTarget,
  }) {
    if (newChildId != null) childId.value = newChildId;
    if (newName != null) name.value = newName;
    if (newAge != null) age.value = newAge;
    if (newGender != null) gender.value = newGender;
    if (newHeight != null) height.value = newHeight;
    if (newWeight != null) weight.value = newWeight;
    if (newBmi != null) bmi.value = newBmi;
    if (newImage != null) image.value = newImage;
    if (isWaterIntakeTarget != null) isWaterIntake.value = isWaterIntakeTarget;
    if (isProteinTarget != null) isProteinIntake.value = isProteinTarget;
  }

  // Clear Data
  void clearChild() {
    childId.value = "";
    name.value = "";
    age.value = 0;
    gender.value = "";
    height.value = "";
    weight.value = "";
    bmi.value = "";
    image.value = "";
    isWaterIntake.value = false;
    isProteinIntake.value = false;
  }
  void markProteinIntakeAsTrue() {
    isProteinIntake.value = true;
  }

// Function to mark water intake as true
  void markWaterIntakeAsTrue() {
    isWaterIntake.value = true;
  }

  var parentId = "".obs;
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
  }


}