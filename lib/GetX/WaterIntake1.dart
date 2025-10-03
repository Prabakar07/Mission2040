import 'dart:ffi';

import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:get/get_state_manager/src/simple/get_controllers.dart';

import '../Services/Services.dart';
import 'GetXController.dart';

class WaterIntakeController extends GetxController {

  var waterLevel = 0.0.obs;
  // Update Data
  void changeWaterLevel({
    Double? newWaterLevel,
  }) {
    if (newWaterLevel != null) waterLevel.value = newWaterLevel as double;
    print("currentWaterLevel,${waterLevel.value}");
  }

  // Clear Data
  void clearWaterLevel() {
    waterLevel.value =  0.0;
    print("cleared,${waterLevel.value}");
  }

  final FoodController foodController = Get.put(FoodController());
  // var waterLevel = 0.0.obs;
  var localIntakeAmount = 0.obs;
  var apiIntakeAmount = 0.obs;
  var remainingIntake = 0.obs;
  var lastAddedAmount = 0.obs;
  RxInt get dailyTarget => foodController.waterTarget;
  void addWater(int ml) {
    lastAddedAmount.value = ml;
    localIntakeAmount.value += ml;
    waterLevel.value = localIntakeAmount.value / dailyTarget.value;
    if (waterLevel.value > 1.0) {
      waterLevel.value = 1.0;
    }
    remainingIntake.value = dailyTarget.value - localIntakeAmount.value;
    if (remainingIntake.value < 0) remainingIntake.value = 0;
    print("Water added: $ml ml | Total: ${localIntakeAmount.value} ml | Target: ${dailyTarget.value} ml");
  }
  void updateFromApiResponse(int consumed, int remaining, {int? dailyTarget}) {
    apiIntakeAmount.value = consumed;
    localIntakeAmount.value = consumed;

    // Update daily target if provided
    if (dailyTarget != null) {
      foodController.waterTarget.value = dailyTarget;
    }

    waterLevel.value = consumed / foodController.waterTarget.value;
    if (waterLevel.value > 1.0) waterLevel.value = 1.0;
    remainingIntake.value = (remaining == 0)
        ? (foodController.waterTarget.value- consumed)
        : remaining;
    print("Synced from API | Consumed: $consumed ml | Remaining: ${remainingIntake.value} ml | Target: ${foodController.waterTarget.value} ml");
  }
  void updateWaterLevel(double newLevel) {
    waterLevel.value = newLevel.clamp(0.0, 1.0);
    localIntakeAmount.value = (waterLevel.value * dailyTarget.value).round();
    remainingIntake.value = dailyTarget.value - localIntakeAmount.value;
    if (remainingIntake.value < 0) remainingIntake.value = 0;
    print("Water level manually updated to ${waterLevel.value * 100}%");
  }
  void clearWaterData() {
    waterLevel.value = 0.0;
    localIntakeAmount.value = 0;
    apiIntakeAmount.value = 0;
    remainingIntake.value = dailyTarget.value;
    lastAddedAmount.value = 0;
    print("Water intake data cleared.");
  }
  // Future<void> updateWaterTarget(int newTarget) async {
  //   try {
  //     final response = await Services.changeWaterIntake(
  //       childId: foodController.childId.value,
  //       waterintake: newTarget,
  //     );
  //     if (response['success'] == true) {
  //       foodController.waterTarget.value = newTarget;
  //       waterLevel.value = apiIntakeAmount.value / newTarget;
  //       remainingIntake.value = newTarget - apiIntakeAmount.value;
  //       update();
  //       print('✅ Water target updated to $newTarget ml');
  //     } else {
  //       throw Exception('Failed to update target: ${response['message']}');
  //     }
  //   } catch (e) {
  //     print('❌ Error updating water target: $e');
  //     rethrow;
  //   }
  // }
  Future<void> updateWaterTarget(int newTarget) async {
    // ✅ Step 1: Update UI instantly
    foodController.waterTarget.value = newTarget;
    waterLevel.value = apiIntakeAmount.value / newTarget;
    remainingIntake.value = newTarget - apiIntakeAmount.value;
    update(); // trigger GetX update for UI
    print('⏳ Updating water target locally to $newTarget ml...');

    // ✅ Step 2: Call API after UI refresh
    Future.microtask(() async {
      try {
        final response = await Services.changeWaterIntake(
          childId: foodController.childId.value,
          waterintake: newTarget,
        );

        if (response['success'] == true) {
          print('✅ Water target synced with API: $newTarget ml');
        } else {
          print('⚠️ API rejected target change: ${response['message']}');
          // Optional rollback
          // You could restore old target if needed
        }
      } catch (e) {
        print('❌ Error syncing target with API: $e');
        // Optional rollback to old target here too
      }
    });
  }

  String get progressText => "${localIntakeAmount.value} / ${dailyTarget.value} ml";
}


