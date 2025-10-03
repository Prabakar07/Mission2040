import 'dart:async';
import 'dart:convert';
import 'package:dietplanner/BottomNavigation/BottomNavigation.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:get/get_state_manager/src/simple/get_state.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import '../GetX/GetXController.dart';
import '../Services/Services.dart';

class ProteinPage extends StatefulWidget {
  final int age;
  final String gender;
  final String bmi;
  final String childId;
  final int currentIndex;
  const ProteinPage({
    super.key,
    required this.age,
    required this.gender,
    required this.bmi,
    required this.childId,
    this.currentIndex = 0, // default value
  });

  @override
  State<ProteinPage> createState() => _ProteinPageState();
}

class _ProteinPageState extends State<ProteinPage> with SingleTickerProviderStateMixin {
  final FoodController childController = Get.find();

  bool isPlanned = false;
  double defaultProtein = 0.0;
  late ScrollController _scrollController;

  bool _isBottomVisible = true;

  Timer? _idleTimer;

  TextEditingController searchController = TextEditingController();
  List<String> recentSearches = [];
  List<Map<String, dynamic>> searchResults = [];
  bool isSearching = false;
  bool isLoad = false;
  late TabController tabController;
  bool isLoadingFood = false;

  late Future<List<dynamic>> _future;

  late Future<List<Map<String, dynamic>>> weekFuture;
  late TabController _tabController;

  List levelsList = [];
  List week = [];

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

  DateTime? selectedDate = DateTime.now(); // Stores the tapped date

  //  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _scrollController.addListener(_handleScroll);
    currentChild = childController.childId.value;
    _tabController = TabController(length: 1, vsync: this);
    _future = getLevelsByBMI();
    print("childController "+ childController.toString());
    print("isProteinIntake "+ childController.isProteinIntake.toString());
    print("isProteinIntake "+ childController.isProteinIntake.toString());
    // Use addPostFrameCallback to ensure widget is built before fetching data
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // Fetch data and wait for it to complete
      await fetchDateReport();
      await fetchFoodData("Protein", "P", _type);

      // Only show popup after data is fetched and if protein intake is not set
      if (!childController.isProteinIntake.value) {
        _showProteinPopup();
      }
    });
  }

  Future<void> fetchDateReport() async {
    try {
      isLoadingFood = true;
      final FoodController childController = Get.find();
      currentDate = DateFormat('yyyy-MM-dd').format(selectedDate!);
      currentChild =
      widget.childId != "" ? widget.childId : childController.childId.value;
      // childController.childId.value;

      print("📅 Current Date: $currentDate");
      print("👶 Current Child ID: $currentChild");

      List<Map<String, dynamic>> response =
      await Services.getDateWiseReport(currentChild, currentDate);

      if (response.isNotEmpty) {
        childController.clearMyFoods();
        print("🟢 API Data Found: ${response}");

        // Extract food items
        List<Map<String, dynamic>> foodItems =
        List<Map<String, dynamic>>.from(response[0]["food"]);

        // Extract required and achieved values safely
        setState(() {
          // Set defaultProtein from API response
          defaultProtein = double.tryParse(response[0]["protein"]?["required"]?.toString() ?? "0") ?? 0.0;
          minValues = {
            "protein": defaultProtein, // Ensure minValues is synced with defaultProtein
            "fiber": double.tryParse(response[0]["fiber"]?["required"]?.toString() ?? "0") ?? 0.0,
            "carbs": double.tryParse(response[0]["carbs"]?["required"]?.toString() ?? "0") ?? 0.0,
            "fat": double.tryParse(response[0]["fat"]?["required"]?.toString() ?? "0") ?? 0.0,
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

          // Update selected foods in controller
          childController.addMyFoodsFromAPI(foodItems);
          foodList = foodItems;
        });

        List<String> nutrientTypes = ["protein", "fiber", "carbs", "fat"];

        // ✅ Ensure `selectedItems` has keys before modifying
        for (var nutrient in nutrientTypes) {
          if (!selectedItems.containsKey(nutrient)) {
            selectedItems[nutrient] = [];
          }
        }

        // ✅ Loop through food items to update `selectedItems`
        for (var foodItem in foodItems) {
          String nutrient = foodItem[
          "nutrient"]; // Get the actual nutrient type from foodItem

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
        isLoadingFood = false;
      } else {
        print("🟠 API returned an empty data list");
        var bmiData = await getLevelsByBMI();
        setState(() {
          defaultProtein = minValues["protein"] ?? 0.0; // Fallback to minValues
        });
      }
    } catch (e) {
      print("❌ Error fetching food data: $e");
      var bmiData = await getLevelsByBMI();
      setState(() {
        defaultProtein = minValues["protein"] ?? 0.0; // Fallback to minValues
      });
    }
  }

  Widget _buildProteinPopupContent(
      TextEditingController goalController,
      TextEditingController suggestedController,
      ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          "Protein Intake Setup",
          style: TextStyle(
            color: Colors.greenAccent,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 20),
        TextField(
          controller: suggestedController,
          readOnly: true,
          style: TextStyle(color: Colors.white),
          decoration: InputDecoration(
            labelText: "Suggested Protein (g)",
            labelStyle: TextStyle(color: Colors.greenAccent),
            filled: true,
            fillColor: Colors.grey[900],
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
        SizedBox(height: 12),
        TextField(
          controller: goalController,
          keyboardType: TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
          ],
          style: TextStyle(color: Colors.white),
          decoration: InputDecoration(
            labelText: "Enter Your Target Goal (g)",
            labelStyle: TextStyle(color: Colors.greenAccent),
            filled: true,
            fillColor: Colors.grey[900],
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
        SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: Colors.greenAccent),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () {
                  Navigator.of(context).pop("cancelled");
                },
                child: Text("Cancel", style: TextStyle(color: Colors.greenAccent)),
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.greenAccent,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () async {
                  final goal = goalController.text;
                  if (goal.isEmpty || double.tryParse(goal) == null || double.parse(goal) <= 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text("Please enter a valid protein goal")),
                    );
                    return;
                  }

                  setState(() => isLoadingFood = true);
                  await Services.updateProteinValue(
                    widget.childId != "" ? widget.childId : childController.childId.value,
                    double.parse(goal),
                  );
                  await Services.updateProteinTarget(
                    widget.childId != "" ? widget.childId : childController.childId.value,
                  );
                  childController.markProteinIntakeAsTrue();
                  print("User Goal: $goal");
                  Navigator.of(context).pop("submitted");
                  await getLevelsByBMI();
                  await fetchDateReport();
                  await fetchFoodData("Protein", "P", _type);
                  setState(() => isLoadingFood = false);
                },
                child: Text("Submit"),
              ),
            ),
          ],
        ),
        SizedBox(height: 20),
      ],
    );
  }


  void _showProteinPopup() {
    final TextEditingController goalController = TextEditingController();
    final double? suggestedProtein = defaultProtein;
    final TextEditingController suggestedController = TextEditingController(
      text: suggestedProtein != null && suggestedProtein > 0 ? suggestedProtein.toStringAsFixed(1) : "0.0",
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.black,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          top: 20,
          left: 20,
          right: 20,
        ),
        child: _buildProteinPopupContent(goalController, suggestedController),
      ),
    ).then((value) async {
      if (value != "submitted") {
        // Trigger cancel logic automatically if dismissed
        final goal = defaultProtein;
        setState(() => isLoadingFood = true);
        await Services.updateProteinValue(
          widget.childId != "" ? widget.childId : childController.childId.value,
          goal,
        );
        await Services.updateProteinTarget(
          widget.childId != "" ? widget.childId : childController.childId.value,
        );
        childController.markProteinIntakeAsTrue();
        print("User Goal (Dismissed): $goal");
        await getLevelsByBMI();
        await fetchDateReport();
        await fetchFoodData("Protein", "P", _type);
        setState(() => isLoadingFood = false);
      }
    });
  }


  void _handleScroll() {
    if (_scrollController.hasClients) {
      if (_scrollController.position.isScrollingNotifier.value) {
        // User is actively scrolling
        if (_isBottomVisible) {
          setState(() => _isBottomVisible = false);
        }

        _idleTimer?.cancel(); // Cancel previous timer
        _idleTimer = Timer(const Duration(milliseconds: 400), () {
          if (!_isBottomVisible) {
            setState(() => _isBottomVisible = true);
          }
        });
      }
    }
  }

  Future<void> fetchFoodData(String nutrient, String status, String type) async {
    try {
      isLoadingFood = true;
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
          isLoadingFood = false;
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
    final FoodController childController = Get.find();
    int age = widget.age ?? childController.age.value;
    String gender = widget.gender ?? childController.gender.value;
    String bmi = widget.bmi ?? childController.bmi.value;
    print("Entering into levels of BMI: age=$age, gender=$gender, bmi=$bmi");
    levelsList.clear();

    try {
      var data = await Services.getLevelsByBMI1(age, gender, bmi,currentChild);

      if (data.isNotEmpty) {
        setState(() {
          minValues["protein"] = parseMinValue(data[0]["Protein"]);
          minValues["fat"] = parseMinValue(data[0]["Fat"]);
          minValues["fiber"] = parseMinValue(data[0]["Fiber"]);
          minValues["carbs"] = parseMinValue(data[0]["Carbohydrates"]);});
      }

      return data;

    } catch (e) {
      print("Error fetching BMI levels: $e");

      // Optional: Retry after a short delay
      await Future.delayed(Duration(seconds: 2));
      print("Retrying getLevelsByBMI...");
      return await getLevelsByBMI(); // Retry call
    }
  }

  double _calculateOverallProgress() {
    return double.tryParse(
        (nutrientProgress["protein"] != null
            ? (nutrientProgress["protein"]! < 0.99
            ? nutrientProgress["protein"]! * 0.33
            : 0.33)
            : 0).toStringAsFixed(2)
    )! +
        double.tryParse(
            (nutrientProgress["carbs"] != null
                ? (nutrientProgress["carbs"]! < 0.99
                ? nutrientProgress["carbs"]! * 0.17
                : 0.17)
                : 0).toStringAsFixed(2)
        )!
        +
        double.tryParse(
            (nutrientProgress["fiber"] != null
                ? (nutrientProgress["fiber"]! < 0.99
                ? nutrientProgress["fiber"]! * 0.33
                : 0.33)
                : 0).toStringAsFixed(2)
        )! +
        double.tryParse(
            (nutrientProgress["fat"] != null
                ? (nutrientProgress["fat"]! < 0.99 ? nutrientProgress["fat"]! *
                0.17 : 0.17)
                : 0).toStringAsFixed(2)
        )!;
  }

  Future<void> _searchFood(String query) async {
    if (query.isEmpty) return;

    setState(() {
      isLoad = true;
      isSearching = true;
    });

    final url = Uri.parse('http://92.205.109.210:8038/food/getFoodByName');
    final headers = {"Content-Type": "application/json; charset=utf-8"};
    final body = jsonEncode({"searchfood": query});

    // Set timeout fallback to show "No result found" after 10 seconds
    Future.delayed(const Duration(seconds: 10), () {
      if (mounted && isLoad && searchResults.isEmpty) {
        setState(() {
          isLoad = false;
        });
      }
    });

    try {
      final response = await http.post(url, headers: headers, body: body);
      print("Status: ${response.statusCode}");
      print("Body: ${response.body}");

      if (response.statusCode == 200) {
        final result = jsonDecode(utf8.decode(response.bodyBytes));
        final data = result["data"] ?? [];

        setState(() {
          searchResults = List<Map<String, dynamic>>.from(data);
          isLoad = false;

          if (!recentSearches.contains(query)) {
            recentSearches.insert(0, query);
          }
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
  void dispose() {
    _scrollController.removeListener(_handleScroll);
    _scrollController.dispose();
    _tabController.dispose();
    _idleTimer?.cancel();
    super.dispose();
  }

  Widget _buildFoodList(String nutrient) {
    final FoodController controller = Get.put(FoodController());

    return GetBuilder<FoodController>( // ✅ Only one GetBuilder needed
      builder: (_) {
        if (isLoadingFood) {
          return Center(
            child: LoadingAnimationWidget.fourRotatingDots(
              color: Colors.white,
              size: 50,
            ),
          );
        }
        return ListView.builder(
          // controller: controller1,
          // shrinkWrap: true,
          physics: NeverScrollableScrollPhysics(),
          // Prevent nested scrolling issues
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
              padding: const EdgeInsets.symmetric(horizontal: 16.0,vertical: 5),
              child: Container(
                  padding: EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: Theme
                        .of(context)
                        .cardColor,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.black45, width: 0.5),
                    boxShadow: [
                      BoxShadow(
                        color: Theme
                            .of(context)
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
                              borderRadius: BorderRadius.circular(15)
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(20.0),
                            child: Image.network(
                              Services.baseURL + foodItem["Image"],
                              fit: BoxFit.fill,
                              errorBuilder: (context, error, stackTrace) {
                                return Image.asset(
                                    'assets/profile.png', fit: BoxFit.fill);
                              },
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 10,),
                      Expanded(
                        child: Row(
                            mainAxisAlignment: MainAxisAlignment
                                .spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment
                                    .start,
                                children: [
                                  Text(
                                    foodItem["foodName"],
                                    style: GoogleFonts.lato(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w600,
                                      color: Theme
                                          .of(context)
                                          .primaryColor,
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
                                      color: Theme
                                          .of(context)
                                          .primaryColor,
                                    ),
                                  ),
                                  SizedBox(height: 25,),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment
                                        .spaceBetween,
                                    children: [
                                      if (!isSelected)
                                        Transform.scale(
                                          scale: 1.5, // Bigger Checkbox
                                          child: Checkbox(
                                            activeColor: Colors.black,
                                            value: isSelected,
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius
                                                  .circular(4),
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
                                                color: Colors.red
                                                    .shade200,
                                                borderRadius: BorderRadius
                                                    .circular(15),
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
                                                color: Theme
                                                    .of(context)
                                                    .primaryColor,
                                                fontWeight: FontWeight
                                                    .w600,
                                              ),
                                            ),

                                            SizedBox(width: 10),

                                            // 🔼 Add (+) Button
                                            Container(
                                              height: 30,
                                              width: 30,
                                              decoration: BoxDecoration(
                                                color: Colors.green
                                                    .shade200,
                                                borderRadius: BorderRadius
                                                    .circular(15),
                                              ),
                                              child: IconButton(
                                                padding: EdgeInsets.zero,
                                                icon: Icon(
                                                    Icons.add, size: 18,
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
                            ]
                        ),
                      )
                    ],
                  )
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildSearchFoodList() {
    final FoodController controller = Get.put(FoodController());

    return GetBuilder<FoodController>( // ✅ Only one GetBuilder needed
      builder: (_) {
        return SingleChildScrollView(
          child: Column(
            children: [
              ListView.builder(
                shrinkWrap: true,
                physics: NeverScrollableScrollPhysics(),
                // Prevent nested scrolling issues
                itemCount: searchResults?.length ?? 0,
                itemBuilder: (context, index) {
                  var foodItem = searchResults![index];
                  // ✅ Check if food is already in the list
                  var existingFood = controller.myFoods.firstWhereOrNull(
                        (item) => item["_id"] == foodItem["_id"],
                  );

                  int count = (existingFood?["count"] as num?)?.toInt() ?? 0;


                  bool isSelected = count > 0;

                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10.0,vertical: 5),
                    child: Container(
                        padding: EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Theme
                              .of(context)
                              .cardColor,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.black45, width: 0.5),
                          boxShadow: [
                            BoxShadow(
                              color: Theme
                                  .of(context)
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
                              padding: const EdgeInsets.all(15.0),
                              child: Container(
                                height: 100,
                                width: 100,
                                decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(15)
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(20.0),
                                  child: Image.network(
                                    Services.baseURL + foodItem["Image"],
                                    fit: BoxFit.fill,
                                    errorBuilder: (context, error, stackTrace) {
                                      return Image.asset(
                                          'assets/profile.png', fit: BoxFit.fill);
                                    },
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(width: 10,),
                            Expanded(
                              child: Row(
                                  mainAxisAlignment: MainAxisAlignment
                                      .spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment
                                          .start,
                                      children: [
                                        Text(
                                          foodItem["foodName"],
                                          style: GoogleFonts.lato(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w600,
                                            color: Theme
                                                .of(context)
                                                .primaryColor,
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
                                            color: Theme
                                                .of(context)
                                                .primaryColor,
                                          ),
                                        ),
                                        SizedBox(height: 25,),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment
                                              .spaceBetween,
                                          children: [
                                            if (!isSelected)
                                              Transform.scale(
                                                scale: 1.5, // Bigger Checkbox
                                                child: Checkbox(
                                                  activeColor: Colors.black,
                                                  value: isSelected,
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius: BorderRadius
                                                        .circular(4),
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
                                                      color: Colors.red
                                                          .shade200,
                                                      borderRadius: BorderRadius
                                                          .circular(15),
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
                                                      color: Theme
                                                          .of(context)
                                                          .primaryColor,
                                                      fontWeight: FontWeight
                                                          .w600,
                                                    ),
                                                  ),

                                                  SizedBox(width: 10),

                                                  // 🔼 Add (+) Button
                                                  Container(
                                                    height: 30,
                                                    width: 30,
                                                    decoration: BoxDecoration(
                                                      color: Colors.green
                                                          .shade200,
                                                      borderRadius: BorderRadius
                                                          .circular(15),
                                                    ),
                                                    child: IconButton(
                                                      padding: EdgeInsets.zero,
                                                      icon: Icon(
                                                          Icons.add, size: 18,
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
                                  ]
                              ),
                            )
                          ],
                        )
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _nutrientLabel(String name, dynamic value) {
    return Text(
      "$name : ${value ?? 0} g",
      style: TextStyle(
        color: Theme
            .of(context)
            .primaryColor,
        fontSize: 15,
        fontWeight: FontWeight.w500,
        // color: Colors.grey[800],
      ),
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

          int count = (item["count"] as num?)?.toInt() ?? 1; // ✅ Fixed

          return sum + (nutrientAmount * count);
        });

        double minValue = (minValues[nutrient] ?? 1.0).clamp(
            1.0, double.infinity);

        nutrientProgress[nutrient] = (totalAmount / minValue).isFinite
            ? totalAmount / minValue
            : 0.0;
      }
    });
  }


  List<List<dynamic>> buildSegments(Map<String, double?> nutrientProgress) {
    double proteinEnd = (nutrientProgress["protein"] != null && nutrientProgress["protein"]! < 0.99)
        ? nutrientProgress["protein"]! * 0.33
        : 0.33;

    double carbsEnd = (nutrientProgress["carbs"] != null && nutrientProgress["carbs"]! < 0.99)
        ? nutrientProgress["carbs"]! * 0.17
        : 0.17;

    double fiberEnd = (nutrientProgress["fiber"] != null && nutrientProgress["fiber"]! < 0.99)
        ? nutrientProgress["fiber"]! * 0.33
        : 0.33;

    double fatEnd = (nutrientProgress["fat"] != null && nutrientProgress["fat"]! < 0.99)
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
          "${label}   -",
          style: TextStyle(
            color: Theme.of(context).primaryColor,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final FoodController controller = Get.find(); // Get controller instance
    return SafeArea(
      bottom: true,
      top: true,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          leading: IconButton(
              onPressed: () async {
                await Get.offAll(
                      () => BottomNavigation(
                        index: widget.currentIndex,
                    age: int.tryParse(widget.age.toString()) ?? 0,
                    gender: widget.gender,
                    bmi: widget.bmi,
                    childId: widget.childId,
                  ),
                  duration: const Duration(milliseconds: 600),
                  transition: Transition.rightToLeft,
                );
              },
              icon: Icon(
                CupertinoIcons.back,
                size: 20,
                color: Colors.white,
              )),
          title: TextField(
            controller: searchController,
            style: const TextStyle(color: Colors.white),
            onChanged: (value) {
              _searchFood(value.trim()); // 🔍 Call on every change
              setState(() {}); // To update the suffixIcon
              if (value.isEmpty) {
                _clearSearch();
              }
            },
            decoration: InputDecoration(
              hintText: "Search food...",
              hintStyle: const TextStyle(color: Colors.white70),
              suffixIcon: searchController.text.isNotEmpty
                  ? IconButton(
                icon: const Icon(Icons.clear, color: Colors.white),
                onPressed: () {
                  _clearSearch();
                  setState(() {});
                },
              )
                  : IconButton(
                icon: const Icon(Icons.search, color: Colors.white),
                onPressed: () {
                  _searchFood(searchController.text.trim());
                },
              ),
              border: InputBorder.none,
            ),
          ),
        ),
        body: WillPopScope(
          onWillPop: ()async {
            await Get.offAll(
                  () => BottomNavigation(
                    index: widget.currentIndex,
                    age: int.tryParse(widget.age.toString()) ?? 0,
                gender: widget.gender,
                bmi: widget.bmi,
                childId: widget.childId,
              ),
              duration: const Duration(milliseconds: 600),
              transition: Transition.rightToLeft,
            );
            return false; // prevent default back behavior since navigation is already handled
          },
          child: Stack(
            children: [
              Column(
                children: [
                  Expanded(
                    child: NestedScrollView(
                        controller: _scrollController,
                        headerSliverBuilder: (context, innerBoxIsScrolled) {
                          return [
                            SliverAppBar(
                              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                              floating: false,
                              pinned: true,
                              toolbarHeight: 150,
                              expandedHeight: 150,
                              automaticallyImplyLeading: false, // 👈 ADD THIS LINE
                              flexibleSpace: FlexibleSpaceBar(
                                background: Padding(
                                  padding: const EdgeInsets.only(left: 10, right: 10),
                                  child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        // SizedBox(height: 10),
                                        Text(
                                          "Protein Intake",
                                          style:TextStyle(
                                              color: Theme.of(context).primaryColor,
                                              fontSize: 18, fontWeight: FontWeight.bold),
                                        ),
                                        SizedBox(height: 12),
                                        Padding(
                                          // padding: const EdgeInsets.only(left: 20, right: 10),
                                          padding: const EdgeInsets.all(10.0),
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                                            crossAxisAlignment: CrossAxisAlignment.center,
                                            children: [
                                              Column(
                                                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                                children: [
                                                  Stack(
                                                    alignment: Alignment.center,
                                                    children: [
                                                      SizedBox(
                                                        height: 90,
                                                        width: 90,
                                                        child: CircularProgressIndicator(
                                                          value:  (nutrientProgress["protein"] ?? 0.0)?.clamp(0.0, 1.0),
                                                          backgroundColor:
                                                          Theme.of(context).primaryColor.withOpacity(0.2),
                                                          strokeWidth: 8,
                                                          valueColor: AlwaysStoppedAnimation<Color>(
                                                              Colors.green.shade400),
                                                        ),
                                                      ),
                                                      SizedBox(
                                                        height: 5,
                                                      ),
                                                      Text(
                                                        (nutrientProgress["protein"] ?? 0.0) > 1.0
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

                                                ],
                                              ),

                                              Container(
                                                child: Column(
                                                  mainAxisAlignment: MainAxisAlignment
                                                      .start,
                                                  crossAxisAlignment: CrossAxisAlignment.start,// Distributes items evenly
                                                  children: [
                                                    Row(
                                                      children: [
                                                        _buildLegendItem(Colors.green.shade400, "Protein"),
                                                        SizedBox(width: 10,),
                                                        Text(
                                                          (nutrientProgress["protein"] ?? 0.0) >
                                                              1.0
                                                              ? "✔"
                                                              : "${((nutrientProgress["protein"] ?? 0.0) * 100).toStringAsFixed(1)}%",
                                                          style: TextStyle(
                                                              fontSize: 12,
                                                              color: Colors.green.shade400,
                                                              fontWeight: FontWeight.w600),
                                                        ),
                                                      ],
                                                    ),
                                                    SizedBox(height: 10,),
                                                    Row(
                                                      children: [
                                                        Text("Consumed  : ",style: TextStyle(color: Theme.of(context).primaryColor),),
                                                        Text(
                                                          "${((minValues["protein"]! * (nutrientProgress["protein"] ?? 0)).isNaN || (minValues["protein"]! * (nutrientProgress["protein"] ?? 0)).isInfinite) ? "0" : (minValues["protein"]! * (nutrientProgress["protein"] ?? 0)).ceil().toString()}"
                                                              " / "
                                                              "${minValues["protein"] != null ? "${minValues["protein"]?.ceil().toString()} g" : "N/A"}"
                                                          ,style: TextStyle(color: Theme.of(context).primaryColor),),
                                                      ],
                                                    ),
                                                  ],
                                                ),
                                              )
                                            ],
                                          ),
                                        ),
                                      ] // Space between the calendar and progress bars
                                  ),
                                ),
                              ),
                            ),
                            if(!isSearching && isPlanned == false)...[SliverAppBar(
                              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                              expandedHeight: 50,
                              toolbarHeight: 50,
                              pinned: false,
                              floating: true,
                              automaticallyImplyLeading: false,
                              flexibleSpace: FlexibleSpaceBar(
                                background: Column(
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.only(left: 10.0,right: 10.0),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            "Protein's Chart",
                                            style:
                                            TextStyle( color: Theme.of(context).primaryColor,fontSize: 18, fontWeight: FontWeight.bold),
                                          ),
                                          SizedBox(
                                              width:
                                              10), // Adds some space between the text and checkbox
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Checkbox(
                                                value: _type ==
                                                    "Veg", // Checkbox is checked if _type is "Veg"

                                                onChanged: (bool? value) {
                                                  setState(() {
                                                    selectedItems ={};
                                                    nutrientFoodItems = {};
                                                    controller.clearMyFoods();
                                                    _updateProgress();
                                                    _type = value == true
                                                        ? "Veg"
                                                        : ""; // Set _type to "Veg" if checked, else ""
                                                  });
                                                  fetchDateReport();
                                                  // Get the current tab's status and nutrient
                                                  String status = "";
                                                  String nutrient = "";

                                                  // Fetch updated food data based on the current tab and type
                                                  fetchFoodData(nutrient, status, _type);
                                                },
                                                activeColor: Colors.black,
                                              ),
                                              Text("Veg",
                                                  style: TextStyle(
                                                      color: Theme.of(context).primaryColor,
                                                      fontSize: 16)), // Label next to checkbox
                                              SizedBox(
                                                width: 10,
                                              )
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            ]
                          ];
                        },
                        body: isSearching
                            ? searchResults.isEmpty
                            ?  isLoad ?
                        Center(child:Center(
                          child: LoadingAnimationWidget.fourRotatingDots(
                            color: Colors.white,
                            size: 50,
                          ),
                        ))
                            :const Center(child: Text("No results found."))
                            : _buildSearchFoodList()
                            :
                        TabBarView(
                          controller: _tabController,
                          children: [
                            _buildFoodList("Protein"),
                          ],
                        )


                    ),
                  ),
                ],
              ),
              // 🎯 Floating Bottom Button
              Positioned(
                left: 110,
                right: 110,
                bottom: 16,
                child: GestureDetector(
                  onTap: ()async {
                    // Step 1: Validate minValues
                    final List<String> requiredKeys = ["protein", "fiber", "carbs", "fat"];

                    final List<String> invalidKeys = requiredKeys.where((key) {
                      final value = minValues[key];
                      return value == null || value == 0 || value == 0.0 || value.isNaN || value.isInfinite;
                    }).toList();

                    if (invalidKeys.isNotEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            // "⚠️ Error: Invalid values for ${invalidKeys.join(', ')}.",
                            "Something went wrong Please try again.",
                            style: TextStyle(color: Colors.white),
                          ),
                          backgroundColor: Colors.red,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                      return; // ⛔ Stop further execution
                    }

                    // Step 2: If no error proceed
                    var input = {
                      "childid": controller.childId.toString(),
                      "parentid": Services.pref.getString("parentId"),
                      "date": DateFormat('yyyy-MM-dd').format(selectedDate!),
                      "protein": {
                        "required": minValues["protein"].toString(),
                        "achieved":
                        (minValues["protein"]! * nutrientProgress["protein"]!)
                            .toStringAsFixed(2),
                      },
                      "fiber": {
                        "required": minValues["fiber"].toString(),
                        "achieved":
                        (minValues["fiber"]! * nutrientProgress["fiber"]!)
                            .toStringAsFixed(2)
                      },
                      "carbs": {
                        "required": minValues["carbs"].toString(),
                        "achieved":
                        (minValues["carbs"]! * nutrientProgress["carbs"]!)
                            .toStringAsFixed(2)
                      },
                      "fat": {
                        "required": minValues["fat"].toString(),
                        "achieved": (minValues["fat"]! * nutrientProgress["fat"]!)
                            .toStringAsFixed(2)
                      },
                      "overallpercent":
                      (_calculateOverallProgress() * 100).toStringAsFixed(1),
                      "food": controller.myFoods
                          .where((data) =>
                      data["_id"] != null) // ✅ Exclude items with null _id
                          .map((data) {
                        double count = (data["count"] as num?)?.toDouble() ?? 1.0;

                        // Extract quantity as a double
                        double quantity = 1.0;
                        if (data["quantity"] != null) {
                          if (data["quantity"] is String) {
                            // Handle case where quantity has "(...)" in it
                            if (data["quantity"].contains("(")) {
                              quantity = double.tryParse(
                                  data["quantity"].split("(")[0].trim()) ??
                                  1.0;
                            } else {
                              // Remove non-numeric characters and parse as double
                              quantity = double.tryParse(data["quantity"]
                                  .replaceAll(RegExp(r'[^0-9.]'), '')) ??
                                  0.0;
                            }
                          } else if (data["quantity"] is num) {
                            quantity = (data["quantity"] as num).toDouble();
                          }
                        }

                        return {
                          "foodid": data["_id"],
                          "quantity": int.parse((quantity * count)
                              .toStringAsFixed(0)), // ✅ Ensures correct calculation
                        };
                      }).toList(),
                    };

                    print("Final Data: $input");

                    try {
                      await Services.createTodayreport(input);

                    } finally {
                      // hide loader
                      setState(() {
                        controller.clearMyFoods();
                        // fetchPlan();
                        fetchDateReport();
                        fetchFoodData("Protein", "P", _type);
                      });
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => BottomNavigation(
                              index: widget.currentIndex,
                              age: widget.age,
                              gender: widget.gender,
                              bmi: widget.bmi,
                              childId: controller.childId.value,
                            )),
                      );
                    }
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                          content: Text(
                              "Consumed Protein saved for ${DateFormat('MMM d, yyyy').format(selectedDate!)}")),
                    );
                  },
                  child: AnimatedSize(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                    child: _isBottomVisible && controller.myFoods.isNotEmpty
                        ? ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Material(
                        elevation: 8,
                        color: Colors.green,
                        child: SizedBox(
                          height: 60,
                          child: Center(
                            child: Text(
                              "Consume Protein",
                              style: TextStyle(color: Colors.white, fontSize: 18),
                            ),
                          ),
                        ),
                      ),
                    )
                        : const SizedBox.shrink(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}