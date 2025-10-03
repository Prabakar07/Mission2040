import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:lottie/lottie.dart';

import '../GetX/GetXController.dart';
import '../Services/Services.dart';

class ConsumedFoods extends StatefulWidget {
  const ConsumedFoods({super.key});

  @override
  State<ConsumedFoods> createState() => _ConsumedFoodsState();
}

class _ConsumedFoodsState extends State<ConsumedFoods> {
  List foods = [];
  List<Map<String, dynamic>> planResult = [];
  bool isPlanned = false;
  bool isLoading = true;
  String error = '';

  var currentDate = "";

  var currentChild = "";

  DateTime? selectedDate = DateTime.now(); // Stores the tapped date

  @override
  void initState() {
    super.initState();
    fetchPlan();
  }

  Future<void> fetchPlan() async {
    try {
      final FoodController childController = Get.find();
      currentDate = DateFormat('yyyy-MM-dd').format(selectedDate!);
      currentChild =childController.childId.value;
      // childController.childId.value;

      print("📅 Current Date: $currentDate");
      print("👶 Current Child ID: $currentChild");

      List<Map<String, dynamic>> response =
      await Services.getDateWiseReport(currentChild, currentDate);

      if (response.isNotEmpty) {
        setState(() {
          planResult = List<Map<String, dynamic>>.from(response[0]["food"]);
          isPlanned = true;
          isLoading = false;
        });
      } else {
        setState(() {
          isPlanned = false;
          isLoading = false;
        });
      }
    } catch (e) {
      print("❌ Error fetching food data: $e");
    }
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


  Widget _buildPlanFoodList() {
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
                itemCount: planResult?.length ?? 0,
                itemBuilder: (context, index) {
                  var foodItem = planResult![index];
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
                          color: Theme
                              .of(context)
                              .cardColor,
                          borderRadius: BorderRadius.circular(16),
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
                        child: Column(
                          children: [
                            Row(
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
                                              foodItem["foodName"]!=null
                                                  ? foodItem["foodName"]
                                                  : foodItem["foodname"],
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
                                            Row(
                                              children: [
                                                Text(
                                                  "Taken :",
                                                  style: GoogleFonts.lato(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.w500,
                                                    color: Theme
                                                        .of(context)
                                                        .primaryColor,
                                                  ),
                                                ),
                                                Text(
                                                  foodItem["qty"].toString() ?? "0 g",
                                                  style: GoogleFonts.lato(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.w500,
                                                    color: Theme
                                                        .of(context)
                                                        .primaryColor,
                                                  ),
                                                ),
                                                Text(
                                                    "${RegExp(r'[a-zA-Z]+$').firstMatch(foodItem["quantity"])?.group(0) ?? ''}",
                                                  // "${foodItem["quantity"].substring(foodItem["quantity"].length - 2)}",
                                                  style: GoogleFonts.lato(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w500,
                                                  color: Theme
                                                      .of(context)
                                                      .primaryColor,
                                                ),
                                                ),

                                              ],
                                            ),
                                            SizedBox(height: 8,),
                                            SizedBox(height: 8,),
                                          ],
                                        ),
                                      ]
                                  ),
                                )
                              ],
                            ),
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

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: true,
      top: true,
      child: Scaffold(
        body: isLoading
            ? Center(
          child: LoadingAnimationWidget.fourRotatingDots(
            color: Colors.white,
            size: 50,
          ),
        )
            : isPlanned == false
            ? Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Lottie.network(
                'https://lottie.host/32f43f6f-5c70-4789-9230-a3d09febd281/i09JuPfgLo.json',
                width: 200,
                height: 200,
                fit: BoxFit.contain,
              ),
              const SizedBox(height: 16),
              Text(
                'No food data found',
                style: TextStyle(fontSize: 18, color:Theme.of(context).primaryColor,fontWeight: FontWeight.bold),
              ),
            ],
          ),
        )

            : _buildPlanFoodList(),
      ),
    );

  }
}
