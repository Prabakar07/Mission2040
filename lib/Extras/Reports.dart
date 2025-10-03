import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../GetX/GetXController.dart';
import '../Services/Services.dart';


class Detailspage extends StatefulWidget {
  final DateTime selectedDate;
  const Detailspage({super.key,required this.selectedDate});

  @override
  State<Detailspage> createState() => _DetailspageState();
}

class _DetailspageState extends State<Detailspage> {

  late Future<List<dynamic>> _future;
  List levelsList = [];

  Map<String, List<Map<String, dynamic>>> nutrientFoodItems = {}; // Store full food items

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

  List<Map<String, dynamic>> foodList = [];
  final FoodController childController = Get.find();

  //  @override
  void initState() {
    super.initState();
    _future = getLevelsByBMI();
    currentChild = childController.childId.value;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      fetchDateReport();
    });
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
    final FoodController controller = Get.find(); // Get controller instance
    int age = controller.age.value;
    String gender = controller.gender.value;
    String bmi = controller.bmi.value;
    levelsList.clear();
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
  }

  double _calculateOverallProgress() {
    return double.tryParse (
        (nutrientProgress["protein"] != null
            ? (nutrientProgress["protein"]! < 0.99 ? nutrientProgress["protein"]! * 0.33 : 0.33 )
            : 0).toStringAsFixed(2)
    )!  +
        double.tryParse (
            (nutrientProgress["carbs"] != null
                ? (nutrientProgress["carbs"]! < 0.99 ? nutrientProgress["carbs"]! * 0.17 : 0.17 )
                : 0).toStringAsFixed(2)
        )!
        +
        double.tryParse (
            (nutrientProgress["fiber"] != null
                ? (nutrientProgress["fiber"]! < 0.99 ? nutrientProgress["fiber"]! * 0.33 : 0.33 )
                : 0).toStringAsFixed(2)
        )! +
        double.tryParse (
            (nutrientProgress["fat"] != null
                ? (nutrientProgress["fat"]! < 0.99 ? nutrientProgress["fat"]! * 0.17 : 0.17 )
                : 0).toStringAsFixed(2)
        )!;
  }

  Future<void> fetchDateReport() async {
    try {
      final FoodController childController = Get.find();
      currentDate = DateFormat('yyyy-MM-dd').format(widget.selectedDate!);
      currentChild = childController.childId.value;

      print("📅 Current Date: $currentDate");
      print("👶 Current Child ID: $currentChild");

      List<Map<String, dynamic>> response =
      await Services.getDateWiseReport(currentChild, currentDate);

      if (response.isNotEmpty) {
        print("🟢 API Data Found: ${response}");

        // Extract food items
        List<Map<String, dynamic>> foodItems =
        List<Map<String, dynamic>>.from(response[0]["food"]);

        // Extract required and achieved values safely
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
      } else {
        print("🟠 API returned an empty data list");
      }
    } catch (e) {
      print("❌ Error fetching food data: $e");
    }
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

          int count = (item["count"] as num?)?.toInt() ?? 1;  // ✅ Fixed

          return sum + (nutrientAmount * count);
        });

        double minValue = (minValues[nutrient] ?? 1.0).clamp(1.0, double.infinity);

        nutrientProgress[nutrient] = (totalAmount / minValue).isFinite
            ? totalAmount / minValue
            : 0.0;
      }
    });
  }

  // Function to create legend items
  Widget _buildLegendItem(Color color, String label) {
    return Padding(
      padding: const EdgeInsets.all(10.0),
      child: Row(
        children: [
          Container(
            height: 20,
            width: 20,
            decoration: BoxDecoration(
              color: color,
              shape:
              BoxShape.circle, // Optional: Makes it a dot instead of a square
            ),
          ),
          SizedBox(width: 5),
          Text(label,style: GoogleFonts.lato(
              color: Theme.of(context).primaryColor, fontWeight: FontWeight.w500, fontSize: 16)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final FoodController childController = Get.find();
    return SafeArea(
      bottom: true,
      top: true,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor:Theme.of(context).scaffoldBackgroundColor.withOpacity(0.5),
          leading: IconButton(
              onPressed: () {
                Get.back();
              },
              icon: Icon(
                CupertinoIcons.back,
                size: 20,
                color: Theme.of(context).primaryColor,
              )),
          title: Text("Detailed Report",style: GoogleFonts.lato(
              color: Theme.of(context).primaryColor, fontWeight: FontWeight.w500, fontSize: 18)),),
        body: Center(
          child: Container(
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor.withOpacity(0.5),
              // border: Border.all(color: Colors.black,width: 0.5),
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 8,
                    offset: Offset(5, 5))
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(5.0),
              child: Column(
                children: [
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      SizedBox(
                        height: 10,
                      ),
                      Padding(
                        padding: const EdgeInsets.all(5.0),
                        child: Card(
                          elevation: 8, // Adds shadow effect
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Container(
                            width: double.infinity, // Full width
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(15),
                              gradient: LinearGradient(
                                colors: [Theme.of(context).primaryColor.withOpacity(0.5),
                                  Theme.of(context).primaryColor.withOpacity(0.5)], // Gradient background
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black,
                                  blurRadius: 4,
                                  spreadRadius: 1,
                                  offset: Offset(
                                      2, 2), // Subtle shadow effect
                                ),
                              ],
                            ),
                            padding: EdgeInsets.all(16), // Inner padding
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween, // Pushes items to opposite ends
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start, // Align text to the left
                                  children: [
                                    Text("Name: ${childController.name.value}",
                                        style: GoogleFonts.lato(
                                            color: Theme.of(context).scaffoldBackgroundColor, fontWeight: FontWeight.bold, fontSize: 17)),
                                    SizedBox(height: 8),
                                    Text("Age: ${childController.age.value.toString()}",
                                        style: GoogleFonts.lato(
                                            color: Theme.of(context).scaffoldBackgroundColor, fontWeight: FontWeight.w500, fontSize: 17)),
                                    SizedBox(height: 8),
                                    Text("Height: ${childController.height.value}",
                                        style: GoogleFonts.lato(
                                            color: Theme.of(context).scaffoldBackgroundColor, fontWeight: FontWeight.w500, fontSize: 17)),
                                    SizedBox(height: 8),
                                    Text("Weight: ${childController.weight.value}",
                                        style: GoogleFonts.lato(
                                            color: Theme.of(context).scaffoldBackgroundColor, fontWeight: FontWeight.w500, fontSize: 17)),
                                    SizedBox(height: 8),
                                    Text("BMI: ${childController.bmi.value}",
                                        style: GoogleFonts.lato(
                                            color: Theme.of(context).scaffoldBackgroundColor, fontWeight: FontWeight.w500, fontSize: 17)),
                                  ],
                                ),
                                Container(
                                  height: 120,
                                  width: 120,
                                  decoration: BoxDecoration(
                                    // shape: BoxShape.circle, // Ensures it's a circle
                                    border: Border.all(
                                      color: Theme.of(context).primaryColor, // Border color
                                      width: 1, // Border width
                                    ),
                                    // borderRadius: BorderRadius.circular(15),
                                  ),
                                  child: Image.network(
                                    Services.baseURL + childController.image.value,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) {
                                      return Image.asset('assets/profile.png', fit: BoxFit.cover);
                                    },
                                  ),
                                )
                              ],
                            ),
                          ),
                        ),
                      ),
                      SizedBox(
                        height: 30,
                      ),
                      Padding(
                        padding: const EdgeInsets.all(10.0),
                        child: Row(
                          children: [
                            Text("Intake Details :",style: GoogleFonts.lato(
                                color: Theme.of(context).primaryColor, fontWeight: FontWeight.w600, fontSize: 18))
                          ],
                        ),
                      ),
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox(
                            height: 200,
                            width: 200,
                            child: CircularProgressIndicator(
                              value: _calculateOverallProgress().clamp(
                                  0.0, 1.0), // Ensure it's within 0 to 1
                              backgroundColor: Colors.grey[300],
                              strokeWidth: 30,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.green),
                            ),
                          ),
                          Text(
                            "  ${(_calculateOverallProgress() * 100).toStringAsFixed(1)} % \nof needs",
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).primaryColor,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(
                        height: 40,
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment
                            .spaceEvenly, // Distributes items evenly
                        children: [
                          _buildLegendItem(Colors.red.shade400, "Protein"),
                          _buildLegendItem(Colors.orange.shade400, "Fat"),
                          _buildLegendItem(Colors.blue.shade400, "Carbs"),
                          _buildLegendItem(Colors.purple.shade400, "Fiber"),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.all(14.0),
                        child: Column(
                          children: [
                            Column(
                              mainAxisAlignment: MainAxisAlignment.start,
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          minValues["protein"] != null
                                              ? "${minValues["protein"]} g"
                                              : "N/A",
                                          style: TextStyle(
                                              color: Theme.of(context).primaryColor,
                                              fontSize: 12,
                                              fontWeight:
                                              FontWeight.w600),
                                        ),
                                      ],
                                    ),
                                    Text(
                                      (nutrientProgress["protein"] ??
                                          0.0) >
                                          1.0
                                          ? "✔ Goal Achieved"
                                          : "${((nutrientProgress["protein"] ?? 0.0) * 100).toStringAsFixed(1)}%",
                                      style: TextStyle(
                                          color: Theme.of(context).primaryColor,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 5),
                                Container(
                                  height: 15,
                                  decoration: BoxDecoration(
                                    borderRadius:
                                    BorderRadius.circular(10),
                                    color: Colors
                                        .grey[300], // Background color
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black12,
                                        blurRadius: 4,
                                        spreadRadius: 1,
                                        offset: Offset(
                                            1, 2), // Subtle shadow effect
                                      ),
                                    ],
                                  ),
                                  child: ClipRRect(
                                    borderRadius:
                                    BorderRadius.circular(10),
                                    child: LinearProgressIndicator(
                                      value:
                                      (nutrientProgress["protein"] ??
                                          0.0)
                                          .clamp(0.0, 1.0),
                                      backgroundColor: Colors
                                          .transparent, // Hide default background
                                      minHeight: 12,
                                      valueColor:
                                      AlwaysStoppedAnimation<Color>(
                                          Colors.red.shade400),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(
                              height: 5,
                            ),
                            Column(
                              mainAxisAlignment: MainAxisAlignment.start,
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          minValues["fat"] != null
                                              ? "${minValues["fat"]} g"
                                              : "N/A",
                                          style: TextStyle(
                                              color: Theme.of(context).primaryColor,
                                              fontSize: 12,
                                              fontWeight:
                                              FontWeight.w600),
                                        ),
                                      ],
                                    ),
                                    Text(
                                      (nutrientProgress["fat"] ?? 0.0) >
                                          1.0
                                          ? "✔ Goal Achieved"
                                          : "${((nutrientProgress["fat"] ?? 0.0) * 100).toStringAsFixed(1)}%",
                                      style: TextStyle(
                                          color: Theme.of(context).primaryColor,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 5),
                                Container(
                                  height: 15,
                                  decoration: BoxDecoration(
                                    borderRadius:
                                    BorderRadius.circular(10),
                                    color: Colors
                                        .grey[300], // Background color
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black12,
                                        blurRadius: 4,
                                        spreadRadius: 1,
                                        offset: Offset(
                                            1, 2), // Subtle shadow effect
                                      ),
                                    ],
                                  ),
                                  child: ClipRRect(
                                    borderRadius:
                                    BorderRadius.circular(10),
                                    child: LinearProgressIndicator(
                                      value:
                                      (nutrientProgress["fat"] ?? 0.0)
                                          .clamp(0.0, 1.0),
                                      backgroundColor: Colors
                                          .transparent, // Hide default background
                                      minHeight: 12,
                                      valueColor:
                                      AlwaysStoppedAnimation<Color>(
                                          Colors.orange.shade400),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(
                              height: 5,
                            ),
                            Column(
                              mainAxisAlignment: MainAxisAlignment.start,
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          minValues["carbs"] != null
                                              ? "${minValues["carbs"]} g"
                                              : "N/A",
                                          style: TextStyle(
                                              color: Theme.of(context).primaryColor,
                                              fontSize: 12,
                                              fontWeight:
                                              FontWeight.w600),
                                        ),
                                      ],
                                    ),
                                    Text(
                                      (nutrientProgress["carbs"] ?? 0.0) >
                                          1.0
                                          ? "✔ Goal Achieved"
                                          : "${((nutrientProgress["carbs"] ?? 0.0) * 100).toStringAsFixed(1)}%",
                                      style: TextStyle(
                                          color: Theme.of(context).primaryColor,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 5),
                                Container(
                                  height: 15,
                                  decoration: BoxDecoration(
                                    borderRadius:
                                    BorderRadius.circular(10),
                                    color: Colors
                                        .grey[300], // Background color
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black12,
                                        blurRadius: 4,
                                        spreadRadius: 1,
                                        offset: Offset(
                                            1, 2), // Subtle shadow effect
                                      ),
                                    ],
                                  ),
                                  child: ClipRRect(
                                    borderRadius:
                                    BorderRadius.circular(10),
                                    child: LinearProgressIndicator(
                                      value: (nutrientProgress["carbs"] ??
                                          0.0)
                                          .clamp(0.0, 1.0),
                                      backgroundColor: Colors
                                          .transparent, // Hide default background
                                      minHeight: 12,
                                      valueColor:
                                      AlwaysStoppedAnimation<Color>(
                                          Colors.blue.shade400),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(
                              height: 5,
                            ),
                            Column(
                              mainAxisAlignment: MainAxisAlignment.start,
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          minValues["fiber"] != null
                                              ? "${minValues["fiber"]} g"
                                              : "N/A",
                                          style: TextStyle(
                                              color: Theme.of(context).primaryColor,
                                              fontSize: 12,
                                              fontWeight:
                                              FontWeight.w600),
                                        ),
                                      ],
                                    ),
                                    Text(
                                      (nutrientProgress["fiber"] ?? 0.0) >
                                          1.0
                                          ? "✔ Goal Achieved"
                                          : "${((nutrientProgress["fiber"] ?? 0.0) * 100).toStringAsFixed(1)}%",
                                      style: TextStyle(
                                          color: Theme.of(context).primaryColor,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 5),
                                Container(
                                  height: 15,
                                  decoration: BoxDecoration(
                                    borderRadius:
                                    BorderRadius.circular(10),
                                    color: Colors
                                        .grey[300], // Background color
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black12,
                                        blurRadius: 4,
                                        spreadRadius: 1,
                                        offset: Offset(
                                            1, 2), // Subtle shadow effect
                                      ),
                                    ],
                                  ),
                                  child: ClipRRect(
                                    borderRadius:
                                    BorderRadius.circular(10),
                                    child: LinearProgressIndicator(
                                      value: (nutrientProgress["fiber"] ??
                                          0.0)
                                          .clamp(0.0, 1.0),
                                      backgroundColor: Colors
                                          .transparent, // Hide default background
                                      minHeight: 12,
                                      valueColor:
                                      AlwaysStoppedAnimation<Color>(
                                          Colors.purple.shade400),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      )
                    ],
                  ),
                  SizedBox(
                    height: 30,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

