import 'dart:convert';
import 'package:dietplanner/FoodRelatedScreens/ProteinPage.dart';
import 'package:dietplanner/UI/ProfileSelection.dart';
import 'package:dietplanner/Screens/FoodSelectionTabBar.dart';
import 'package:double_back_to_close_app/double_back_to_close_app.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:liquid_progress_indicator_v2/liquid_progress_indicator.dart';
import 'package:skeletonizer/skeletonizer.dart';
import '../BottomNavigation/BottomNavigation.dart';
import '../GetX/GetXController.dart';
import '../GetX/PrePlanController.dart';
import '../GetX/ToggleButton.dart';
import '../GetX/WaterIntake1.dart';
import '../ProteinDetailedScreen.dart';
import '../Services/Services.dart';
import 'WaterIntake.dart';

class dashboardPage extends StatefulWidget {
  final int age;
  final String gender;
  final String bmi;
  final String childId;
  const dashboardPage({
    super.key,
    required this.age,
    required this.gender,
    required this.bmi,
    required this.childId,
  });
  @override
  State<dashboardPage> createState() => _dashboardPageState();
}

class _dashboardPageState extends State<dashboardPage>
    with SingleTickerProviderStateMixin {
  late Future<List<dynamic>> _future;

  late Future<List<Map<String, dynamic>>> weekFuture;
  late Future<List<Map<String, dynamic>>> weekFuture1;

  late TabController _tabController;
  final WaterIntakeController _controller = Get.find();
  List levelsList = [];

  List week = [];
  List week1 = [];

  bool isWeekDropdownExpanded = false;
  bool isWeekDropdownExpanded1 = false;

  bool isLoadingNutrients = true; // Added for nutrient section skeleton
  bool isLoadingWater = true; // Added for water intake skeleton

  Map<String, List<Map<String, dynamic>>> nutrientFoodItems = {};
  Map<String, List<Map<String, dynamic>>> selectedItems = {};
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
  DateTime? selectedDate = DateTime.now();
  DateTime? selectedDate1 = DateTime.now();

  final FoodController childController = Get.find();

  @override
  void initState() {
    super.initState();
    currentChild = childController.childId.value;

    setState(() {
      fetchWaterIntakeStatsHome();
    });
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(_handleTabSelection);
    _future = getLevelsByBMI();
    weekFuture = fetchWeekReport();
    weekFuture1 = fetchProteinWeekReport();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      fetchWeekReport();
      fetchDateReport();
      fetchDatePlan();
      fetchFoodData("Protein", "P", _type);
    });
  }

  final FoodController foodController = Get.put(FoodController());
  var waterLevel = 0.0.obs;
  var apiIntakeAmount = 0.obs;
  RxInt get dailyTarget => foodController.waterTarget;
  List<Map<String, dynamic>> _waterHistory = [];

  Future<void> fetchWaterIntakeStatsHome() async {
    setState(() {
      isLoadingWater = true;
    });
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
      setState(() {
        isLoadingWater = false;
      });
    }
  }

  void _handleTabSelection() {
    String status = "";
    String nutrient = "";

    switch (_tabController.index) {
      case 0:
        status = "P";
        nutrient = "Protein";
        break;
      case 1:
        status = "F";
        nutrient = "Fat";
        break;
      case 2:
        status = "Fi";
        nutrient = "Fiber";
        break;
      case 3:
        status = "C";
        nutrient = "Carbs";
        break;
    }

    print("Tab changed to: $nutrient, calling API with status: $status");
    fetchFoodData(nutrient, status, _type);
  }

  Future<void> fetchFoodData(String nutrient, String status, String type) async {
    try {
      String response = await Services.getfoodListByStatus(status, type);
      var data = jsonDecode(response);
      if (data["message"] == "Documents retrieved successfully" &&
          data["data"] is List) {
        List<Map<String, dynamic>> list = List<Map<String, dynamic>>.from(
            (data["data"] as List)
                .map((item) => Map<String, dynamic>.from(item)));
        setState(() {
          nutrientFoodItems[nutrient] = list;
          selectedItems[nutrient] = [];
        });
        print("🟣 Final List from API: $list");
      } else {
        print("🔴 Unexpected API response format");
      }
    } catch (e) {
      print("❌ Error fetching food data: $e");
    }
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
    print("Entering into levels of BMI");
    int age = widget.age;
    String gender = widget.gender;
    String bmi = widget.bmi;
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

  // Future<List> getLevelsByBMI() async {
  //   int retries = 0;
  //   while (mounted && retries < 5) { // limit retries
  //     try {
  //       var data = await Services.getLevelsByBMI1(
  //           widget.age, widget.gender, widget.bmi, currentChild);
  //
  //       if (data.isNotEmpty && mounted) {
  //         setState(() {
  //           minValues["protein"] = parseMinValue(data[0]["Protein"]);
  //           minValues["fat"] = parseMinValue(data[0]["Fat"]);
  //           minValues["fiber"] = parseMinValue(data[0]["Fiber"]);
  //           minValues["carbs"] = parseMinValue(data[0]["Carbohydrates"]);
  //         });
  //       }
  //       return data;
  //     } catch (e) {
  //       retries++;
  //       print("Error fetching BMI levels: $e (retry $retries)");
  //       await Future.delayed(const Duration(seconds: 2));
  //     }
  //   }
  //   return [];
  // }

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

  List<Widget> getRearrangedDays(List<Map<String, dynamic>> weekData) {
    final FoodController childController = Get.find();
    final PlanController childController1 = Get.find();
    List<String> days = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"];
    DateTime now = DateTime.now();
    String today = DateFormat('EEE').format(now);

    int todayIndex =
    days.indexWhere((day) => day.toLowerCase() == today.toLowerCase());

    if (todayIndex == -1) return [];

    List<DateTime> rearrangedDates = [];
    for (int i = 6; i >= 0; i--) {
      DateTime date = now.subtract(Duration(days: i));
      rearrangedDates.add(date);
    }

    Map<String, double> dayWisePercent = {};
    for (var entry in weekData) {
      DateTime date = DateTime.parse(entry["date"]);
      String dayAbbr = DateFormat('EEE').format(date);
      dayWisePercent[dayAbbr] = (entry["overallpercent"] as num).toDouble();
    }

    return List.generate(7, (index) {
      DateTime date = rearrangedDates[index];
      String day = DateFormat('EEE').format(date);
      bool isSelected = selectedDate != null &&
          date.year == selectedDate!.year &&
          date.month == selectedDate!.month &&
          date.day == selectedDate!.day;
      bool isToday = date.year == now.year &&
          date.month == now.month &&
          date.day == now.day;
      double? percent = dayWisePercent[day];

      return GestureDetector(
        onTap: () {
          setState(() {
            selectedDate = date;
            isWeekDropdownExpanded = false;
          });
          selectedItems = {};
          nutrientFoodItems = {};
          childController.clearMyFoods();
          childController1.clearMyFoods();
          _controller.clearWaterData();
          fetchWaterIntakeStatsHome();
          _updateProgress();
          fetchDateReport();
          fetchDatePlan();
          fetchFoodData("Protein", "P", "");
          print("Selected Date: $selectedDate");
        },
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 10.0),
              child: Container(
                height: 50,
                width:MediaQuery.of(context).size.width*0.11,
                padding: EdgeInsets.all(2),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(5),
                  color: isSelected
                      ? Colors.lightGreen.shade600
                      : (isToday
                      ? Colors.blue
                      : Theme.of(context).primaryColor.withOpacity(0.2)),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      day,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).primaryColor,
                      ),
                    ),
                    SizedBox(height: 1),

                  ],
                ),
              ),
            ),
            SizedBox(height: 5),
            Padding(
              padding: const EdgeInsets.only(right: 10.0),
              child: Text(
                percent != null ? "${percent.toStringAsFixed(1)}%" : " 0 % ",
                style: TextStyle(
                  color: Colors.lightGreen.shade600,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  bool isTodayFunc(DateTime date) {
    DateTime today = DateTime.now();
    return date.year == today.year &&
        date.month == today.month &&
        date.day == today.day;
  }

  bool isTodayFunc1(String formattedDate) {
    String todayDate = DateFormat('yyyy-MM-dd').format(DateTime.now());
    return formattedDate == todayDate;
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

  Future<void> fetchDatePlan() async {
    setState(() {
      isLoadingNutrients = true;
    });
    try {
      final PlanController childController = Get.find();
      currentDate = DateFormat('yyyy-MM-dd').format(selectedDate!);
      currentChild = childController.childId.value;

      print("📅 Current Date: $currentDate");
      print("👶 Current Child ID: $currentChild");

      List<Map<String, dynamic>> response =
      await Services.getDateWisePlan(currentChild, currentDate);

      if (response.isNotEmpty) {
        childController.clearMyFoods();
        print("🟢 API Data Found: ${response}");

        List<Map<String, dynamic>> foodItems =
        List<Map<String, dynamic>>.from(response[0]["food"]);
        childController.addMyFoodsFromAPI(foodItems);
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

  Future<List<Map<String, dynamic>>> fetchWeekReport() async {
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
      String key = DateFormat('yyyy-MM-dd').format(date); // Use full date as key
      if (entry.containsKey('protein')) {
        final protein = entry['protein'];
        double achieved = double.tryParse(protein["achieved"]?.toString() ?? "0") ?? 0;
        double required = double.tryParse(protein["required"]?.toString() ?? "1") ?? 1;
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
          Get.to(()=>ProteinDetailedPage(selectedDate: date,));

        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 10.0),
              child: Container(
                height: 50,
                width: MediaQuery.of(context).size.width*0.11,
                padding: EdgeInsets.all(2),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: isSelected
                      ? Colors.red.shade400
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
                    percent != null ? "${percent.toStringAsFixed(1)}%" : " 0 % ",
                    style: TextStyle(
                      color: Colors.red.shade400,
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

  @override
  Widget build(BuildContext context) {
    final FoodController controller = Get.find();
    return SkeletonizerConfig(
      data: SkeletonizerConfigData(
        effect: ShimmerEffect(
          baseColor: Theme.of(context).cardColor.withOpacity(0.5),
          highlightColor: Theme.of(context).primaryColor.withOpacity(0.3),
        ),
      ),
      child: SafeArea(
        bottom: true,
        top: true,
        child: Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            automaticallyImplyLeading: false,
            iconTheme: IconThemeData(
              size: 30,
              weight: 900,
              color: Theme.of(context).primaryColor,
            ),
            leading: InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) => ProfileSelectionScreen()),
                );
              },
              child: Padding(
                padding: const EdgeInsets.all(10.0),
                child: Container(
                  height: 45,
                  width: 45,
                  decoration: BoxDecoration(),
                  child: Image.asset('assets/missionlogo.jpg', fit: BoxFit.cover),
                ),
              ),
            ),
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            title: Text(
              "Mission 2040",
              style: GoogleFonts.lato(
                color: Theme.of(context).primaryColor,
                fontWeight: FontWeight.w800,
                letterSpacing: 0,
                fontSize: 25,
              ),
            ),
            centerTitle: true,
            actions: [
              ThemeToggleButton(),
            ],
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
                          color: Theme.of(context).primaryColor),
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
            child: NestedScrollView(
              headerSliverBuilder: (context, innerBoxIsScrolled) {
                return [
                  SliverAppBar(
                    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                    floating: true,
                    pinned: false,
                    toolbarHeight: 10,
                    expandedHeight: isWeekDropdownExpanded ? 120 : 50,
                    automaticallyImplyLeading: false,
                    flexibleSpace: FlexibleSpaceBar(
                      background: Padding(
                        padding: const EdgeInsets.only(left: 16, right: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            GestureDetector(
                              onTap: () {
                                setState(() {
                                  isWeekDropdownExpanded =
                                  !isWeekDropdownExpanded;
                                });
                              },
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.start,
                                  children: [
                                    Text(
                                      isSameDate(selectedDate, DateTime.now())
                                          ? 'Today'
                                          : DateFormat('EEE, MMM d').format(
                                          selectedDate ?? DateTime.now()),
                                      style: TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w600,
                                        color: Theme.of(context).primaryColor,
                                      ),
                                    ),
                                    Icon(
                                      isWeekDropdownExpanded
                                          ? Icons.arrow_drop_up
                                          : Icons.arrow_drop_down,
                                      color: Theme.of(context).primaryColor,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (isWeekDropdownExpanded) ...[
                              FutureBuilder<List<Map<String, dynamic>>>(
                                future: weekFuture,
                                builder: (context, snapshot) {
                                  if (snapshot.connectionState ==
                                      ConnectionState.waiting) {
                                    return Skeletonizer(
                                      enabled: true,
                                      child: SingleChildScrollView(
                                        scrollDirection: Axis.horizontal,
                                        // reverse: true,
                                        child: Row(
                                          children: List.generate(
                                            7,
                                                (index) => Padding(
                                              padding: const EdgeInsets.only(
                                                  right: 10.0),
                                              child: Container(
                                                height: 70,
                                                width: 80,
                                                padding: EdgeInsets.all(2),
                                                decoration: BoxDecoration(
                                                  borderRadius:
                                                  BorderRadius.circular(5),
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
                                                        fontWeight:
                                                        FontWeight.bold,
                                                        color: Theme.of(context)
                                                            .primaryColor,
                                                      ),
                                                    ),
                                                    SizedBox(height: 1),
                                                    Text(
                                                      "-",
                                                      style: TextStyle(
                                                        color: Theme.of(context)
                                                            .primaryColor,
                                                        fontSize: 14,
                                                        fontWeight:
                                                        FontWeight.w500,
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
                                    return Center(
                                        child: Text("Error loading data"));
                                  }

                                  List<Map<String, dynamic>> weekData =
                                      snapshot.data ?? [];

                                  return SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    child: Row(
                                      children: getRearrangedDays(weekData),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  SliverAppBar(
                    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                    expandedHeight: 270,
                    toolbarHeight: 270,
                    pinned: true,
                    automaticallyImplyLeading: false,
                    flexibleSpace: FlexibleSpaceBar(
                      background: GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => TabCardPage(
                                age: widget.age,
                                gender: widget.gender,
                                bmi: widget.bmi,
                                childId: currentChild,
                                initialTabIndex: 1,
                              ),
                            ),
                          );
                        },
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(
                                  left: 16.0, right: 16.0, top: 10.0, bottom: 5),
                              child: Skeletonizer(
                                enabled: isLoadingNutrients,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).cardColor,
                                    borderRadius: BorderRadius.circular(10),
                                    boxShadow: [
                                      BoxShadow(
                                        spreadRadius: 2,
                                        blurRadius: 1,
                                        offset: Offset(2, 2),
                                        color: Theme.of(context)
                                            .cardColor
                                            .withOpacity(0.5),
                                      ),
                                    ],
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(8.0),
                                    child: Column(
                                      children: [
                                        Padding(
                                          padding: const EdgeInsets.only(
                                              left: 10, right: 10),
                                          child: Row(
                                            mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                "Nutrient Intake",
                                                style: TextStyle(
                                                  color: Theme.of(context)
                                                      .primaryColor,
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              Row(
                                                children: [
                                                  Text(
                                                    "Intake Food",
                                                    style: TextStyle(
                                                      color: Theme.of(context)
                                                          .primaryColor,
                                                      fontSize: 18,
                                                      fontWeight: FontWeight.w700,
                                                    ),
                                                  ),
                                                  SizedBox(width: 8),
                                                  Container(
                                                    padding: EdgeInsets.all(3),
                                                    decoration: BoxDecoration(
                                                      color: Color(0xFFFFFFFF)
                                                          .withOpacity(0.4),
                                                      shape: BoxShape.circle,
                                                    ),
                                                    child: Icon(
                                                        Icons.arrow_forward_ios,
                                                        color: Theme.of(context)
                                                            .primaryColor,
                                                        size: 12),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                        SizedBox(height: 15),
                                        Padding(
                                          padding: const EdgeInsets.only(
                                              left: 20, right: 10),
                                          child: Row(
                                            mainAxisAlignment:
                                            MainAxisAlignment.center,
                                            crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                            children: [
                                              Stack(
                                                alignment: Alignment.center,
                                                children: [
                                                  SizedBox(
                                                    height: 140,
                                                    width: 140,
                                                    child:
                                                    CircularProgressIndicator(
                                                      value: isLoadingNutrients
                                                          ? 0.5
                                                          : _calculateOverallProgress()
                                                          .clamp(0.0, 1.0),
                                                      backgroundColor:
                                                      Theme.of(context)
                                                          .primaryColor
                                                          .withOpacity(0.2),
                                                      strokeWidth: 10,
                                                      valueColor:
                                                      AlwaysStoppedAnimation<
                                                          Color>(
                                                          Colors.green),
                                                    ),
                                                  ),
                                                  Text(
                                                    isLoadingNutrients
                                                        ? "0.0%"
                                                        : "${(_calculateOverallProgress() * 100).toStringAsFixed(1)} %",
                                                    style: TextStyle(
                                                      fontSize: 14,
                                                      fontWeight: FontWeight.bold,
                                                      color: Theme.of(context)
                                                          .primaryColor,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              SizedBox(width: 20),
                                              Expanded(
                                                child: Column(
                                                  children: [
                                                    _buildNutrientRow(
                                                      "Protein",
                                                      Colors.red.shade400,
                                                      isLoadingNutrients,
                                                      isLoadingNutrients
                                                          ? "0"
                                                          : ((minValues["protein"]! *
                                                          (nutrientProgress["protein"] ??
                                                              0))
                                                          .isNaN ||
                                                          (minValues["protein"]! *
                                                              (nutrientProgress["protein"] ??
                                                                  0))
                                                              .isInfinite)
                                                          ? "0"
                                                          : (minValues[
                                                      "protein"]! *
                                                          (nutrientProgress[
                                                          "protein"] ??
                                                              0))
                                                          .ceil()
                                                          .toString(),
                                                      minValues["protein"] != null
                                                          ? "${minValues["protein"]?.ceil().toString()} g"
                                                          : "N/A",
                                                      (nutrientProgress[
                                                      "protein"] ??
                                                          0.0) >
                                                          1.0
                                                          ? "✔"
                                                          : "${((nutrientProgress["protein"] ?? 0.0) * 100).toStringAsFixed(1)}%",
                                                      (nutrientProgress[
                                                      "protein"] ??
                                                          0.0)
                                                          .clamp(0.0, 1.0),
                                                    ),
                                                    SizedBox(height: 8),
                                                    _buildNutrientRow(
                                                      "Fat",
                                                      Colors.orange.shade400,
                                                      isLoadingNutrients,
                                                      ((minValues["fat"]! *
                                                          (nutrientProgress[
                                                          "fat"] ??
                                                              0))
                                                          .isNaN ||
                                                          (minValues["fat"]! *
                                                              (nutrientProgress[
                                                              "fat"] ??
                                                                  0))
                                                              .isInfinite)
                                                          ? "0"
                                                          : (minValues["fat"]! *
                                                          (nutrientProgress[
                                                          "fat"] ??
                                                              0))
                                                          .ceil()
                                                          .toString(),
                                                      minValues["fat"] != null
                                                          ? "${minValues["fat"]?.ceil().toString()} g"
                                                          : "N/A",
                                                      (nutrientProgress["fat"] ??
                                                          0.0) >
                                                          1.0
                                                          ? "✔"
                                                          : "${((nutrientProgress["fat"] ?? 0.0) * 100).toStringAsFixed(1)}%",
                                                      (nutrientProgress["fat"] ??
                                                          0.0)
                                                          .clamp(0.0, 1.0),
                                                    ),
                                                    SizedBox(height: 8),
                                                    _buildNutrientRow(
                                                      "Carbs",
                                                      Colors.blue.shade400,
                                                      isLoadingNutrients,
                                                      ((minValues["carbs"]! *
                                                          (nutrientProgress[
                                                          "carbs"] ??
                                                              0))
                                                          .isNaN ||
                                                          (minValues["carbs"]! *
                                                              (nutrientProgress[
                                                              "carbs"] ??
                                                                  0))
                                                              .isInfinite)
                                                          ? "0"
                                                          : (minValues["carbs"]! *
                                                          (nutrientProgress[
                                                          "carbs"] ??
                                                              0))
                                                          .ceil()
                                                          .toString(),
                                                      minValues["carbs"] != null
                                                          ? "${minValues["carbs"]?.ceil().toString()} g"
                                                          : "N/A",
                                                      (nutrientProgress[
                                                      "carbs"] ??
                                                          0.0) >
                                                          1.0
                                                          ? "✔"
                                                          : "${((nutrientProgress["carbs"] ?? 0.0) * 100).toStringAsFixed(1)}%",
                                                      (nutrientProgress[
                                                      "carbs"] ??
                                                          0.0)
                                                          .clamp(0.0, 1.0),
                                                    ),
                                                    SizedBox(height: 8),
                                                    _buildNutrientRow(
                                                      "Fiber",
                                                      Colors.purple.shade400,
                                                      isLoadingNutrients,
                                                      ((minValues["fiber"]! *
                                                          (nutrientProgress[
                                                          "fiber"] ??
                                                              0))
                                                          .isNaN ||
                                                          (minValues["fiber"]! *
                                                              (nutrientProgress[
                                                              "fiber"] ??
                                                                  0))
                                                              .isInfinite)
                                                          ? "0"
                                                          : (minValues["fiber"]! *
                                                          (nutrientProgress[
                                                          "fiber"] ??
                                                              0))
                                                          .ceil()
                                                          .toString(),
                                                      minValues["fiber"] != null
                                                          ? "${minValues["fiber"]?.ceil().toString()} g"
                                                          : "N/A",
                                                      (nutrientProgress[
                                                      "fiber"] ??
                                                          0.0) >
                                                          1.0
                                                          ? "✔"
                                                          : "${((nutrientProgress["fiber"] ?? 0.0) * 100).toStringAsFixed(1)}%",
                                                      (nutrientProgress[
                                                      "fiber"] ??
                                                          0.0)
                                                          .clamp(0.0, 1.0),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        SizedBox(height: 15),
                                        Row(
                                          mainAxisAlignment:
                                          MainAxisAlignment.spaceEvenly,
                                          children: [
                                            _buildLegendItem(
                                                Colors.red.shade400, "Protein"),
                                            _buildLegendItem(
                                                Colors.orange.shade400, "Fat"),
                                            _buildLegendItem(
                                                Colors.blue.shade400, "Carbs"),
                                            _buildLegendItem(
                                                Colors.purple.shade400, "Fiber"),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ];
              },
              body: SingleChildScrollView(
                padding: EdgeInsets.only(left: 16, right: 16, bottom: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => BottomNavigation(
                                index: 2,
                                tab: 2,
                                age: controller.age.value,
                                gender: controller.gender.value ?? "",
                                bmi: controller.bmi.value,
                                childId: controller.childId.value),
                          ),
                        );
                      },
                      child: Stack(
                        children: [
                          Container(
                            height: 120,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [Colors.grey[900]!, Colors.grey[900]!],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(10.0),
                            ),
                          ),
                          Container(
                            height: 120,
                            width: MediaQuery.of(context).size.width * 0.68,
                            padding: EdgeInsets.all(15.0),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.only(
                                topLeft: Radius.circular(10.0),
                                bottomLeft: Radius.circular(10.0),
                                topRight: Radius.elliptical(15.0, 60.0),
                                bottomRight: Radius.elliptical(15.0, 60.0),
                              ),
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Colors.grey[850]!, Colors.grey[850]!],
                              ),
                              border: Border(
                                right: BorderSide(
                                  color: Color(0xFF05A6AC),
                                  width: 2.0,
                                ),
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Join and Prove your ability!",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 18,
                                  ),
                                ),
                                SizedBox(height: 10),
                                Row(
                                  children: [
                                    Text(
                                      "Try Our Events",
                                      style: TextStyle(
                                        color: Color(0xFFFFD700),
                                        fontWeight: FontWeight.w700,
                                        fontSize: 18,
                                      ),
                                    ),
                                    SizedBox(width: 10),
                                    Icon(CupertinoIcons.chevron_right_2,
                                        color: Color(0xFFFFD700), size: 18),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          AnimatedPositioned(
                            duration: Duration(seconds: 2),
                            curve: Curves.easeInOut,
                            top: 30,
                            right: 30,
                            child: Icon(
                              Icons.fitness_center,
                              size: 65,
                              color: Colors.tealAccent,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 20),
                    Padding(
                      padding: const EdgeInsets.only(left: 5, right: 5),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GestureDetector(
                            onTap: () {
                              setState(() {
                                isWeekDropdownExpanded1 =
                                !isWeekDropdownExpanded1;
                              });
                            },
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 0, vertical: 8),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Icon(
                                    isWeekDropdownExpanded1
                                        ? Icons.history_toggle_off
                                        : Icons.history_rounded,
                                    color: Colors.redAccent,
                                  ),
                                  SizedBox(width: 5,),
                                  Text(
                                    isSameDate(selectedDate1, DateTime.now())
                                        ? 'Protein Chart'
                                        : DateFormat('EEE, MMM d').format(
                                        selectedDate1 ?? DateTime.now()),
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
                                if (snapshot.connectionState ==
                                    ConnectionState.waiting) {
                                  return Skeletonizer(
                                    enabled: true,
                                    child: SingleChildScrollView(
                                      scrollDirection: Axis.horizontal,
                                      child: Row(
                                        children: List.generate(
                                          7,
                                              (index) => Padding(
                                            padding: const EdgeInsets.only(
                                                right: 10.0),
                                            child: Container(
                                              height: 70,
                                              width: 80,
                                              padding: EdgeInsets.all(2),
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                BorderRadius.circular(5),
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
                                                      fontWeight:
                                                      FontWeight.bold,
                                                      color: Theme.of(context)
                                                          .primaryColor,
                                                    ),
                                                  ),
                                                  SizedBox(height: 1),
                                                  Text(
                                                    "-",
                                                    style: TextStyle(
                                                      color: Theme.of(context)
                                                          .primaryColor,
                                                      fontSize: 14,
                                                      fontWeight:
                                                      FontWeight.w500,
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
                                  return Center(
                                      child: Text("Error loading data"));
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
                    SizedBox(height: 10),
                    _quickActions(),
                    SizedBox(height: 20),
                    _healthTips(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      children: [
        Container(
          height: 15,
          width: 15,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(color: Theme.of(context).primaryColor),
        ),
      ],
    );
  }

  Widget _buildNutrientRow(
      String nutrient,
      Color color,
      bool isLoading,
      String value1,
      String value2,
      String progessvalue,
      double linearProgressValue) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Text(
                  "$nutrient - ",
                  style: TextStyle(
                    color: Theme.of(context).primaryColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  value1,
                  style: TextStyle(
                    color: Theme.of(context).primaryColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  ' / ',
                  style: TextStyle(
                    color: Theme.of(context).primaryColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  value2,
                  style: TextStyle(
                    color: Theme.of(context).primaryColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            Text(
              progessvalue,
              // isLoading
              //     ? "0%"
              //     : (nutrientProgress[nutrient] ?? 0.0) > 1.0
              //         ? "✔"
              //         : "${((nutrientProgress[nutrient] ?? 0.0) * 100).toStringAsFixed(1)}%",
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        SizedBox(height: 5),
        Container(
          height: 7,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: Theme.of(context).primaryColor.withOpacity(0.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black12,
                blurRadius: 4,
                spreadRadius: 1,
                offset: Offset(1, 2),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: linearProgressValue,
              // isLoading
              //     ? 0.5
              //     : (nutrientProgress[nutrient] ?? 0.0).clamp(0.0, 1.0),
              backgroundColor: Colors.transparent,
              minHeight: 12,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ),
      ],
    );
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

  @override
  void dispose() {
    _tabController.removeListener(_handleTabSelection);
    super.dispose();
  }

  Widget _quickActions() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        Expanded(
          child: GestureDetector(
            onTap: () {
              Navigator.push(context,
                  MaterialPageRoute(builder: (_) => WaterIntakePage(currentIndex: 4,)));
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
              onTap: () {
                Navigator.push(
                    context,
                    // MaterialPageRoute(
                    //   builder: (_) => TabCardPage(
                    //     age: widget.age,
                    //     gender: widget.gender,
                    //     bmi: widget.bmi,
                    //     childId: currentChild,
                    //   ),
                    // ),
                    MaterialPageRoute(
                        builder: (_)=>ProteinPage(
                          currentIndex: 4,
                          age: widget.age ?? foodController.age.value,
                          gender:widget.gender ?? foodController.gender.value,
                          bmi: widget.bmi ??foodController.bmi.value,
                          childId: currentChild,
                        ))
                );
              },
              child: Container(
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
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    SizedBox(height: 5,),
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          height: 85,
                          width: 85,
                          child: CircularProgressIndicator(
                            value: isLoadingNutrients
                                ? 0.5
                                : (nutrientProgress["protein"] ?? 0.0)?.clamp(0.0, 1.0),
                            backgroundColor:
                            Theme.of(context).primaryColor.withOpacity(0.2),
                            strokeWidth: 5,
                            valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.red.shade400),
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
                    SizedBox(height: 5,),
                    Text(
                      "${((minValues["protein"]! * (nutrientProgress["protein"] ?? 0)).isNaN || (minValues["protein"]! * (nutrientProgress["protein"] ?? 0)).isInfinite) ? "0" : (minValues["protein"]! * (nutrientProgress["protein"] ?? 0)).ceil().toString()}"
                          " / "
                          "${minValues["protein"] != null ? "${minValues["protein"]?.ceil().toString()} g" : "N/A"}",
                      style: TextStyle(fontWeight: FontWeight.bold,
                        color: Theme.of(context).primaryColor,
                        fontSize: 16,),),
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
    );
  }

  Widget _actionButtonWater(IconData icon, String imagePath, String label) {
    final intake = isLoadingWater ? 0 : _controller.apiIntakeAmount.value;
    final target = isLoadingWater ? 0 : _controller.dailyTarget.value;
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
              value: isLoadingWater ? 0.5 : progress,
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
                    isLoadingWater ? "0 L" : "${(intake / 1000).toStringAsFixed(1)} L",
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
                    text: isLoadingWater ? " 0 /0 L" : "${(intake / 1000).toStringAsFixed(1)} / ${(target / 1000).toStringAsFixed(1)} L",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).primaryColor,
                      fontSize: 16,
                    )),
                // TextSpan(
                //   text: " l",
                //   style: const TextStyle(
                //     fontSize: 16, // Smaller size
                //     color: Colors.green, // Green color
                //     fontWeight: FontWeight.normal,
                //   ),
                // ),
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

  Widget _healthTips() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: () {},
          child: Text(
            "Health Tips",
            style: GoogleFonts.poppins(
                color: Theme.of(context).primaryColor, fontSize: 18),
          ),
        ),
        SizedBox(height: 10),
        _tipCard("Add more fiber to your meals."),
        _tipCard("Don't skip breakfast."),
        _tipCard("Stay hydrated with at least 2L of water."),
      ],
    );
  }

  Widget _tipCard(String text) {
    return Container(
      margin: EdgeInsets.symmetric(vertical: 6),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child:
      Text(text, style: TextStyle(color: Theme.of(context).primaryColor)),
    );
  }

  bool isSameDate(DateTime? a, DateTime b) {
    if (a == null) return false;
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}
