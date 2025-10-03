import 'dart:convert';
import 'package:dietplanner/GetX/PrePlanController.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../GetX/GetXController.dart';
import '../Services/Services.dart';
import 'HalfCircle.dart';
import 'PlannedFoodSearch.dart';

class PrePlanDiet extends StatefulWidget {
  final int age;
  final String gender;
  final String bmi;
  final String childId;
  final bool first;
  final DateTime selectedDate;
  PrePlanDiet(
      {super.key,
        DateTime? selectedDate,
        this.first = false,
        required this.age,
        required this.gender,
        required this.bmi,
        required this.childId})
      : selectedDate = selectedDate ?? DateTime.now(); // Assign default here;

  @override
  State<PrePlanDiet> createState() => _PrePlanDietState();
}

class _PrePlanDietState extends State<PrePlanDiet>
    with SingleTickerProviderStateMixin {
  late Future<List<dynamic>> _future;

  late TabController _tabController;

  List levelsList = [];

  Map<String, List<Map<String, dynamic>>> nutrientFoodItems =
  {}; // Store full food items

  Map<String, List<Map<String, dynamic>>> selectedItems = {};

  Map<String, double> nutrientProgress = {
    "Protein": 0.0,
    "Fat": 0.0,
    "Fiber": 0.0,
    "Carbohydrates": 0.0,
  };

  // Define a map for storing min values dynamically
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
  bool _isCalendarOpen =
  false; // New flag to prevent multiple calendar openings

  final FoodController childController = Get.find();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(_handleTabSelection);
    currentChild = childController.childId.value;

    _future = getLevelsByBMI();
    selectedDate = widget.selectedDate;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Only call fetchDateReport initially
      fetchDateReport();
      fetchFoodData("Protein", "P", _type);
    });
  }

  void _openCalender() {
    if (_isCalendarOpen) return; // Prevent multiple calls
    setState(() {
      _isCalendarOpen = true;
    });
    _selectDate().then((_) {
      setState(() {
        _isCalendarOpen = false; // Reset flag after calendar is closed
      });
    });
  }

  Future<void> _selectDate() async {
    final PlanController controller = Get.put(PlanController());
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime(2101),
    );
    if (picked != null && picked != selectedDate) {
      controller.clearMyFoods();
      setState(() {
        selectedDate = picked;
      });
      selectedItems = {};
      nutrientFoodItems = {};
      controller.clearMyFoods();
      _updateProgress();
      await fetchDateReport(); // Await to ensure sequential execution
      fetchFoodData("Protein", "P", _type);
      print("Selected Date: $selectedDate");
    }
  }

  Future<void> fetchDateReport() async {
    try {
      final PlanController childController = Get.find();
      currentDate = DateFormat('yyyy-MM-dd').format(selectedDate!);
      currentChild =
      widget.childId != "" ? widget.childId : childController.childId.value;

      print("📅 Current Date: $currentDate");
      print("👶 Current Child ID: $currentChild");

      List<Map<String, dynamic>> response =
      await Services.getDateWisePlan(currentChild, currentDate);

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
                response[0]["protein"]?["planned"] != null)
                ? double.tryParse(
                response[0]["protein"]["planned"].toString())
                ?.toInt() ??
                0
                : 0) /
                (double.tryParse(response[0]["protein"]["required"].toString())
                    ?.toInt() ??
                    1),
            "fiber": ((response.isNotEmpty &&
                response[0]["fiber"]?["planned"] != null)
                ? double.tryParse(
                response[0]["fiber"]["planned"].toString())
                ?.toInt() ??
                0
                : 0) /
                (double.tryParse(response[0]["fiber"]["required"].toString())
                    ?.toInt() ??
                    1),
            "carbs": ((response.isNotEmpty &&
                response[0]["carbs"]?["planned"] != null)
                ? double.tryParse(
                response[0]["carbs"]["planned"].toString())
                ?.toInt() ??
                0
                : 0) /
                (double.tryParse(response[0]["carbs"]["required"].toString())
                    ?.toInt() ??
                    1),
            "fat": ((response.isNotEmpty &&
                response[0]["fat"]?["planned"] != null)
                ? double.tryParse(response[0]["fat"]["planned"].toString())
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
      } else if (widget.first) {
        // Only open calendar on first load if response is empty
        _openCalender();
        print("🟠 API returned an empty data list");
      }
    } catch (e) {
      print("❌ Error fetching food data: $e");
    }
  }

  // bool OpenCalender = true;

  Widget _buildFoodList(String nutrient) {
    final PlanController controller = Get.put(PlanController());

    return GetBuilder<PlanController>(
      // ✅ Only one GetBuilder needed
      builder: (_) {
        return SingleChildScrollView(
          child: Column(
            children: [
              ListView.builder(
                shrinkWrap: true,
                physics:
                NeverScrollableScrollPhysics(), // Prevent nested scrolling issues
                itemCount: nutrientFoodItems[nutrient]?.length ?? 0,
                itemBuilder: (context, index) {
                  var foodItem = nutrientFoodItems[nutrient]![index];
                  // ✅ Check if food is already in the list
                  var existingFood = controller.myFoods.firstWhereOrNull(
                        (item) => item["_id"] == foodItem["_id"],
                  );

                  int count = (existingFood?["count"] as num?)?.toInt() ?? 0;

                  bool isSelected = count > 0;

                  return Padding(
                    padding: const EdgeInsets.all(10.0),
                    child: Container(
                        padding: EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardColor,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.black45, width: 0.5),
                          boxShadow: [
                            BoxShadow(
                              color: Theme.of(context)
                                  .scaffoldBackgroundColor
                                  .withOpacity(0.5),
                              blurRadius: 3,
                              spreadRadius: 2,
                              offset: Offset(3, 3),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(5.0),
                              child: Container(
                                height: 100,
                                width: 100,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(15),
                                ),
                                child: Image.network(
                                  Services.baseURL + foodItem["Image"],
                                  fit: BoxFit.fill,
                                  errorBuilder: (context, error, stackTrace) {
                                    return Image.asset('assets/profile.png',
                                        fit: BoxFit.fill);
                                  },
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 10,
                            ),
                            Expanded(
                              child: Row(
                                  mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          foodItem["foodName"],
                                          style: GoogleFonts.lato(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w600,
                                            color:
                                            Theme.of(context).primaryColor,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        // ✅ Nutrient Details
                                        _nutrientLabel("Protein",
                                            foodItem["proteinAmount"]),
                                        _nutrientLabel(
                                            "Fat", foodItem["fatAmount"]),
                                        _nutrientLabel(
                                            "Fiber", foodItem["fiberAmount"]),
                                        _nutrientLabel(
                                            "Carbs", foodItem["carbsAmount"]),
                                      ],
                                    ),
                                    Column(
                                      children: [
                                        Text(
                                          foodItem["quantity"] ?? "0 g",
                                          style: GoogleFonts.lato(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w500,
                                            color:
                                            Theme.of(context).primaryColor,
                                          ),
                                        ),
                                        SizedBox(
                                          height: 25,
                                        ),
                                        Row(
                                          mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                          children: [
                                            if (!isSelected)
                                              Transform.scale(
                                                scale: 1.5, // Bigger Checkbox
                                                child: Checkbox(
                                                  activeColor: Colors.black,
                                                  value: isSelected,
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                    BorderRadius.circular(
                                                        4),
                                                  ),
                                                  onChanged: (bool? value) {
                                                    if (value == true) {
                                                      // foodItem["count"] = 1;
                                                      controller.addMyFood(
                                                          {...foodItem});
                                                      _updateProgress();
                                                    }
                                                    controller
                                                        .update(); // Refresh UI
                                                  },
                                                ),
                                              ),
                                            if (isSelected) // ✅ Show quantity controls if selected
                                              Row(
                                                children: [
                                                  // 🔻 Remove (-) Button
                                                  Container(
                                                    height: 30,
                                                    width: 30,
                                                    decoration: BoxDecoration(
                                                      color:
                                                      Colors.red.shade200,
                                                      borderRadius:
                                                      BorderRadius.circular(
                                                          15),
                                                    ),
                                                    child: IconButton(
                                                      padding: EdgeInsets.zero,
                                                      icon: Icon(Icons.remove,
                                                          size: 18,
                                                          color: Colors.black),
                                                      onPressed: () {
                                                        controller.removeMyFood(
                                                            foodItem["_id"]);
                                                        _updateProgress();
                                                      },
                                                    ),
                                                  ),

                                                  SizedBox(width: 10),

                                                  // 🟢 Show Updated Count Dynamically
                                                  Text(
                                                    "$count",
                                                    style: GoogleFonts.lato(
                                                      fontSize: 16,
                                                      color: Theme.of(context)
                                                          .primaryColor,
                                                      fontWeight:
                                                      FontWeight.w600,
                                                    ),
                                                  ),

                                                  SizedBox(width: 10),

                                                  // 🔼 Add (+) Button
                                                  Container(
                                                    height: 30,
                                                    width: 30,
                                                    decoration: BoxDecoration(
                                                      color:
                                                      Colors.green.shade200,
                                                      borderRadius:
                                                      BorderRadius.circular(
                                                          15),
                                                    ),
                                                    child: IconButton(
                                                      padding: EdgeInsets.zero,
                                                      icon: Icon(Icons.add,
                                                          size: 18,
                                                          color: Colors.black),
                                                      onPressed: () {
                                                        controller.addMyFood(
                                                            {...foodItem});
                                                        _updateProgress();
                                                      },
                                                    ),
                                                  ),
                                                ],
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ]),
                            )
                          ],
                        )),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  DateTime selectedDate = DateTime.now();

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

  Future<void> fetchFoodData(
      String nutrient, String status, String type) async {
    try {
      String response = await Services.getfoodListByStatus(status, type);
      var data = jsonDecode(response); // Decode JSON response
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
    int age = widget.age;
    String gender = widget.gender;
    String bmi = widget.bmi;
    levelsList.clear();
    var data = await Services.getLevelsByBMI1(age, gender, bmi,currentChild);

    if (data.isNotEmpty) {
      setState(() {
        minValues["protein"] = parseMinValue(data[0]["Protein"]);
        minValues["fat"] = parseMinValue(data[0]["Fat"]);
        minValues["fiber"] = parseMinValue(data[0]["Fiber"]);
        minValues["carbs"] = parseMinValue(data[0]["Carbohydrates"]);});
    }

    return data;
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

  void _updateProgress() {
    final PlanController controller = Get.put(PlanController());
    setState(() {
      print("inside Update progress");
      print(controller.myFoods);

      for (var nutrient in ["protein", "fat", "fiber", "carbs"]) {
        double totalAmount = controller.myFoods.fold(0.0, (sum, item) {
          double nutrientAmount =
              double.tryParse(item["${nutrient}Amount"].toString()) ?? 0.0;

          int count = (item["count"] as num?)?.toInt() ?? 1; // ✅ Fixed

          return sum + (nutrientAmount * count);
        });

        double minValue =
        (minValues[nutrient] ?? 1.0).clamp(1.0, double.infinity);

        nutrientProgress[nutrient] =
        (totalAmount / minValue).isFinite ? totalAmount / minValue : 0.0;
      }
    });
  }

  // Function to create legend items
  Widget _buildLegendItem(Color color, String label) {
    return Row(
      children: [
        Container(
          height: 15,
          width: 15,
          decoration: BoxDecoration(
            color: color,
            shape:
            BoxShape.circle, // Optional: Makes it a dot instead of a square
          ),
        ),
        SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            color: Theme.of(context).primaryColor,
          ),
        ),
      ],
    );
  }

  // Reusable Widget for Nutrients
  Widget _nutrientLabel(String name, dynamic value) {
    return Text(
      "$name : ${value ?? 0} g",
      style: TextStyle(
        color: Theme.of(context).primaryColor,
        fontSize: 15,
        fontWeight: FontWeight.w500,
        // color: Colors.grey[800],
      ),
    );
  }


  void _showAddFoodDialog() {
    Navigator.push(
      context,
      MaterialPageRoute(
          builder: (context) => PlannedFoodSearchPage(
            age: widget.age,
            gender: widget.gender,
            bmi: widget.bmi,
            childId: widget.childId,
            selectedDate: selectedDate,
          )),
    );
  }

  Widget _buildMealSection(Map<String, dynamic> food) {
    return Card(
      color: Theme.of(context).cardColor,
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          children: [
            Padding(
              padding: const EdgeInsets.all(10.0),
              child: Container(
                height: 50,
                width: 50,
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(15)
                ),
                child: Image.network(
                  Services.baseURL + food["Image"],
                  fit: BoxFit.fill,
                  errorBuilder: (context, error, stackTrace) {
                    return Image.asset('assets/profile.png', fit: BoxFit.fill);
                  },
                ),
              ),
            ),
            SizedBox(
              width: 10,
            ),
            Expanded(
              child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          food["foodname"] != null
                              ? food["foodname"]
                              : food["foodName"],
                          style: GoogleFonts.lato(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context).primaryColor,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                    // Text(
                    //   "Quantity : ${food["count"].toString()}",
                    //   style: TextStyle(
                    //     color: Theme.of(context).primaryColor,
                    //   ),
                    // ),
                    Text(
                      food["quantity"].contains("(")
                          ? "Quantity: ${food["qty"]} "
                          : "Quantity: ${food["qty"]} ${RegExp(r'[a-zA-Z]+$').firstMatch(food["quantity"].toString())?.group(0) ?? '' }",
                      // : "Quantity: ${food["qty"]} ${food["quantity"].substring(food["quantity"].length - 2)}",
                      style: TextStyle(
                        color: Theme.of(context).primaryColor,
                      ),
                    ),
                  ]),
            )
          ],
        ),
      ),
    );
  }

  List<List<dynamic>> buildSegments(Map<String, double?> nutrientProgress) {
    double proteinEnd = (nutrientProgress["protein"] != null &&
        nutrientProgress["protein"]! < 0.99)
        ? nutrientProgress["protein"]! * 0.33
        : 0.33;

    double carbsEnd =
    (nutrientProgress["carbs"] != null && nutrientProgress["carbs"]! < 0.99)
        ? nutrientProgress["carbs"]! * 0.17
        : 0.17;

    double fiberEnd =
    (nutrientProgress["fiber"] != null && nutrientProgress["fiber"]! < 0.99)
        ? nutrientProgress["fiber"]! * 0.33
        : 0.33;

    double fatEnd =
    (nutrientProgress["fat"] != null && nutrientProgress["fat"]! < 0.99)
        ? nutrientProgress["fat"]! * 0.17
        : 0.17;

    double start = 0.0;

    return [
      [start, start += proteinEnd, Colors.red.shade400],
      [start, start += fatEnd, Colors.orange.shade400],
      [start, start += carbsEnd, Colors.blue.shade400],
      [start, start += fiberEnd, Colors.purple.shade400],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final PlanController controller = Get.put(PlanController());

    return SafeArea(
      bottom: true,
      top: true,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,

        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Text(
                        "Selected Date: ",
                        style: TextStyle(fontWeight: FontWeight.w500),
                      ),
                      Text(
                        DateFormat('EEE, MMM d, yyyy').format(selectedDate),
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.teal),
                      )
                    ],
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.calendar_month,
                      color: Theme.of(context).primaryColor,
                    ),
                    onPressed: _selectDate,
                  )
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(
                  left: 10.0, right: 10.0, top: 10.0, bottom: 5),
              child: Container(
                decoration: BoxDecoration(
                    color: Theme.of(context).primaryColor.withOpacity(0.2),
                    // border: Border.all(
                    //   color:Colors.black,
                    //   width: 1
                    // ),
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                          spreadRadius: 2,
                          blurRadius: 1,
                          offset: Offset(2, 2),
                          color: Theme.of(context).cardColor.withOpacity(0.5))
                    ]),
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 10, right: 10),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.start,
                          children: [
                            Text(
                              "Nutrient Intake",
                              style: TextStyle(
                                  color: Theme.of(context).primaryColor,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        height: 5,
                      ),
                      Container(
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardColor,
                          borderRadius: BorderRadius.circular(16),
                          // border: Border.all(
                          //     color: Theme.of(context).primaryColor,
                          //     width: 1
                          // )
                        ),
                        child: Padding(
                          // padding: const EdgeInsets.only(left: 20, right: 10),
                          padding: const EdgeInsets.all(20.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              HalfCircleProgressBar(
                                value: _calculateOverallProgress() *
                                    100, // Assuming value expected in 0–100
                                segments: buildSegments(nutrientProgress),
                              ),
                              Container(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.start,
                                  crossAxisAlignment: CrossAxisAlignment
                                      .start, // Distributes items evenly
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
                              )
                            ],
                          ),
                        ),
                      ),
                      SizedBox(
                        height: 15,
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              color: Theme.of(context).cardColor,
                              borderRadius: BorderRadius.circular(16),
                              // border: Border.all(
                              //   color: Theme.of(context).primaryColor,
                              //   width: 1
                              // )
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(14.0),
                              child: Column(
                                children: [
                                  _buildLegendItem(
                                      Colors.red.shade400, "Protein"),
                                  SizedBox(
                                    height: 10,
                                  ),
                                  Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      SizedBox(
                                        height:
                                        MediaQuery.of(context).size.width *
                                            0.14,
                                        width: MediaQuery.of(context).size.width *
                                            0.14,
                                        child: CircularProgressIndicator(
                                          value: (nutrientProgress["protein"] ??
                                              0.0)
                                              .clamp(0.0,
                                              1.0), // Ensure it's within 0 to 1
                                          backgroundColor: Colors.grey[300],
                                          strokeWidth: 5,
                                          valueColor:
                                          AlwaysStoppedAnimation<Color>(
                                              Colors.red.shade400),
                                        ),
                                      ),
                                      Text(
                                        (nutrientProgress["protein"] ?? 0.0) > 1.0
                                            ? "✔"
                                            : "${((nutrientProgress["protein"] ?? 0.0) * 100).toStringAsFixed(1)}%",
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.red.shade400,
                                            fontWeight: FontWeight.w600),
                                      )
                                    ],
                                  ),
                                  SizedBox(
                                    height: 10,
                                  ),
                                  (minValues["protein"]! *
                                      (nutrientProgress["protein"] ??
                                          0))
                                      .ceil() !=
                                      0
                                      ? Row(children: [
                                    Text(
                                        (minValues["protein"]! *
                                            (nutrientProgress[
                                            "protein"] ??
                                                0))
                                            .ceil()
                                            .toString(),
                                        style: TextStyle(fontSize: 15)),
                                    Text("/",
                                        style: TextStyle(fontSize: 15)),
                                    Text(
                                        minValues["protein"] != null
                                            ? "${minValues["protein"]?.ceil().toString()} g"
                                            : "N/A",
                                        style: TextStyle(fontSize: 15)),
                                  ])
                                      : Row(children: [
                                    Text(
                                        minValues["protein"] != null
                                            ? "${minValues["protein"]?.ceil().toString()} g"
                                            : "N/A",
                                        style: TextStyle(fontSize: 15)),
                                  ]),
                                ],
                              ),
                            ),
                          ),
                          Container(
                            decoration: BoxDecoration(
                              color: Theme.of(context).cardColor,
                              borderRadius: BorderRadius.circular(16),
                              // border: Border.all(
                              //     color: Theme.of(context).primaryColor,
                              //     width: 1
                              // )
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(14.0),
                              child: Column(
                                children: [
                                  _buildLegendItem(Colors.orange.shade400, "Fat"),
                                  SizedBox(
                                    height: 10,
                                  ),
                                  Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      SizedBox(
                                        height:
                                        MediaQuery.of(context).size.width *
                                            0.14,
                                        width: MediaQuery.of(context).size.width *
                                            0.14,
                                        child: CircularProgressIndicator(
                                          value: (nutrientProgress["fat"] ?? 0.0)
                                              .clamp(0.0,
                                              1.0), // Ensure it's within 0 to 1
                                          backgroundColor: Colors.grey[300],
                                          strokeWidth: 5,
                                          valueColor:
                                          AlwaysStoppedAnimation<Color>(
                                              Colors.orange.shade400),
                                        ),
                                      ),
                                      Text(
                                        (nutrientProgress["fat"] ?? 0.0) > 1.0
                                            ? "✔"
                                            : "${((nutrientProgress["fat"] ?? 0.0) * 100).toStringAsFixed(1)}%",
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.orange.shade400,
                                            fontWeight: FontWeight.w600),
                                      ),
                                    ],
                                  ),
                                  SizedBox(
                                    height: 10,
                                  ),
                                  (minValues["fat"]! *
                                      (nutrientProgress["fat"] ?? 0))
                                      .ceil() !=
                                      0
                                      ? Row(children: [
                                    Text(
                                        (minValues["fat"]! *
                                            (nutrientProgress["fat"] ??
                                                0))
                                            .ceil()
                                            .toString(),
                                        style: TextStyle(fontSize: 15)),
                                    Text("/",
                                        style: TextStyle(fontSize: 15)),
                                    Text(
                                        minValues["fat"] != null
                                            ? "${minValues["fat"]?.ceil().toString()} g"
                                            : "N/A",
                                        style: TextStyle(fontSize: 15)),
                                  ])
                                      : Row(children: [
                                    Text(
                                        minValues["fat"] != null
                                            ? "${minValues["fat"]?.ceil().toString()} g"
                                            : "N/A",
                                        style: TextStyle(fontSize: 15)),
                                  ]),
                                ],
                              ),
                            ),
                          ),
                          Container(
                            decoration: BoxDecoration(
                              color: Theme.of(context).cardColor,
                              borderRadius: BorderRadius.circular(16),
                              // border: Border.all(
                              //     color: Theme.of(context).primaryColor,
                              //     width: 1
                              // )
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(14.0),
                              child: Column(
                                children: [
                                  _buildLegendItem(Colors.blue.shade400, "Carbs"),
                                  SizedBox(
                                    height: 10,
                                  ),
                                  Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      SizedBox(
                                        height:
                                        MediaQuery.of(context).size.width *
                                            0.14,
                                        width: MediaQuery.of(context).size.width *
                                            0.14,
                                        child: CircularProgressIndicator(
                                          value: (nutrientProgress["carbs"] ??
                                              0.0)
                                              .clamp(0.0,
                                              1.0), // Ensure it's within 0 to 1
                                          backgroundColor: Colors.grey[300],
                                          strokeWidth: 5,
                                          valueColor:
                                          AlwaysStoppedAnimation<Color>(
                                              Colors.blue.shade400),
                                        ),
                                      ),
                                      Text(
                                        (nutrientProgress["carbs"] ?? 0.0) > 1.0
                                            ? "✔"
                                            : "${((nutrientProgress["carbs"] ?? 0.0) * 100).toStringAsFixed(1)}%",
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.blue.shade400,
                                            fontWeight: FontWeight.w600),
                                      ),
                                    ],
                                  ),
                                  SizedBox(
                                    height: 10,
                                  ),
                                  (minValues["carbs"]! *
                                      (nutrientProgress["carbs"] ??
                                          0))
                                      .ceil() !=
                                      0
                                      ? Row(children: [
                                    Text(
                                        (minValues["carbs"]! *
                                            (nutrientProgress[
                                            "carbs"] ??
                                                0))
                                            .ceil()
                                            .toString(),
                                        style: TextStyle(fontSize: 15)),
                                    Text("/",
                                        style: TextStyle(fontSize: 15)),
                                    Text(
                                        minValues["carbs"] != null
                                            ? "${minValues["carbs"]?.ceil().toString()} g"
                                            : "N/A",
                                        style: TextStyle(fontSize: 15)),
                                  ])
                                      : Row(children: [
                                    Text(
                                        minValues["carbs"] != null
                                            ? "${minValues["carbs"]?.ceil().toString()} g"
                                            : "N/A",
                                        style: TextStyle(fontSize: 15)),
                                  ]),
                                ],
                              ),
                            ),
                          ),
                          Container(
                            decoration: BoxDecoration(
                              color: Theme.of(context).cardColor,
                              borderRadius: BorderRadius.circular(16),
                              // border: Border.all(
                              //     color: Theme.of(context).primaryColor,
                              //     width: 1
                              // )
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(14.0),
                              child: Column(
                                children: [
                                  _buildLegendItem(
                                      Colors.purple.shade400, "Fiber"),
                                  SizedBox(
                                    height: 10,
                                  ),
                                  Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      SizedBox(
                                        height:
                                        MediaQuery.of(context).size.width *
                                            0.14,
                                        width: MediaQuery.of(context).size.width *
                                            0.14,
                                        child: CircularProgressIndicator(
                                          value: (nutrientProgress["fiber"] ??
                                              0.0)
                                              .clamp(0.0,
                                              1.0), // Ensure it's within 0 to 1
                                          backgroundColor: Colors.grey[300],
                                          strokeWidth: 5,
                                          valueColor:
                                          AlwaysStoppedAnimation<Color>(
                                              Colors.purple.shade400),
                                        ),
                                      ),
                                      Text(
                                        (nutrientProgress["fiber"] ?? 0.0) > 1.0
                                            ? "✔"
                                            : "${((nutrientProgress["fiber"] ?? 0.0) * 100).toStringAsFixed(1)}%",
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.purple.shade400,
                                            fontWeight: FontWeight.w600),
                                      ),
                                    ],
                                  ),
                                  SizedBox(
                                    height: 10,
                                  ),
                                  (minValues["fiber"]! *
                                      (nutrientProgress["fiber"] ??
                                          0))
                                      .ceil() !=
                                      0
                                      ? Row(children: [
                                    Text(
                                        (minValues["fiber"]! *
                                            (nutrientProgress[
                                            "fiber"] ??
                                                0))
                                            .ceil()
                                            .toString(),
                                        style: TextStyle(fontSize: 15)),
                                    Text("/",
                                        style: TextStyle(fontSize: 15)),
                                    Text(
                                        minValues["fiber"] != null
                                            ? "${minValues["fiber"]?.ceil().toString()} g"
                                            : "N/A",
                                        style: TextStyle(fontSize: 15)),
                                  ])
                                      : Row(children: [
                                    Text(
                                        minValues["fiber"] != null
                                            ? "${minValues["fiber"]?.ceil().toString()} g"
                                            : "N/A",
                                        style: TextStyle(fontSize: 15)),
                                  ]),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            controller.myFoods.isNotEmpty
                ? Expanded(
              child: ListView(
                children: controller.myFoods
                    .map((meal) => _buildMealSection(meal))
                    .toList(),
              ),
            )
                : Expanded(
              child: Center(
                child: Text("No Plans found Try Create Plan "),
              ),
            ),
            controller.myFoods.isEmpty
                ? Padding(
                padding: const EdgeInsets.all(12.0),
                child: GestureDetector(
                  onTap: () {
                    _showAddFoodDialog();
                  },
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Material(
                      elevation: 8,
                      color: Colors.green,
                      child: SizedBox(
                        height: 60,
                        child: Center(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.save),
                              SizedBox(width: 10),
                              Text(
                                "Create Plan",
                                style: TextStyle(
                                    color: Colors.white, fontSize: 18),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ))
                : Padding(
                padding: const EdgeInsets.all(12.0),
                child: GestureDetector(
                  onTap: () {
                    _showAddFoodDialog();
                  },
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Material(
                      elevation: 8,
                      color: Colors.blue,
                      child: SizedBox(
                        height: 60,
                        child: Center(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.edit),
                              SizedBox(width: 10),
                              Text(
                                "Change Plan",
                                style: TextStyle(
                                    color: Colors.white, fontSize: 18),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ))
          ],
        ),
      ),
    );
  }
}
