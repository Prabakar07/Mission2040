import 'package:dietplanner/BottomNavigation/BottomNavigation.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:lottie/lottie.dart';

import '../GetX/GetXController.dart';
import '../Services/Services.dart';

class ProteinDetailedPage extends StatefulWidget {
  final DateTime selectedDate;

  ProteinDetailedPage({super.key, DateTime? selectedDate})
      : selectedDate = selectedDate ?? DateTime.now();

  @override
  State<ProteinDetailedPage> createState() => _ProteinDetailedPageState();
}

class _ProteinDetailedPageState extends State<ProteinDetailedPage> {
  final FoodController childController = Get.find();

  List<Map<String, dynamic>> planResult = [];
  bool isPlanned = false;
  bool isLoading = true;

  String currentDate = "";
  String currentChild = "";
  late DateTime selectedDate;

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

  @override
  void initState() {
    super.initState();
    currentChild = childController.childId.value;
    selectedDate = widget.selectedDate;
    fetchPlan();
  }


  Future<void> fetchPlan() async {
    try {
      currentDate = DateFormat('yyyy-MM-dd').format(selectedDate);
      currentChild = childController.childId.value;

      List<Map<String, dynamic>> response =
      await Services.getDateWiseReport(currentChild, currentDate);

      if (response.isNotEmpty) {
        setState(() {
          planResult = List<Map<String, dynamic>>.from(response[0]["food"]);
          isPlanned = true;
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
        });
      } else {
        isPlanned = false;
      }
    } catch (e) {
      print("❌ Error fetching food data: $e");
    } finally {
      setState(() => isLoading = false);
    }
  }

  Widget _nutrientLabel(String name, dynamic value) {
    return Text(
      "$name : ${value ?? 0} g",
      style: TextStyle(
        color: Theme.of(context).primaryColor,
        fontSize: 15,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  Widget _buildPlanFoodList() {
    final FoodController controller = Get.put(FoodController());

    return GetBuilder<FoodController>(
      builder: (_) {
        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 7,vertical: 5),
          itemCount: planResult.length,
          itemBuilder: (context, index) {
            final foodItem = planResult[index];
            final existingFood = controller.myFoods.firstWhereOrNull(
                  (item) => item["_id"] == foodItem["_id"],
            );
            final count = (existingFood?["count"] as num?)?.toInt() ?? 0;

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
              child: Container(
                padding: EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.black45, width: 0.5),
                  boxShadow: [
                    BoxShadow(
                      color: Theme.of(context).scaffoldBackgroundColor.withOpacity(0.5),
                      blurRadius: 3,
                      spreadRadius: 2,
                      offset: Offset(3, 3),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    // Image
                    ClipRRect(
                      borderRadius: BorderRadius.circular(15),
                      child: Image.network(
                        Services.baseURL + (foodItem["Image"] ?? ""),
                        height: 100,
                        width: 100,
                        fit: BoxFit.fill,
                        errorBuilder: (context, error, stackTrace) {
                          return Image.asset('assets/profile.png', fit: BoxFit.fill);
                        },
                      ),
                    ),
                    SizedBox(width: 12),
                    // Info
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            foodItem["foodName"] ?? foodItem["foodname"] ?? "Unknown",
                            style: GoogleFonts.lato(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context).primaryColor,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          _nutrientLabel("Protein", foodItem["proteinAmount"]),
                          _nutrientLabel("Fat", foodItem["fatAmount"]),
                          _nutrientLabel("Fiber", foodItem["fiberAmount"]),
                          _nutrientLabel("Carbs", foodItem["carbsAmount"]),
                        ],
                      ),
                    ),
                    Column(
                      children: [
                        Text("Consumed",
                            style: GoogleFonts.lato(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: Theme.of(context).primaryColor,
                            )),
                        Row(
                          children: [
                            Text(
                              "${foodItem["qty"] ?? 0} ",
                              style: GoogleFonts.lato(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: Theme.of(context).primaryColor,
                              ),
                            ),
                            Text(
                              "${RegExp(r'[a-zA-Z]+$').firstMatch(foodItem["quantity"] ?? "")?.group(0) ?? ''}",
                              style: GoogleFonts.lato(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: Theme.of(context).primaryColor,
                              ),
                            ),
                          ],
                        ),

                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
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

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: true,
      top: true,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
              onPressed: () {
                Get.off(BottomNavigation(
                    index: 4,
                    age: childController.age.value.toInt(),
                    gender: childController.gender.value,
                    bmi: childController.bmi.value,
                    childId: childController.childId.value
                ));
              },
              icon: Icon(
                CupertinoIcons.back,
                size: 20,
                color: Colors.white,
              )),
          title: Text("Intake Details",
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          backgroundColor: Colors.black,
          centerTitle: true,
          elevation: 5,
          // shadowColor: Colors.black26,
        ),
        body: Column(
          children: [
            Expanded(
                child: NestedScrollView(
                  headerSliverBuilder: (context, innerBoxIsScrolled) {
                    return [
                      SliverAppBar(
                        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                        floating: false,
                        pinned: true,
                        toolbarHeight: 210,
                        expandedHeight: 210,
                        automaticallyImplyLeading: false, // 👈 ADD THIS LINE
                        flexibleSpace: FlexibleSpaceBar(
                            background:Padding(
                              padding: const EdgeInsets.all(10.0),
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      Text("Intake Charts : ",
                                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                  SizedBox(height: 15,),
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
                                                  Colors.green.shade400, "Protein"),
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
                                                        fontSize: 10,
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
                                                    style: TextStyle(fontSize: 13)),
                                                Text("/",
                                                    style: TextStyle(fontSize: 13)),
                                                Text(
                                                    minValues["protein"] != null
                                                        ? "${minValues["protein"]?.ceil().toString()} g"
                                                        : "N/A",
                                                    style: TextStyle(fontSize: 13)),
                                              ])
                                                  : Row(children: [
                                                Text(
                                                    minValues["protein"] != null
                                                        ? "${minValues["protein"]?.ceil().toString()} g"
                                                        : "N/A",
                                                    style: TextStyle(fontSize: 13)),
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
                                                        fontSize: 10,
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
                                                    style: TextStyle(fontSize: 13)),
                                                Text("/",
                                                    style: TextStyle(fontSize: 13)),
                                                Text(
                                                    minValues["fat"] != null
                                                        ? "${minValues["fat"]?.ceil().toString()} g"
                                                        : "N/A",
                                                    style: TextStyle(fontSize: 13)),
                                              ])
                                                  : Row(children: [
                                                Text(
                                                    minValues["fat"] != null
                                                        ? "${minValues["fat"]?.ceil().toString()} g"
                                                        : "N/A",
                                                    style: TextStyle(fontSize: 13)),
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
                                                        fontSize: 10,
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
                                                    style: TextStyle(fontSize: 13)),
                                                Text("/",
                                                    style: TextStyle(fontSize: 13)),
                                                Text(
                                                    minValues["carbs"] != null
                                                        ? "${minValues["carbs"]?.ceil().toString()} g"
                                                        : "N/A",
                                                    style: TextStyle(fontSize: 13)),
                                              ])
                                                  : Row(children: [
                                                Text(
                                                    minValues["carbs"] != null
                                                        ? "${minValues["carbs"]?.ceil().toString()} g"
                                                        : "N/A",
                                                    style: TextStyle(fontSize: 13)),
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
                                                        fontSize: 10,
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
                                                    style: TextStyle(fontSize: 13)),
                                                Text("/",
                                                    style: TextStyle(fontSize: 13)),
                                                Text(
                                                    minValues["fiber"] != null
                                                        ? "${minValues["fiber"]?.ceil().toString()} g"
                                                        : "N/A",
                                                    style: TextStyle(fontSize: 13)),
                                              ])
                                                  : Row(children: [
                                                Text(
                                                    minValues["fiber"] != null
                                                        ? "${minValues["fiber"]?.ceil().toString()} g"
                                                        : "N/A",
                                                    style: TextStyle(fontSize: 13)),
                                              ]),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            )
                        ),
                      ),
                      SliverAppBar(
                        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                        floating: false,
                        pinned: true,
                        toolbarHeight: 42,
                        expandedHeight: 42,
                        automaticallyImplyLeading: false, // 👈 ADD THIS LINE
                        flexibleSpace: FlexibleSpaceBar(
                            background:Padding(
                              padding: const EdgeInsets.all(10.0),
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      Text("Consumed Foods : ",
                                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                ],
                              ),
                            )
                        ),
                      ),
                    ];
                  },
                  body: isLoading
                      ? Center(
                    child: LoadingAnimationWidget.fourRotatingDots(
                      color: Colors.white,
                      size: 50,
                    ),
                  )
                      : !isPlanned
                      ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Lottie.network(
                          'https://lottie.host/32f43f6f-5c70-4789-9230-a3d09febd281/i09JuPfgLo.json',
                          width: 200,
                          height: 200,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No food data found',
                          style: TextStyle(
                            fontSize: 18,
                            color: Theme.of(context).primaryColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  )
                      : _buildPlanFoodList(),
                )
            ),
          ],
        ),
      ),
    );
  }
}
