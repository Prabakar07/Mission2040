import 'package:dietplanner/UI/ConsumedFoods.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';

import '../BottomNavigation/BottomNavigation.dart';
import '../FoodRelatedScreens/FoodSearch1.dart';
import '../FoodRelatedScreens/PrePlanDiet.dart';
import '../GetX/GetXController.dart';

class TabCardPage extends StatefulWidget {
  final int age;
  final String gender;
  final String bmi;
  final String childId;

  // Add this parameter for initial tab index, default to 0
  final int initialTabIndex;

  // if needed pass the date
  final DateTime selectedDate;


   TabCardPage({
    super.key,
    required this.age,
    required this.gender,
    required this.bmi,
    required this.childId,
    this.initialTabIndex = 0,
     DateTime? selectedDate,// default to first tab if not passed
  }): selectedDate = selectedDate ?? DateTime.now();

  @override
  State<TabCardPage> createState() => _TabCardPageState();
}

class _TabCardPageState extends State<TabCardPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final FoodController Controller = Get.put(FoodController());

  @override
  void initState() {
    super.initState();
    // Initialize controller with initial index from widget
    _tabController = TabController(length: 3, vsync: this, initialIndex: widget.initialTabIndex);
  }

  @override
  void dispose() {
    _tabController.dispose(); // Dispose controller
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: true,
      top: true,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          leading: IconButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) => BottomNavigation(
                        index: 4,
                        age: widget.age,
                        gender: widget.gender,
                        bmi: widget.bmi,
                        childId: Controller.childId.value,
                      )),
                );
              },
              icon: Icon(
                CupertinoIcons.back,
                size: 20,
                color: Colors.white,
              )),
          title: Text(
            ' Monitor Diet ',
            style: TextStyle(
              color: Colors.white,
            ),
          ),
          centerTitle: true,
          bottom: PreferredSize(
            preferredSize: Size.fromHeight(60),
            child: Card(
              margin: const EdgeInsets.all(16),
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: TabBar(
                controller: _tabController,
                labelColor: Theme.of(context).scaffoldBackgroundColor,
                unselectedLabelColor: Theme.of(context).primaryColor,
                unselectedLabelStyle: TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                labelStyle: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                indicator: BoxDecoration(
                  color: Theme.of(context).primaryColor.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(5),
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Theme.of(context).primaryColor.withOpacity(0.2),
                dividerHeight: 48,
                tabs: [
                  Tab(text: " Today's Plan"),
                  Tab(text: " Food Intake "),
                  Tab(text: "Consumed "),
                ],
              ),
            ),
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            PrePlanDiet(
              age: widget.age,
              gender: widget.gender,
              bmi: widget.bmi,
              childId: Controller.childId.value,
              selectedDate: widget.selectedDate,
            ),
            FoodSearchPage1(
              age: widget.age,
              gender: widget.gender,
              bmi: widget.bmi,
              childId: Controller.childId.value,
            ),
            ConsumedFoods()
          ],
        ),
      ),
    );
  }
}

