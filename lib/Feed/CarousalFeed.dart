import 'package:dietplanner/Challenges/Intro/CyclingIntro.dart';
import 'package:dietplanner/Challenges/Intro/Introduction.dart';
import 'package:dietplanner/Challenges/Intro/PlankIntro.dart';
import 'package:dietplanner/Challenges/Intro/PullUpIntro.dart';
import 'package:dietplanner/Challenges/Intro/RunningIntro.dart';
import 'package:dietplanner/Challenges/Intro/SkippingIntro.dart';
import 'package:dietplanner/Challenges/Intro/SquatIntro.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:intl/intl.dart';
import 'package:liquid_progress_indicator_v2/liquid_progress_indicator.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

import '../FoodRelatedScreens/ProteinPage.dart';
import '../GetX/GetXController.dart';
import '../GetX/WaterIntake1.dart';
import '../ProteinDetailedScreen.dart';
import '../Screens/WaterIntake.dart';
import '../Services/Services.dart';

class WeeklySnapshotCarousel extends StatefulWidget {
  final List<Map<String, dynamic>> statsData;

  const WeeklySnapshotCarousel({super.key, required this.statsData});

  @override
  _WeeklySnapshotCarouselState createState() => _WeeklySnapshotCarouselState();
}

class _WeeklySnapshotCarouselState extends State<WeeklySnapshotCarousel> {
  final PageController statsController = PageController();
  int statsCurrentIndex = 0;

  final WaterIntakeController _controller = Get.find();
  bool isLoadingWater = false; // Added for water intake skeleton
  bool isLoadingNutrients = true; // Added for nutrient section skeleton
  final FoodController foodController = Get.put(FoodController());
  var waterLevel = 0.0.obs;
  var apiIntakeAmount = 0.obs;
  RxInt get dailyTarget => foodController.waterTarget;
  List<Map<String, dynamic>> _waterHistory = [];
  Map<String, double> nutrientProgress = {
    "Protein": 0.0,
    "Fat": 0.0,
    "Fiber": 0.0,
    "Carbohydrates": 0.0,
  };
  Map<String, double> minValues = {
    "protein": 0.0,
    "fat": 0.0,
    "fiber": 0.0,
    "carbs": 0.0,
  };
  var currentDate = "";
  var currentChild = "";
  var _type = "";
  List<Map<String, dynamic>> foodList = [];
  late Future<List<dynamic>> _future;
  DateTime? selectedDate = DateTime.now();
  Map<String, List<Map<String, dynamic>>> nutrientFoodItems = {};
  Map<String, List<Map<String, dynamic>>> selectedItems = {};
  List levelsList = [];

  late Future<List<Map<String, dynamic>>> weekFuture1;
  List week1 = [];
  bool isWeekDropdownExpanded1 = false;
  DateTime? selectedDate1 = DateTime.now();
  final FoodController childController = Get.find();

  @override
  void initState() {
    super.initState();
    weekFuture1 = fetchProteinWeekReport();
    currentChild = childController.childId.value;

    setState(() {
      fetchWaterIntakeStatsHome();
    });
    _future = getLevelsByBMI();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      fetchDateReport();
    });
  }

  @override
  void dispose() {
    statsController.dispose();
    super.dispose();
  }

  String _getDisplayValue(dynamic value, [String unit = '']) {
    if (value == null || value == '') {
      return '0$unit';
    }
    return '$value$unit';
  }

  String _formatTime(String? seconds) {
    if (seconds == null || seconds.isEmpty) return 'Unknown';
    final int? totalSeconds = int.tryParse(seconds);
    if (totalSeconds == null) return 'Unknown';
    final minutes = totalSeconds ~/ 60;
    final remainingSeconds = totalSeconds % 60;
    return minutes > 0
        ? '${minutes}m ${remainingSeconds}s'
        : '${remainingSeconds}s';
  }

  double parseMinValue(dynamic value) {
    if (value == null) return 1.0;

    try {
      if (value is num) {
        return value.toDouble();
      } else if (value is String) {
        // Remove any annotation in parentheses
        final clean = value.split('(').first.trim();

        // Handle range like "65-85"
        if (clean.contains('-')) {
          final parts = clean.split('-');
          return double.tryParse(parts[0].trim()) ?? 1.0;
        }

        return double.tryParse(clean) ?? 1.0;
      } else {
        return 1.0;
      }
    } catch (e) {
      print("parseMinValue error for $value: $e");
      return 1.0;
    }
  }

  Future<List> getLevelsByBMI() async {
    final FoodController childController = Get.find();

    print("Entering into levels of BMI");
    int age = childController.age.value;
    String gender = childController.gender.value;
    String bmi = childController.bmi.value;
    levelsList.clear();

    try {
      var data = await Services.getLevelsByBMI1(age, gender, bmi,currentChild);

      if (data.isNotEmpty) {
        setState(() {
          minValues["protein"] = parseMinValue(data[0]["Protein"]);
          minValues["fat"] = parseMinValue(data[0]["Fat"]);
          minValues["fiber"] = parseMinValue(data[0]["Fiber"]);
          minValues["carbs"] = parseMinValue(data[0]["Carbohydrates"]);
        });
      }

      return data;
    } catch (e) {
      print("Error fetching BMI levels: $e");
      await Future.delayed(Duration(seconds: 2));
      print("Retrying getLevelsByBMI...");
      return await getLevelsByBMI();
    }
  }

  double _calculateOverallProgress() {
    return double.tryParse((nutrientProgress["protein"] != null
        ? (nutrientProgress["protein"]! < 0.99
        ? nutrientProgress["protein"]! * 0.33
        : 0.33)
        : 0)
        .toStringAsFixed(2))! +
        double.tryParse((nutrientProgress["carbs"] != null
            ? (nutrientProgress["carbs"]! < 0.99
            ? nutrientProgress["carbs"]! * 0.17
            : 0.17)
            : 0)
            .toStringAsFixed(2))! +
        double.tryParse(
            (nutrientProgress["fiber"] != null ? (nutrientProgress["fiber"]! < 0.99 ? nutrientProgress["fiber"]! * 0.33 : 0.33) : 0)
                .toStringAsFixed(2))! +
        double.tryParse((nutrientProgress["fat"] != null
            ? (nutrientProgress["fat"]! < 0.99 ? nutrientProgress["fat"]! * 0.17 : 0.17)
            : 0)
            .toStringAsFixed(2))!;
  }

  Future<void> fetchDateReport() async {
    setState(() {
      isLoadingNutrients = true;
    });
    try {
      final FoodController childController = Get.find();
      currentDate = DateFormat('yyyy-MM-dd').format(selectedDate!);
      currentChild = childController.childId.value;

      print("📅 Current Date: $currentDate");
      print("👶 Current Child ID: $currentChild");

      List<Map<String, dynamic>> response =
      await Services.getDateWiseReport(currentChild, currentDate);

      if (response.isNotEmpty) {
        childController.clearMyFoods();
        print("🟢 API Data Found: ${response}");

        List<Map<String, dynamic>> foodItems =
        List<Map<String, dynamic>>.from(response[0]["food"]);

        setState(() {
          minValues = {
            "protein": double.tryParse(
                response[0]["protein"]["required"].toString()) ??
                0.0,
            "fiber":
            double.tryParse(response[0]["fiber"]["required"].toString()) ??
                0.0,
            "carbs":
            double.tryParse(response[0]["carbs"]["required"].toString()) ??
                0.0,
            "fat": double.tryParse(response[0]["fat"]["required"].toString()) ??
                0.0,
          };

          nutrientProgress = {
            "protein": ((response.isNotEmpty &&
                response[0]["protein"]?["achieved"] != null)
                ? double.tryParse(
                response[0]["protein"]["achieved"].toString())
                ?.toInt() ??
                0
                : 0) /
                (double.tryParse(response[0]["protein"]["required"].toString())
                    ?.toInt() ??
                    1),
            "fiber": ((response.isNotEmpty &&
                response[0]["fiber"]?["achieved"] != null)
                ? double.tryParse(
                response[0]["fiber"]["achieved"].toString())
                ?.toInt() ??
                0
                : 0) /
                (double.tryParse(response[0]["fiber"]["required"].toString())
                    ?.toInt() ??
                    1),
            "carbs": ((response.isNotEmpty &&
                response[0]["carbs"]?["achieved"] != null)
                ? double.tryParse(
                response[0]["carbs"]["achieved"].toString())
                ?.toInt() ??
                0
                : 0) /
                (double.tryParse(response[0]["carbs"]["required"].toString())
                    ?.toInt() ??
                    1),
            "fat": ((response.isNotEmpty &&
                response[0]["fat"]?["achieved"] != null)
                ? double.tryParse(response[0]["fat"]["achieved"].toString())
                ?.toInt() ??
                0
                : 0) /
                (double.tryParse(response[0]["fat"]["required"].toString())
                    ?.toInt() ??
                    1),
          };

          print("nutrientProgress: $nutrientProgress");

          childController.addMyFoodsFromAPI(foodItems);
          foodList = foodItems;
        });

        List<String> nutrientTypes = ["protein", "fiber", "carbs", "fat"];

        for (var nutrient in nutrientTypes) {
          if (!selectedItems.containsKey(nutrient)) {
            selectedItems[nutrient] = [];
          }
        }

        for (var foodItem in foodItems) {
          String nutrient = foodItem["nutrient"];

          if (!selectedItems.containsKey(nutrient)) {
            selectedItems[nutrient] = [];
          }

          int index = selectedItems[nutrient]!
              .indexWhere((item) => item["_id"] == foodItem["_id"]);

          if (index != -1) {
            selectedItems[nutrient]![index]["count"] =
                (selectedItems[nutrient]![index]["count"] ?? 0) + 1;
          } else {
            selectedItems[nutrient]!.add({...foodItem, "count": 1});
          }
        }
        _updateProgress();
        _calculateOverallProgress();
      } else {
        print("🟠 API returned an empty data list");
      }
    } catch (e) {
      print("❌ Error fetching food data: $e");
    } finally {
      setState(() {
        isLoadingNutrients = false;
      });
    }
  }

  Future<List<Map<String, dynamic>>> fetchProteinWeekReport() async {
    try {
      final FoodController childController = Get.find();
      DateTime now = DateTime.now();
      currentChild = childController.childId.value;

      DateTime startOfWeek = now.subtract(Duration(days: now.weekday - 1));
      DateTime endOfWeek = startOfWeek.add(Duration(days: 6));

      String formattedStart = DateFormat('yyyy-MM-dd').format(startOfWeek);
      String formattedEnd = DateFormat('yyyy-MM-dd').format(endOfWeek);

      print("📅 Current Week: $formattedStart to $formattedEnd");

      List<Map<String, dynamic>> response = await Services.getWeekWiseReport(
          currentChild, formattedStart, formattedEnd);

      if (response.isNotEmpty) {
        print("🟢 API Data Found: $response");
        return response;
      } else {
        print("🟠 API returned an empty data list");
        return [];
      }
    } catch (e) {
      print("❌ Error fetching food data: $e");
      return [];
    }
  }

  bool isSameDate(DateTime? a, DateTime b) {
    if (a == null) return false;
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  void _updateProgress() {
    final FoodController controller = Get.put(FoodController());
    setState(() {
      print("inside Update progress");
      print(controller.myFoods);

      for (var nutrient in ["protein", "fat", "fiber", "carbs"]) {
        double totalAmount = controller.myFoods.fold(0.0, (sum, item) {
          double nutrientAmount =
              double.tryParse(item["${nutrient}Amount"].toString()) ?? 0.0;
          int count = (item["count"] as num?)?.toInt() ?? 1;
          return sum + (nutrientAmount * count);
        });

        double minValue =
        (minValues[nutrient] ?? 1.0).clamp(1.0, double.infinity);
        nutrientProgress[nutrient] =
        (totalAmount / minValue).isFinite ? totalAmount / minValue : 0.0;
      }
    });
  }

  Future<void> fetchWaterIntakeStatsHome() async {
    try {
      final result = await Services.getWaterIntakeByDate(
        childId: foodController.childId.value,
      );
      final consumed = result['TotalInTake'] ?? 0;
      final remaining = result['NeedToAchieve'] ?? 0;
      final isCompleted = result['isCompleted'] ?? false;
      _waterHistory =
      List<Map<String, dynamic>>.from(result['waterIntake'] ?? []);

      print("🚰 Consumed in init: $consumed ml");
      print("💧 Remaining in init: $remaining ml");
      _controller.updateFromApiResponse(consumed, remaining);
      setState(() {
        isLoadingWater = false;
      });
    } catch (e) {
      print("❌ Failed to load initial water intake: $e");

    }
  }

  Widget _actionButtonWater(IconData icon, String imagePath, String label) {
    final intake =  _controller.apiIntakeAmount.value;
    final target = _controller.dailyTarget.value;
    final progress =
    (target == 0 || target.isNaN) ? 0.0 : (intake / target).clamp(0.0, 1.0);

    return Container(
      height: 195,
      padding: EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 90,
            height: 90,
            child: LiquidCircularProgressIndicator(
              value: progress,
              valueColor: AlwaysStoppedAnimation(Colors.lightBlueAccent),
              backgroundColor: Theme.of(context).cardColor,
              borderColor: Theme.of(context).primaryColor.withOpacity(0.2),
              borderWidth: 2.0,
              direction: Axis.vertical,
              center: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(height: 20),
                  Icon(icon, color: Theme.of(context).primaryColor, size: 24),
                  Text(
                    "${(intake / 1000).toStringAsFixed(1)} L",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).primaryColor,
                      fontSize: 17,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 12),
          RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).primaryColor,
                fontSize: 15,
              ),
              children: [
                TextSpan(
                   text: "${(intake / 1000).toStringAsFixed(1)} / ${(target / 1000).toStringAsFixed(1)} L",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).primaryColor,
                      fontSize: 16,
                    )),

              ],
            ),
          ),
          SizedBox(height: 2),
          Stack(
            alignment: Alignment.center,
            children: [
              Center(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: Theme.of(context).primaryColor,
                    fontSize: 18,
                  ),
                ),
              ),
              Positioned(
                right: 0,
                child: Icon(
                  Icons.chevron_right,
                  size: 30,
                  color: Theme.of(context).primaryColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> getRearrangedDays1(List<Map<String, dynamic>> weekData) {
    DateTime now = DateTime.now();

    // Generate today and 6 days before it (today first)
    List<DateTime> weekDates = List.generate(7, (index) {
      return now.subtract(Duration(days: 6 - index)); // 0 to 6
    });

    // Map percentages from weekData using full date keys
    Map<String, double> dayWisePercent = {};
    for (var entry in weekData) {
      DateTime date = DateTime.parse(entry["date"]);
      String key =
      DateFormat('yyyy-MM-dd').format(date); // Use full date as key
      if (entry.containsKey('protein')) {
        final protein = entry['protein'];
        double achieved =
            double.tryParse(protein["achieved"]?.toString() ?? "0") ?? 0;
        double required =
            double.tryParse(protein["required"]?.toString() ?? "1") ?? 1;
        double percent = required > 0 ? (achieved / required) * 100 : 0;
        dayWisePercent[key] = percent.clamp(0, 100);
      }
    }

    return List.generate(7, (index) {
      DateTime date = weekDates[index];
      String day = DateFormat('EEE').format(date);
      String dateKey = DateFormat('yyyy-MM-dd').format(date);

      bool isSelected = selectedDate1 != null &&
          date.year == selectedDate1!.year &&
          date.month == selectedDate1!.month &&
          date.day == selectedDate1!.day;
      bool isToday = date.year == now.year &&
          date.month == now.month &&
          date.day == now.day;

      double? percent = dayWisePercent[dateKey];

      return GestureDetector(
        onTap: () {
          setState(() {
            selectedDate1 = date;
          });
          Get.to(() => ProteinDetailedPage(
            selectedDate: date,
          ));
        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 10.0),
              child: Container(
                height: 50,
                width: MediaQuery.of(context).size.width * 0.11,
                padding: EdgeInsets.all(2),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: isSelected
                      ? Colors.green.shade400
                      : isToday
                      ? Colors.blue
                      : Theme.of(context).primaryColor.withOpacity(0.2),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      day,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).primaryColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 5),
            Padding(
              padding: const EdgeInsets.only(right: 10.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    percent != null
                        ? "${percent.toStringAsFixed(1)}%"
                        : " 0 % ",
                    style: TextStyle(
                      color: Colors.green.shade400,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _quickActions() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 14.0, vertical: 0.0),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 5, right: 5),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: () {
                    setState(() {
                      isWeekDropdownExpanded1 = !isWeekDropdownExpanded1;
                    });
                  },
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 0, vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Icon(
                          isWeekDropdownExpanded1
                              ? Icons.history_toggle_off
                              : Icons.history_rounded,
                          color: Colors.green,
                        ),
                        SizedBox(
                          width: 5,
                        ),
                        Text(
                          isSameDate(selectedDate1, DateTime.now())
                              ? 'Protein Chart'
                              : DateFormat('EEE, MMM d')
                              .format(selectedDate1 ?? DateTime.now()),
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context).primaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (isWeekDropdownExpanded1) ...[
                  FutureBuilder<List<Map<String, dynamic>>>(
                    future: weekFuture1,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return Skeletonizer(
                          enabled: true,
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: List.generate(
                                7,
                                    (index) => Padding(
                                  padding: const EdgeInsets.only(right: 10.0),
                                  child: Container(
                                    height: 70,
                                    width: 80,
                                    padding: EdgeInsets.all(2),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(5),
                                      color: Theme.of(context)
                                          .primaryColor
                                          .withOpacity(0.2),
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                      MainAxisAlignment.center,
                                      crossAxisAlignment:
                                      CrossAxisAlignment.center,
                                      children: [
                                        Text(
                                          "Mon",
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color:
                                            Theme.of(context).primaryColor,
                                          ),
                                        ),
                                        SizedBox(height: 1),
                                        Text(
                                          "-",
                                          style: TextStyle(
                                            color:
                                            Theme.of(context).primaryColor,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }
                      if (snapshot.hasError) {
                        return Center(child: Text("Error loading data"));
                      }

                      List<Map<String, dynamic>> weekData1 =
                          snapshot.data ?? [];

                      return SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: getRearrangedDays1(weekData1),
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
          SizedBox(
            height: 20,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    Navigator.push(context,
                        MaterialPageRoute(builder: (_) => WaterIntakePage(currentIndex: 0,)));
                  },
                  child: Skeletonizer(
                    enabled: isLoadingWater,
                    child: _actionButtonWater(
                        Icons.opacity, "assets/human_girl.png", 'Water Intake'),
                  ),
                ),
              ),
              SizedBox(width: 18),
              Expanded(
                child: GestureDetector(
                    onTap: () async{
                      if (isLoadingNutrients) {
                        EasyLoading.show(status: 'Please wait...');
                        await Future.delayed(Duration(seconds: 1));
                        EasyLoading.dismiss();
                      }

                      Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => ProteinPage(
                                currentIndex: 0,
                                age: foodController.age.value,
                                gender: foodController.gender.value,
                                bmi: foodController.bmi.value,
                                childId: foodController.childId.value,
                              )));
                    },
                    // onTap: () {
                    //
                    //   Navigator.push(
                    //       context,
                    //       MaterialPageRoute(
                    //           builder: (_) => ProteinPage(
                    //             age: foodController.age.value,
                    //             gender: foodController.gender.value,
                    //             bmi: foodController.bmi.value,
                    //             childId: foodController.childId.value,
                    //           )));
                    // },
                    child: Container(
                      height: 195,
                      padding:
                      EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardColor,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 6,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          SizedBox(
                            height: 5,
                          ),
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              SizedBox(
                                height: 85,
                                width: 85,
                                child: CircularProgressIndicator(
                                  value: isLoadingNutrients
                                      ? 0.5
                                      : (nutrientProgress["protein"] ?? 0.0)
                                      ?.clamp(0.0, 1.0),
                                  backgroundColor: Theme.of(context)
                                      .primaryColor
                                      .withOpacity(0.2),
                                  strokeWidth: 5,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.green.shade400),
                                ),
                              ),
                              SizedBox(
                                height: 5,
                              ),
                              Text(
                                isLoadingNutrients
                                    ? "0.0%"
                                    : (nutrientProgress["protein"] ?? 0.0) > 1.0
                                    ? "✔"
                                    : "${((nutrientProgress["protein"] ?? 0.0) * 100).toStringAsFixed(1)}%",
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(context).primaryColor,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(
                            height: 5,
                          ),
                          Text(
                            "${((minValues["protein"]! * (nutrientProgress["protein"] ?? 0)).isNaN || (minValues["protein"]! * (nutrientProgress["protein"] ?? 0)).isInfinite) ? "0" : (minValues["protein"]! * (nutrientProgress["protein"] ?? 0)).ceil().toString()}"
                                " / "
                                "${minValues["protein"] != null ? "${minValues["protein"]?.ceil().toString()} g" : "N/A"}",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).primaryColor,
                              fontSize: 16,
                            ),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 10,
                              ),
                              Text(
                                "Protein",
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: Theme.of(context).primaryColor,
                                  fontSize: 18,
                                ),
                              ),
                              SizedBox(
                                width: 5,
                              ),
                              Icon(
                                Icons.chevron_right,
                                size: 30,
                                color: Theme.of(context).primaryColor,
                              ),
                            ],
                          )
                        ],
                      ),
                    )
                  // _actionButton(Icons.fitness_center_outlined, "Protein"),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayData = widget.statsData.isEmpty
        ? [
      {
        "challengeType": "No Data",
        "totalCount": 0,
        "documentCount": 0,
        "totalDistance": 0,
        "totalSteps": 0,
        "totalTimeInSeconds": 0
      }
    ]
        : widget.statsData;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 0.0, vertical: 0.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 170,
            width: double.infinity,
            child: Stack(
              children: [
                PageView.builder(
                  controller: statsController,
                  itemCount: displayData.length,
                  onPageChanged: (index) {
                    setState(() {
                      statsCurrentIndex = index;
                    });
                  },
                  itemBuilder: (context, index) {
                    final item = displayData[index];
                    final isCycling = item['challengeType'] == 'Cycling';
                    final isRunning = item['challengeType'] == 'Running';
                    final isPlank = item['challengeType'] == 'Plank';

                    return Container(
                      padding: EdgeInsets.all(30.0),
                      decoration: BoxDecoration(
                        color: Theme.of(context).scaffoldBackgroundColor,
                        borderRadius: BorderRadius.circular(0),
                      ),
                      child: Column(
                        children: [
                          Align(
                            alignment: Alignment.topCenter,
                            child: Text(
                              'Your Weekly ${_getDisplayValue(item['challengeType'] ?? 'None')} Snapshot',
                              style: TextStyle(
                                color: Theme.of(context).secondaryHeaderColor,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          SizedBox(height: 10),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              return SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                      minWidth: constraints.maxWidth),
                                  child: Row(
                                    mainAxisAlignment:
                                    MainAxisAlignment.spaceEvenly,
                                    children: [
                                      Column(
                                        crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            "Activities",
                                            style: TextStyle(
                                              color: Colors.green,
                                              fontSize: 15,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          SizedBox(height: 4),
                                          Text(
                                            _getDisplayValue(
                                                item['documentCount'] ?? '0'),
                                            style: TextStyle(
                                              color: Theme.of(context)
                                                  .primaryColor,
                                              fontSize: 22,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ],
                                      ),
                                      SizedBox(
                                          width: constraints.maxWidth * 0.1),
                                      Column(
                                        crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            isRunning || isCycling
                                                ? "Distance"
                                                : isPlank
                                                ? 'Time'
                                                : 'Count',
                                            style: TextStyle(
                                              color: Colors.green,
                                              fontSize: 15,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          SizedBox(height: 4),
                                          Text(
                                            isRunning || isCycling
                                                ? _getDisplayValue(
                                                item['totalDistance'], ' km')
                                                : isPlank
                                                ? _getDisplayValue(
                                                item['totalCount'], 's')
                                                : _getDisplayValue(
                                                item['totalCount'] ??
                                                    "0"),
                                            style: TextStyle(
                                              color: Theme.of(context)
                                                  .primaryColor,
                                              fontSize: 22,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ],
                                      ),
                                      SizedBox(
                                          width: constraints.maxWidth * 0.1),
                                      Column(
                                        crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            isRunning || isCycling
                                                ? "Duration"
                                                : isPlank
                                                ? ''
                                                : "Reps",
                                            style: TextStyle(
                                              color: isRunning || !isPlank
                                                  ? Colors.green
                                                  : Colors.transparent,
                                              fontSize: 15,
                                              fontWeight: FontWeight.w500,
                                              height: isPlank ? 0 : null,
                                            ),
                                          ),
                                          SizedBox(height: 4),
                                          Text(
                                            isRunning || isCycling
                                                ? "${_formatTime(_getDisplayValue(item["totalTimeInSeconds"]))}"
                                                : isPlank
                                                ? ''
                                                : _getDisplayValue(
                                                item['documentCount']),
                                            style: TextStyle(
                                              color: Theme.of(context)
                                                  .primaryColor,
                                              fontSize: 22,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    );
                  },
                ),
                Positioned(
                  bottom: 20,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: AnimatedSmoothIndicator(
                      activeIndex: statsCurrentIndex,
                      count: displayData.length,
                      effect: WormEffect(
                        dotHeight: 3,
                        dotWidth: 10,
                        activeDotColor: Colors.green,
                        dotColor: Colors.grey[700]!,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
              height: isWeekDropdownExpanded1 ? 350 : 280,
              width: double.infinity,
              decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor),
              child: _quickActions()),
        ],
      ),
    );
  }
}

class ChallengesCarousel extends StatefulWidget {
  final List<Map<String, dynamic>> challengesData;

  const ChallengesCarousel({super.key, required this.challengesData});

  @override
  _ChallengesCarouselState createState() => _ChallengesCarouselState();
}

class _ChallengesCarouselState extends State<ChallengesCarousel> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 240, // Adjust height as needed
          width: double.infinity,
          child: Stack(
            children: [
              PageView.builder(
                controller: _pageController,
                onPageChanged: (index) {
                  setState(() {
                    _currentIndex = index;
                  });
                },
                itemCount: widget.challengesData.length,
                itemBuilder: (context, index) {
                  final challenge = widget.challengesData[index];
                  return Card(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(0),
                    ),
                    child: Row(
                      children: [
                        // Challenge Icon/Image
                        Padding(
                          padding: EdgeInsets.only(left: 25.0),
                          child: Container(
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                              border: Border.all(
                                color: Theme.of(context)
                                    .primaryColor, // Border color
                                width: 2.0, // Border width
                              ),
                            ),
                            child: Padding(
                              padding: EdgeInsets.all(10.0),
                              child: Image.asset(
                                _getChallengeIconPath(
                                    challenge['ChallengeType']!),
                                width: 20,
                                height: 20,
                                fit: BoxFit.cover,
                                color: Color.fromRGBO(16, 57, 30, 1.0),
                              ),
                            ),
                          ),
                        ),
                        // SizedBox(width: 16),
                        // Challenge Details
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: 23.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  '${challenge['ChallengeType']} Challenge',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context).primaryColor,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Complete ${challenge['ChallengeType']} activities to earn a reward!',
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: Theme.of(context).primaryColor,
                                  ),
                                ),
                                SizedBox(height: 8),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.emoji_events,
                                      size: 18,
                                      color: Colors.yellow[700],
                                    ),
                                    SizedBox(width: 4),
                                    Text(
                                      'Digital Trophy',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.yellow[700],
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 10),
                                SizedBox(
                                  width: 150,
                                  height: 50,
                                  child: ElevatedButton(
                                    onPressed: () {
                                      String challengeType =
                                      challenge['ChallengeType']!
                                          .toLowerCase();
                                      switch (challengeType) {
                                        case 'pushups':
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                                builder: (context) =>
                                                    IntroductionPage()),
                                          );
                                          break;
                                        case 'pullups':
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                                builder: (context) =>
                                                    PullUpPageIntro()),
                                          );
                                          break;
                                        case 'running':
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                                builder: (context) =>
                                                    runningIntro()),
                                          );
                                          break;
                                        case 'plank':
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                                builder: (context) =>
                                                    PlankIntroPage()),
                                          );
                                          break;
                                        case 'squats':
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                                builder: (context) =>
                                                    SquatPageIntro()),
                                          );
                                          break;
                                        case 'skipping':
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                                builder: (context) =>
                                                    SkippingIntroductionPage()),
                                          );
                                          break;
                                        case 'cycling':
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                                builder: (context) =>
                                                    CyclingIntro()),
                                          );
                                          break;
                                        default:
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                                content: Text(
                                                    'Challenge page not found')),
                                          );
                                      }
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.green,
                                      elevation: 6,
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                          BorderRadius.circular(10),
                                          side: BorderSide(
                                              width: 1,
                                              color: Colors.transparent,
                                              style: BorderStyle.solid)),
                                    ),
                                    child: Text(
                                      'Join Challenge',
                                      style: TextStyle(
                                          color: Colors.white, fontSize: 15),
                                    ),
                                  ),
                                ),
                                SizedBox(height: 13),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              // Dots Indicator
              Positioned(
                bottom: 20,
                left: 0,
                right: 0,
                child: Center(
                  child: AnimatedSmoothIndicator(
                    activeIndex: _currentIndex,
                    count: widget.challengesData.length,
                    effect: WormEffect(
                      dotHeight: 6,
                      dotWidth: 6,
                      activeDotColor: Colors.green,
                      dotColor: Colors.grey[600]!,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Helper function to map challenge types to icons
  String _getChallengeIconPath(String challengeType) {
    switch (challengeType.toLowerCase()) {
      case 'running':
        return 'assets/Running.png';
      case 'pushups':
        return 'assets/Pushups.png';
      case 'pullups':
        return 'assets/Pullups.png';
      case 'plank':
        return 'assets/Plank.png';
      case 'squats':
        return 'assets/Squats.png';
      case 'skipping':
        return 'assets/Skipping.png';
      case 'cycling':
        return 'assets/Cycling.png';
      default:
        return 'assets/Default.png';
    }
  }
}
