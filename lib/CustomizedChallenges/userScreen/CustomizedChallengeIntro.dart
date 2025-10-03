// import 'package:dietplanner/CustomizedChallenges/userScreen/MapPerformPage.dart';
// import 'package:dietplanner/CustomizedChallenges/userScreen/TimerPerformPage.dart';
// import 'package:flutter/material.dart';
// import 'package:get/get.dart';
// import 'package:intl/intl.dart';
// import 'package:dietplanner/Services/Services.dart';
// import 'package:shimmer/shimmer.dart';
// import 'package:skeletonizer/skeletonizer.dart';
// import '../../GetX/GetXController.dart';
// import 'CountPerformPage.dart';
// import 'MapHistoryPage.dart';
//
// class CountIntroPage extends StatefulWidget {
//   final Map<String, dynamic> challenge;
//
//   const CountIntroPage({Key? key, required this.challenge}) : super(key: key);
//
//   @override
//   _CountIntroPageState createState() => _CountIntroPageState();
// }
//
// class _CountIntroPageState extends State<CountIntroPage> {
//   late String challengeName;
//   late String challengeBy;
//   late String description;
//   late DateTime createdAt;
//   late String challengeCategoryId;
//
//   // History related variables
//   List historyList = [];
//   bool _isLoadingHistory = true;
//   bool hasMoreHistory = true;
//   bool isFetchingMoreHistory = false;
//   int historyPageNumber = 1;
//   final int historyPageSize = 7;
//   final ScrollController _scrollController = ScrollController();
//
//   // Achievement related variables
//   List achievementList = [];
//   bool _isLoadingAchievements = true;
//   int maxCount = 1;
//   int top = 0;
//   String currentChild = "";
//
//   @override
//   void initState() {
//     super.initState();
//     challengeName = widget.challenge['categoryName'] ?? 'Challenge';
//     challengeBy = widget.challenge['challengeBy'] ?? 'count';
//     description = widget.challenge['description'] ?? '';
//     createdAt = DateTime.parse(widget.challenge['createdAt']);
//     challengeCategoryId = widget.challenge['_id'] ?? '';
//
//     // Initialize data fetching
//     fetchCustomizedChallengeHistory();
//     fetchMaxAchievement();
//
//     _scrollController.addListener(() {
//       if (_scrollController.position.pixels >=
//           _scrollController.position.maxScrollExtent - 200 &&
//           hasMoreHistory &&
//           !isFetchingMoreHistory &&
//           !_isLoadingHistory) {
//         fetchCustomizedChallengeHistory();
//       }
//     });
//   }
//
//   @override
//   void dispose() {
//     _scrollController.dispose();
//     super.dispose();
//   }
//
//   Future<void> fetchMaxAchievement() async {
//     setState(() {
//       _isLoadingAchievements = true;
//     });
//
//     try {
//       var input = {
//         "categoryId": challengeCategoryId, // Only categoryId is needed
//         "sortBy":sortBy,
//       };
//
//       var response = await Services.getCustomizedMaxAchievementCount(input);
//
//       if (response['success'] == true && response['data'] != null) {
//         setState(() {
//           achievementList = List<Map<String, dynamic>>.from(response['data']);
//           if (achievementList.isNotEmpty) {
//             if (challengeBy == "timer") {
//               top = achievementList[0]['timer'] ?? "";
//             } else if (challengeBy == "map") {
//               top = achievementList[0]['map'] ?? "0";
//             } else {
//               top = achievementList[0]['count'] ?? "0";
//             }
//           }
//           _isLoadingAchievements = false;
//         });
//       } else {
//         setState(() {
//           _isLoadingAchievements = false;
//         });
//       }
//     } catch (e) {
//       print("Error fetching max achievement: $e");
//       setState(() {
//         _isLoadingAchievements = false;
//       });
//     }
//   }
//   String formatTimeWithMilliseconds(int milliseconds) {
//     int hours = milliseconds ~/ 3600000;
//     int minutes = (milliseconds % 3600000) ~/ 60000;
//     int seconds = (milliseconds % 60000) ~/ 1000;
//     int centiseconds = (milliseconds % 1000) ~/ 10;
//
//     if (hours > 0) {
//       return '${hours.toString().padLeft(2, '0')}h:'
//           '${minutes.toString().padLeft(2, '0')}m:'
//           '${seconds.toString().padLeft(2, '0')}s:'
//           '${centiseconds.toString().padLeft(2, '0')}ms';
//     } else if (minutes > 0) {
//       return '${minutes.toString().padLeft(2, '0')}m:'
//           '${seconds.toString().padLeft(2, '0')}s:'
//           '${centiseconds.toString().padLeft(2, '0')}ms';
//     } else {
//       return '${seconds.toString().padLeft(2, '0')}s:'
//           '${centiseconds.toString().padLeft(2, '0')}ms';
//     }
//   }
//
//   Future<void> fetchCustomizedChallengeHistory() async  {
//     if (isFetchingMoreHistory) return;
//
//     try {
//       setState(() {
//         if (historyPageNumber == 1) {
//           _isLoadingHistory = true;
//         } else {
//           isFetchingMoreHistory = true;
//         }
//       });
//
//       var input = {
//         "categoryId": challengeCategoryId,
//         "skip": historyPageNumber,
//         "limit": historyPageSize,
//       };
//
//       var response = await Services.getcustomizedChallengeByCategoryId(input);
//
//       if (response['success'] == true) {
//         List<dynamic> data = response['data'];
//
//         setState(() {
//           if (historyPageNumber == 1) {
//             historyList = data;
//           } else {
//             historyList.addAll(data);
//           }
//
//           if (data.length < historyPageSize) {
//             hasMoreHistory = false;
//           } else {
//             historyPageNumber++;
//           }
//           _isLoadingHistory = false;
//           isFetchingMoreHistory = false;
//         });
//       } else {
//         setState(() {
//           _isLoadingHistory = false;
//           isFetchingMoreHistory = false;
//         });
//       }
//     } catch (e) {
//       print("Error fetching history: $e");
//       setState(() {
//         _isLoadingHistory = false;
//         isFetchingMoreHistory = false;
//       });
//     }
//   }
//
//   Widget _buildAchievementSection() {
//     return Skeletonizer(
//       enabled: _isLoadingAchievements,
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           // Padding(
//           //   padding: const EdgeInsets.only(bottom: 16.0),
//           //   child: Text(
//           //     'Your Best Record',
//           //     style: TextStyle(
//           //       fontSize: 20,
//           //       fontWeight: FontWeight.bold,
//           //       color: Theme.of(context).primaryColor,
//           //     ),
//           //   ),
//           // ),
//           Card(
//             color: Theme.of(context).cardColor,
//             elevation: 2,
//             child: Padding(
//               padding: const EdgeInsets.all(16.0),
//               child: Row(
//                 children: [
//                   Column(
//                     children: [
//                       Icon(Icons.military_tech,
//                           color: Colors.amber, size: 60),
//                     ],
//                   ),
//                   SizedBox(width: 16),
//                   Expanded(
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Text(
//                           "BEST RECORD",
//                           style: TextStyle(
//                             fontWeight: FontWeight.w900,
//                             fontSize: 14,
//                             color: Theme.of(context).primaryColor,
//                           ),
//                         ),
//                         Text(
//                           _isLoadingAchievements
//                               ? "Loading..."
//                               : achievementList.isNotEmpty
//                               ? challengeBy == "timer"
//                               ? "${formatTimeWithMilliseconds(achievementList[0]['timer'])}"
//                               : challengeBy == "map"
//                               ? "${achievementList[0]['distance']} m"
//                               : "${achievementList[0]['count']} counts"
//                               : "0",
//                           style: TextStyle(
//                             fontSize: 28,
//                             fontWeight: FontWeight.bold,
//                             color: Theme.of(context).primaryColor,
//                           ),
//                         ),
//                         SizedBox(height: 8),
//                         if (!_isLoadingAchievements && achievementList.isNotEmpty)
//                           Text(
//                             DateFormat('MMM d, y hh:mm a').format(
//                                 DateTime.parse(achievementList[0]['createdAt'])),
//                             style: TextStyle(
//                               fontSize: 14,
//                               color: Colors.grey[600],
//                             ),
//                           ),
//                       ],
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
//
//   Widget _buildHistorySection() {
//     if (_isLoadingHistory && historyPageNumber == 1) {
//       return Shimmer.fromColors(
//         baseColor: Colors.grey.shade900,
//         highlightColor: Colors.black,
//         child: Card(
//           color: Colors.grey.shade700,
//           margin: EdgeInsets.symmetric(horizontal: 0, vertical: 8),
//           elevation: 2,
//           child: Padding(
//             padding: EdgeInsets.all(16),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 // Date row skeleton
//                 Row(
//                   mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                   children: [
//                     Container(
//                       width: 100,
//                       height: 20,
//                       decoration: BoxDecoration(
//                         color:Colors.grey.shade700,
//                         borderRadius: BorderRadius.circular(4),
//                       ),
//                     ),
//                     Container(
//                       width: 80,
//                       height: 28,
//                       decoration: BoxDecoration(
//                         color: Colors.grey.shade700,
//                         borderRadius: BorderRadius.circular(16),
//                       ),
//                     ),
//                   ],
//                 ),
//                 SizedBox(height: 12),
//                 for (int i = 0; i < 3; i++) ...[
//                   Padding(
//                     padding: EdgeInsets.symmetric(vertical: 4),
//                     child: Row(
//                       children: [
//                         Container(
//                           width: 4,
//                           height: 24,
//                           color: Colors.grey.shade700,
//                         ),
//                         SizedBox(width: 12),
//                         Expanded(
//                           child: Container(
//                             width: double.infinity,
//                             height: 16,
//                             decoration: BoxDecoration(
//                               color: Colors.grey.shade700,
//                               borderRadius: BorderRadius.circular(4),
//                             ),
//                           ),
//                         ),
//                         Container(
//                           width: 60,
//                           height: 14,
//                           margin: EdgeInsets.only(left: 8),
//                           decoration: BoxDecoration(
//                             color: Colors.grey.shade700,
//                             borderRadius: BorderRadius.circular(4),
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                   if (i < 2) SizedBox(height: 4),
//                 ],
//               ],
//             ),
//           ),
//         ),
//       );
//     }
//
//     if (historyList.isEmpty && !_isLoadingHistory) {
//       return Center(
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Icon(
//               Icons.history,
//               size: 50,
//               color: Colors.grey[400],
//             ),
//             const SizedBox(height: 16),
//             Text(
//               "No Challenge History Found",
//               style: TextStyle(
//                 fontSize: 18,
//                 fontWeight: FontWeight.bold,
//                 color: Colors.grey[600],
//               ),
//             ),
//           ],
//         ),
//       );
//     }
//
//
//     Map<String, List<dynamic>> groupedChallenges = {};
//     final displayFormat = DateFormat('MMMM d, y');
//
//     for (var challenge in historyList) {
//       try {
//         DateTime date = DateTime.parse(challenge['createdAt']);
//         String dateKey = displayFormat.format(date);
//         groupedChallenges.putIfAbsent(dateKey, () => []).add(challenge);
//       } catch (e) {
//         debugPrint('Failed to process date: ${challenge['createdAt']}');
//         debugPrint('Error: $e');
//       }
//     }
//
//     var sortedDates = groupedChallenges.keys.toList()
//       ..sort((a, b) => displayFormat.parse(b).compareTo(displayFormat.parse(a)));
//
//     return Column(
//       children: [
//         // Padding(
//         //   padding: EdgeInsets.symmetric(vertical: 16.0),
//         //   child: Align(
//         //     alignment: Alignment.centerLeft,
//         //     child: Text(
//         //       '${challengeName} History',
//         //       style: TextStyle(
//         //         fontSize: 20,
//         //         fontWeight: FontWeight.bold,
//         //         color: Theme.of(context).primaryColor,
//         //       ),
//         //     ),
//         //   ),
//         // ),
//         SizedBox(
//           height: 300,
//           child: ListView.builder(
//             controller: _scrollController,
//             itemCount: sortedDates.length + (hasMoreHistory ? 1 : 0),
//             itemBuilder: (context, index) {
//               if (index >= sortedDates.length) {
//                 return Shimmer.fromColors(
//                   baseColor: Colors.grey.shade300,
//                   highlightColor: Colors.grey.shade100,
//                   child: Card(
//                     color: Theme.of(context).cardColor,
//                     margin: EdgeInsets.symmetric(horizontal: 0, vertical: 8),
//                     elevation: 2,
//                     child: Padding(
//                       padding: EdgeInsets.all(16),
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           // Date row skeleton
//                           Row(
//                             mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                             children: [
//                               Container(
//                                 width: 100,
//                                 height: 20,
//                                 decoration: BoxDecoration(
//                                   color: Colors.white,
//                                   borderRadius: BorderRadius.circular(4),
//                                 ),
//                               ),
//                               Container(
//                                 width: 80,
//                                 height: 28,
//                                 decoration: BoxDecoration(
//                                   color: Colors.white,
//                                   borderRadius: BorderRadius.circular(16),
//                                 ),
//                               ),
//                             ],
//                           ),
//                           SizedBox(height: 12),
//
//                           // Challenge items skeleton (3 items)
//                           for (int i = 0; i < 3; i++) ...[
//                             Padding(
//                               padding: EdgeInsets.symmetric(vertical: 4),
//                               child: Row(
//                                 children: [
//                                   Container(
//                                     width: 4,
//                                     height: 24,
//                                     color: Colors.white,
//                                   ),
//                                   SizedBox(width: 12),
//                                   Expanded(
//                                     child: Container(
//                                       width: double.infinity,
//                                       height: 16,
//                                       decoration: BoxDecoration(
//                                         color: Colors.white,
//                                         borderRadius: BorderRadius.circular(4),
//                                       ),
//                                     ),
//                                   ),
//                                   Container(
//                                     width: 60,
//                                     height: 14,
//                                     margin: EdgeInsets.only(left: 8),
//                                     decoration: BoxDecoration(
//                                       color: Colors.white,
//                                       borderRadius: BorderRadius.circular(4),
//                                     ),
//                                   ),
//                                 ],
//                               ),
//                             ),
//                             if (i < 2) SizedBox(height: 4),
//                           ],
//                         ],
//                       ),
//                     ),
//                   ),
//                 );
//               }
//
//               String date = sortedDates[index];
//               var dateChallenges = groupedChallenges[date]!;
//               // int totalCount = dateChallenges.fold(0, (sum, challenge) {
//               //   final challengeBy = challenge['challengeBy'];
//               //   if (challengeBy == 'timer') {
//               //     return sum + (challenge['timer'] as int? ?? 0);
//               //   } else if (challengeBy == 'map') {
//               //     return sum + (challenge['distance'] as int? ?? 0);
//               //   } else {
//               //     return sum + (challenge['count'] as int? ?? 0);
//               //   }
//               // });
//
//               int totalCount = 0;
//               int totalTime = 0;
//               int totalDistance = 0;
//               // String challengeBy = dateChallenges.isNotEmpty ? dateChallenges.first['challengeBy'] : '';
//               for (var challenge in dateChallenges) {
//                 final type = challenge['challengeBy'];
//                 if (type == 'timer') {
//                   totalTime += challenge['timer'] as int? ?? 0;
//                 } else if (type == 'map') {
//                   totalDistance += challenge['distance'] as int? ?? 0;
//                 } else {
//                   totalCount += challenge['count'] as int? ?? 0;
//                 }
//               }
//
//               return Card(
//                 color: Theme.of(context).cardColor,
//                 margin: EdgeInsets.symmetric(horizontal: 0, vertical: 8),
//                 elevation: 2,
//                 child: Padding(
//                   padding: EdgeInsets.all(16),
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Row(
//                         mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                         children: [
//                           Text(
//                             date,
//                             style: TextStyle(
//                               fontSize: 16,
//                               fontWeight: FontWeight.bold,
//                               color: Theme.of(context).primaryColor,
//                             ),
//                           ),
//                           if (challengeBy =="count")
//                             Chip(
//                               backgroundColor: Theme.of(context).primaryColor.withOpacity(0.2),
//                               label: Text(
//                                 "$totalCount counts",
//                                 style: TextStyle(
//                                   color: Theme.of(context).primaryColor,
//                                   fontWeight: FontWeight.bold,
//                                 ),
//                               ),
//                             ),
//                           // if (challengeBy =="timer")
//                           //   Chip(
//                           //     backgroundColor: Theme.of(context).primaryColor.withOpacity(0.2),
//                           //     label: Text(
//                           //       "$totalTime s",
//                           //       style: TextStyle(
//                           //         color: Theme.of(context).primaryColor,
//                           //         fontWeight: FontWeight.bold,
//                           //       ),
//                           //     ),
//                           //   ),
//                           if (challengeBy =="map")
//                             Chip(
//                               backgroundColor: Theme.of(context).primaryColor.withOpacity(0.2),
//                               label: Text(
//                                 "$totalDistance m",
//                                 style: TextStyle(
//                                   color: Theme.of(context).primaryColor,
//                                   fontWeight: FontWeight.bold,
//                                 ),
//                               ),
//                             ),
//
//                         ],
//                       ),
//                       SizedBox(height: 12),
//                       ...dateChallenges.map((challenge) {
//                         DateTime time = DateTime.parse(challenge['createdAt']);
//                         return Padding(
//                           padding: EdgeInsets.symmetric(vertical: 4),
//                           child: Row(
//                             children: [
//                               Container(
//                                 width: 4,
//                                 height: 24,
//                                 color: Color(0xFF06A357),
//                               ),
//                               SizedBox(width: 12),
//                               Expanded(
//                                 child: Text(
//                                   "${challengeBy == 'timer'
//                                       ? "${formatTimeWithMilliseconds(challenge['timer']) ?? 0}"
//                                       : challengeBy == 'map'
//                                       ? "${challenge['distance'] ?? 0} m"
//                                       : "${challenge['count'] ?? 0} counts"}"
//                                 ,
//                                   style: TextStyle(
//                                     fontSize: 16,
//                                     color: Theme.of(context).primaryColor,
//                                   ),
//                                 ),
//                               ),
//                               Text(
//                                 DateFormat('hh:mm a').format(time),
//                                 style: TextStyle(
//                                   fontSize: 14,
//                                   color: Colors.grey[600],
//                                 ),
//                               ),
//                             ],
//                           ),
//                         );
//                       }).toList(),
//                     ],
//                   ),
//                 ),
//               );
//             },
//           ),
//         ),
//       ],
//     );
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return SafeArea(
//       bottom: true,
//       top: true,
//       child: Scaffold(
//         appBar: AppBar(
//           title: Text(challengeName),
//           foregroundColor: Colors.white,
//           actions: [
//             if (challengeBy == "map")
//               Padding(
//                 padding: const EdgeInsets.only(right:18.0),
//                 child: GestureDetector(
//                         onTap: () {
//                       Navigator.push(
//                         context,
//                         MaterialPageRoute(
//                           builder: (context) => MapChallengeHistoryScreen(
//                 challengeCategoryId: challengeCategoryId,
//                           ),
//                         ),
//                       );},
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.center,
//                     mainAxisAlignment: MainAxisAlignment.center,
//                     children: [
//
//                       Icon(
//                         Icons.history,size: 30,color: Theme.of(context).primaryColor ,
//                       ),
//                       Text("History",style: TextStyle(
//                           color:Color(0xFF06A357),
//                           fontSize:10),),
//                     ],
//                   ),
//                 ),
//               ),
//           ],
//
//
//         ),
//         body: SingleChildScrollView(
//           child: Padding(
//             padding: const EdgeInsets.all(16.0),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 // Challenge Icon
//                 Center(
//                   child: Icon(
//                     challengeBy == 'map'
//                         ? Icons.share_location_sharp
//                         : challengeBy == 'timer'
//                         ? Icons.timer
//                         : Icons.fiber_smart_record_outlined,
//                     size: 100,
//                     color: Color(0xFF06A357),
//                   ),
//                 ),
//                 SizedBox(height: 20),
//
//                 // Challenge Details
//                 Row(
//                   mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                   children: [
//                     Expanded(
//                       child: Row(
//                         children: [
//                           Text(
//                             "${challengeName} ",
//                             style: TextStyle(
//                               fontSize: 24,
//                               fontWeight: FontWeight.bold,
//                               color: Theme.of(context).primaryColor,
//                             ),
//                           ),
//                           Text(
//                             '(${challengeBy.toUpperCase()})',
//                             style: TextStyle(
//                               fontWeight: FontWeight.bold,
//                               fontSize: 12,
//                               color: Color(0xFF06A357),
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                     Text(
//                       'Created: ${DateFormat('dd/MMM/yyyy').format(createdAt)}',
//                       style: TextStyle(
//                         fontSize: 12,
//                         color: Colors.grey.shade600,
//                       ),
//                     ),
//                   ],
//                 ),
//                 SizedBox(height: 4),
//                 description.isNotEmpty ?
//                 Padding(
//                   padding:  EdgeInsets.symmetric(horizontal:0.0),
//                   child: Text(
//                      description,
//                     style: TextStyle(
//                       fontSize: 13,
//                       color: Theme.of(context).primaryColor.withOpacity(0.8),
//                     ),
//                   ),
//                 ):SizedBox.shrink(),
//
//
//                 SizedBox(height: 16),
//                 Column(
//                   children: [
//                     _buildInstructionsHeader(),
//                     _buildInstructions(),
//                   ],
//                 ),
//
//                 SizedBox(height: 10),
//                 // Achievement Section
//                 _buildAchievementSection(),
//                 // History SectionF
//                 _buildHistorySection(),
//
//                 SizedBox(height: 16),
//                 // Start Button
//                 Center(
//                   child: ElevatedButton(
//                     onPressed: () {
//                       _navigateToPerformPage();
//                     },
//                     style: ElevatedButton.styleFrom(
//                       backgroundColor: Color(0xFF06A357),
//                       padding: EdgeInsets.symmetric(horizontal: 40, vertical: 16),
//                       shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(12),
//                       ),
//                     ),
//                     child: Text(
//                       'START CHALLENGE',
//                       style: TextStyle(
//                         fontSize: 18,
//                         fontWeight: FontWeight.bold,
//                         color: Colors.white,
//                       ),
//                     ),
//                   ),
//                 ),
//                 SizedBox(height: 20),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }
//
//   bool _showInstructions = false; // Add this state variable at the top of your class
//
//   Widget _buildInstructionsHeader() {
//     return InkWell(
//       onTap: () {
//         setState(() {
//           _showInstructions = !_showInstructions;
//         });
//       },
//       child: Padding(
//         padding:  EdgeInsets.symmetric(vertical: 0.0),
//         child: Row(
//           children: [
//             Text(
//               'How to perform',
//               style: TextStyle(
//                 fontSize: 18,
//                 fontWeight: FontWeight.bold,
//                 color: Theme.of(context).primaryColor.withOpacity(0.5),
//               ),
//             ),
//             SizedBox(width: 8),
//             Icon(
//               _showInstructions ? Icons.expand_less : Icons.expand_more,
//               color: Theme.of(context).primaryColor.withOpacity(0.5),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//   Widget _buildInstructions() {
//     if (!_showInstructions) return SizedBox();
//
//     switch (challengeBy) {
//       case 'count':
//         return Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             SizedBox(height: 8),
//             Text(
//               '* Tap the screen each time you complete a repetition\n'
//                   '* The counter will track your total count\n'
//                   '* Swipe to finish when you\'re done',
//               style: TextStyle(
//                 fontSize: 16,
//                 color: Theme.of(context).primaryColor.withOpacity(0.5),
//               ),
//             ),
//           ],
//         );
//       case 'timer':
//         return Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             SizedBox(height: 8),
//             Text(
//               '1. Press start to begin the timer\n'
//                   '2. Perform as many repetitions as you can\n'
//                   '3. The timer will automatically record your score',
//               style: TextStyle(
//                 fontSize: 16,
//                 color: Theme.of(context).primaryColor.withOpacity(0.7),
//               ),
//             ),
//           ],
//         );
//       case 'map':
//         return Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             SizedBox(height: 8),
//             Text(
//               '1. Start the challenge to open the map\n'
//                   '2. Move to track your distance\n'
//                   '3. Press finish when you complete your route',
//               style: TextStyle(
//                 fontSize: 16,
//                 color: Theme.of(context).primaryColor.withOpacity(0.7),
//               ),
//             ),
//           ],
//         );
//       default:
//         return SizedBox();
//     }
//   }
//
// // In your build method, use these widgets together:
//
//
//   void _navigateToPerformPage() {
//     switch (challengeBy) {
//       case 'count':
//         Get.to(() => CountPerformPage(
//           challengeName: challengeName,
//           previousBest: top.toString(),
//           categoryId: widget.challenge['_id'],
//         ));
//         break;
//       case 'timer':
//         Get.to(() => TimerPerformPage(
//           challengeName: challengeName,
//           top:top.toString(),
//           previousBest: top.toString(),
//           categoryId: challengeCategoryId,
//           name: challengeName,
//         ));
//         break;
//       case 'map':
//       Get.to(() => MapPerformPage(
//         challengeName: challengeName,
//         categoryId: widget.challenge['_id'],
//         name: challengeName,
//         top:top.toString()
//
//       ));
//         break;
//       default:
//         Get.snackbar('Error', 'Unknown challenge type',
//             backgroundColor: Colors.red, colorText: Colors.white);
//     }
//   }
// }

import 'package:dietplanner/CustomizedChallenges/userScreen/MapPerformPage.dart';
import 'package:dietplanner/CustomizedChallenges/userScreen/TimerPerformPage.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:dietplanner/Services/Services.dart';
import 'package:shimmer/shimmer.dart';
import 'package:skeletonizer/skeletonizer.dart';
import '../../GetX/GetXController.dart';
import 'CountPerformPage.dart';
import 'MapHistoryPage.dart';

class CountIntroPage extends StatefulWidget {
  final Map<String, dynamic> challenge;

  const CountIntroPage({Key? key, required this.challenge}) : super(key: key);

  @override
  _CountIntroPageState createState() => _CountIntroPageState();
}

class _CountIntroPageState extends State<CountIntroPage> {
  late String challengeName;
  late String challengeBy;
  late String description;
  late DateTime createdAt;
  late String challengeCategoryId;

  // History related variables
  List historyList = [];
  bool _isLoadingHistory = true;
  bool hasMoreHistory = true;
  bool isFetchingMoreHistory = false;
  int historyPageNumber = 1;
  final int historyPageSize = 7;
  final ScrollController _scrollController = ScrollController();

  // Achievement related variables
  List achievementList = [];
  bool _isLoadingAchievements = true;
  int maxCount = 1;
  int top = 0;
  String currentChild = "";

  // Sort variables
  int sortBy = -1; // Default to descending (newest/highest first)
  bool isAscending = false;

  @override
  void initState() {
    super.initState();
    challengeName = widget.challenge['categoryName'] ?? 'Challenge';
    challengeBy = widget.challenge['challengeBy'] ?? 'count';
    description = widget.challenge['description'] ?? '';
    createdAt = DateTime.parse(widget.challenge['createdAt']);
    challengeCategoryId = widget.challenge['_id'] ?? '';

    // Initialize data fetching
    fetchCustomizedChallengeHistory();
    fetchMaxAchievement();

    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
              _scrollController.position.maxScrollExtent - 200 &&
          hasMoreHistory &&
          !isFetchingMoreHistory &&
          !_isLoadingHistory) {
        fetchCustomizedChallengeHistory();
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  // Toggle sort order
  void _toggleSortOrder() {
    setState(() {
      sortBy = sortBy == -1 ? 1 : -1;
      isAscending = !isAscending;
    });
    fetchMaxAchievement();
  }

  Future<void> fetchMaxAchievement() async {
    setState(() {
      _isLoadingAchievements = true;
    });

    try {
      var input = {
        "categoryId": challengeCategoryId,
        "sortBy": sortBy,
      };

      var response = await Services.getCustomizedMaxAchievementCount(input);

      if (response['success'] == true && response['data'] != null) {
        setState(() {
          achievementList = List<Map<String, dynamic>>.from(response['data']);
          if (achievementList.isNotEmpty) {
            if (challengeBy == "timer") {
              top = achievementList[0]['timer'] ?? 0;
            } else if (challengeBy == "map") {
              top = achievementList[0]['distance'] ?? 0;
            } else {
              top = achievementList[0]['count'] ?? 0;
            }
          }
          _isLoadingAchievements = false;
        });
      } else {
        setState(() {
          _isLoadingAchievements = false;
        });
      }
    } catch (e) {
      print("Error fetching max achievement: $e");
      setState(() {
        _isLoadingAchievements = false;
      });
    }
  }

  String formatTimeWithMilliseconds(int milliseconds) {
    int hours = milliseconds ~/ 3600000;
    int minutes = (milliseconds % 3600000) ~/ 60000;
    int seconds = (milliseconds % 60000) ~/ 1000;
    int centiseconds = (milliseconds % 1000) ~/ 10;

    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}h:'
          '${minutes.toString().padLeft(2, '0')}m:'
          '${seconds.toString().padLeft(2, '0')}s:'
          '${centiseconds.toString().padLeft(2, '0')}ms';
    } else if (minutes > 0) {
      return '${minutes.toString().padLeft(2, '0')}m:'
          '${seconds.toString().padLeft(2, '0')}s:'
          '${centiseconds.toString().padLeft(2, '0')}ms';
    } else {
      return '${seconds.toString().padLeft(2, '0')}s:'
          '${centiseconds.toString().padLeft(2, '0')}ms';
    }
  }

  Future<void> fetchCustomizedChallengeHistory() async {
    if (isFetchingMoreHistory) return;

    try {
      setState(() {
        if (historyPageNumber == 1) {
          _isLoadingHistory = true;
        } else {
          isFetchingMoreHistory = true;
        }
      });

      var input = {
        "categoryId": challengeCategoryId,
        "skip": historyPageNumber,
        "limit": historyPageSize,
      };

      var response = await Services.getcustomizedChallengeByCategoryId(input);

      if (response['success'] == true) {
        List<dynamic> data = response['data'];

        setState(() {
          if (historyPageNumber == 1) {
            historyList = data;
          } else {
            historyList.addAll(data);
          }

          if (data.length < historyPageSize) {
            hasMoreHistory = false;
          } else {
            historyPageNumber++;
          }
          _isLoadingHistory = false;
          isFetchingMoreHistory = false;
        });
      } else {
        setState(() {
          _isLoadingHistory = false;
          isFetchingMoreHistory = false;
        });
      }
    } catch (e) {
      print("Error fetching history: $e");
      setState(() {
        _isLoadingHistory = false;
        isFetchingMoreHistory = false;
      });
    }
  }

  Widget _buildAchievementSection() {
    return Skeletonizer(
      enabled: _isLoadingAchievements,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    'Your Best Record',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).primaryColor,
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      isAscending ? Icons.hourglass_full : Icons.timer,
                      color: Color(0xFFFA2727),
                    ),
                    onPressed: (){},
                  ),
                ],
              ),
              if (challengeBy == "timer") ...[
                Row(children: [
                  IconButton(
                    icon: Icon(
                      isAscending ? Icons.arrow_upward : Icons.arrow_downward,
                      color: Theme.of(context).primaryColor,
                    ),
                    onPressed: _toggleSortOrder,
                  ),
                  IconButton(
                    icon: Icon(Icons.info_outline, color: Colors.grey),
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (context) => AlertDialog(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16), // rounded corners
                          ),
                          backgroundColor: Theme.of(context).cardColor, // light green background
                          title: Row(
                            children: [
                              Icon(Icons.access_time, color: Theme.of(context).primaryColor),
                              const SizedBox(width: 8),
                              Text(
                                "How timing is ranked",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(context).primaryColor, // use app primary color
                                ),
                              ),
                            ],
                          ),
                          content: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.timer, color: Colors.green.shade600, size: 24), // ⏱ endurance
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      "Longest time = better (endurance Eg: swimming, breath-holding)",
                                      style: TextStyle(
                                        fontSize: 15,
                                        color: Colors.green.shade700,
                                        height: 1.4,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Icon(Icons.hourglass_full, color: Colors.red.shade600, size: 24), // ⏳ speed
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      "Shortest time = better (speed Eg: 100m running, sprint)",
                                      style: TextStyle(
                                        fontSize: 15,
                                        color: Colors.green.shade700,
                                        height: 1.4,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),

                          actions: [
                            TextButton(
                              style: TextButton.styleFrom(
                                backgroundColor: Theme.of(context).primaryColor,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              onPressed: () => Navigator.pop(context),
                              child: Text(
                                "OK",
                                style:  TextStyle(
                                  color: Colors.green.shade400,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ]),
              ]
            ],
          ),
          SizedBox(height: 8),
          Card(
            color: Theme.of(context).cardColor,
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Column(
                    children: [
                      Icon(Icons.military_tech, color: Colors.amber, size: 60),
                    ],
                  ),
                  SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "BEST RECORD",
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 14,
                            color: Theme.of(context).primaryColor,
                          ),
                        ),
                        Text(
                          _isLoadingAchievements
                              ? "Loading..."
                              : achievementList.isNotEmpty
                                  ? challengeBy == "timer"
                                      ? "${formatTimeWithMilliseconds(achievementList[0]['timer'])}"
                                      : challengeBy == "map"
                                          ? "${achievementList[0]['distance']} m"
                                          : "${achievementList[0]['count']} counts"
                                  : "0",
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).primaryColor,
                          ),
                        ),
                        SizedBox(height: 8),
                        if (!_isLoadingAchievements &&
                            achievementList.isNotEmpty)
                          Text(
                            DateFormat('MMM d, y hh:mm a').format(
                                DateTime.parse(
                                    achievementList[0]['createdAt'])),
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[600],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistorySection() {
    if (_isLoadingHistory && historyPageNumber == 1) {
      return Shimmer.fromColors(
        baseColor: Colors.grey.shade900,
        highlightColor: Colors.black,
        child: Card(
          color: Colors.grey.shade700,
          margin: EdgeInsets.symmetric(horizontal: 0, vertical: 8),
          elevation: 2,
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Date row skeleton
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      width: 100,
                      height: 20,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade700,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    Container(
                      width: 80,
                      height: 28,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade700,
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12),
                for (int i = 0; i < 3; i++) ...[
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Container(
                          width: 4,
                          height: 24,
                          color: Colors.grey.shade700,
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Container(
                            width: double.infinity,
                            height: 16,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade700,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                        Container(
                          width: 60,
                          height: 14,
                          margin: EdgeInsets.only(left: 8),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade700,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (i < 2) SizedBox(height: 4),
                ],
              ],
            ),
          ),
        ),
      );
    }

    if (historyList.isEmpty && !_isLoadingHistory) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.history,
              size: 50,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              "No Challenge History Found",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      );
    }

    Map<String, List<dynamic>> groupedChallenges = {};
    final displayFormat = DateFormat('MMMM d, y');

    for (var challenge in historyList) {
      try {
        DateTime date = DateTime.parse(challenge['createdAt']);
        String dateKey = displayFormat.format(date);
        groupedChallenges.putIfAbsent(dateKey, () => []).add(challenge);
      } catch (e) {
        debugPrint('Failed to process date: ${challenge['createdAt']}');
        debugPrint('Error: $e');
      }
    }

    var sortedDates = groupedChallenges.keys.toList()
      ..sort(
          (a, b) => displayFormat.parse(b).compareTo(displayFormat.parse(a)));

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 16.0),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '${challengeName} History',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).primaryColor,
              ),
            ),
          ),
        ),
        SizedBox(
          height: 300,
          child: ListView.builder(
            controller: _scrollController,
            itemCount: sortedDates.length + (hasMoreHistory ? 1 : 0),
            itemBuilder: (context, index) {
              if (index >= sortedDates.length) {
                return Shimmer.fromColors(
                  baseColor: Colors.grey.shade300,
                  highlightColor: Colors.grey.shade100,
                  child: Card(
                    color: Theme.of(context).cardColor,
                    margin: EdgeInsets.symmetric(horizontal: 0, vertical: 8),
                    elevation: 2,
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Date row skeleton
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                width: 100,
                                height: 20,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              Container(
                                width: 80,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 12),

                          // Challenge items skeleton (3 items)
                          for (int i = 0; i < 3; i++) ...[
                            Padding(
                              padding: EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                children: [
                                  Container(
                                    width: 4,
                                    height: 24,
                                    color: Colors.white,
                                  ),
                                  SizedBox(width: 12),
                                  Expanded(
                                    child: Container(
                                      width: double.infinity,
                                      height: 16,
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                    ),
                                  ),
                                  Container(
                                    width: 60,
                                    height: 14,
                                    margin: EdgeInsets.only(left: 8),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (i < 2) SizedBox(height: 4),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              }

              String date = sortedDates[index];
              var dateChallenges = groupedChallenges[date]!;
              int totalCount = 0;
              int totalTime = 0;
              int totalDistance = 0;

              for (var challenge in dateChallenges) {
                final type = challenge['challengeBy'];
                if (type == 'timer') {
                  totalTime += challenge['timer'] as int? ?? 0;
                } else if (type == 'map') {
                  totalDistance += challenge['distance'] as int? ?? 0;
                } else {
                  totalCount += challenge['count'] as int? ?? 0;
                }
              }

              return Card(
                color: Theme.of(context).cardColor,
                margin: EdgeInsets.symmetric(horizontal: 0, vertical: 8),
                elevation: 2,
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            date,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).primaryColor,
                            ),
                          ),
                          if (challengeBy == "count")
                            Chip(
                              backgroundColor: Theme.of(context)
                                  .primaryColor
                                  .withOpacity(0.2),
                              label: Text(
                                "$totalCount counts",
                                style: TextStyle(
                                  color: Theme.of(context).primaryColor,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          if (challengeBy == "map")
                            Chip(
                              backgroundColor: Theme.of(context)
                                  .primaryColor
                                  .withOpacity(0.2),
                              label: Text(
                                "$totalDistance m",
                                style: TextStyle(
                                  color: Theme.of(context).primaryColor,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                        ],
                      ),
                      SizedBox(height: 12),
                      ...dateChallenges.map((challenge) {
                        DateTime time = DateTime.parse(challenge['createdAt']);
                        return Padding(
                          padding: EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Container(
                                width: 4,
                                height: 24,
                                color: Color(0xFF06A357),
                              ),
                              SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  "${challengeBy == 'timer' ? "${formatTimeWithMilliseconds(challenge['timer']) ?? 0}" : challengeBy == 'map' ? "${challenge['distance'] ?? 0} m" : "${challenge['count'] ?? 0} counts"}",
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Theme.of(context).primaryColor,
                                  ),
                                ),
                              ),
                              Text(
                                DateFormat('hh:mm a').format(time),
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ],
                  ),
                ),
              );
            },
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
          title: Text(challengeName),
          foregroundColor: Colors.white,
          actions: [
            if (challengeBy == "map")
              Padding(
                padding: const EdgeInsets.only(right: 18.0),
                child: GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => MapChallengeHistoryScreen(
                          challengeCategoryId: challengeCategoryId,
                        ),
                      ),
                    );
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.history,
                        size: 30,
                        color: Theme.of(context).primaryColor,
                      ),
                      Text(
                        "History",
                        style:
                            TextStyle(color: Color(0xFF06A357), fontSize: 10),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        body: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Challenge Icon
                Center(
                  child: Icon(
                    challengeBy == 'map'
                        ? Icons.share_location_sharp
                        : challengeBy == 'timer'
                            ? Icons.timer
                            : Icons.fiber_smart_record_outlined,
                    size: 100,
                    color: Color(0xFF06A357),
                  ),
                ),
                SizedBox(height: 20),

                // Challenge Details
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Text(
                            "${challengeName} ",
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).primaryColor,
                            ),
                          ),
                          Text(
                            '(${challengeBy.toUpperCase()})',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              color: Color(0xFF06A357),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      'Created: ${DateFormat('dd/MMM/yyyy').format(createdAt)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 4),
                description.isNotEmpty
                    ? Padding(
                        padding: EdgeInsets.symmetric(horizontal: 0.0),
                        child: Text(
                          description,
                          style: TextStyle(
                            fontSize: 13,
                            color:
                                Theme.of(context).primaryColor.withOpacity(0.8),
                          ),
                        ),
                      )
                    : SizedBox.shrink(),

                SizedBox(height: 16),
                Column(
                  children: [
                    _buildInstructionsHeader(),
                    _buildInstructions(),
                  ],
                ),

                SizedBox(height: 10),
                // Achievement Section
                _buildAchievementSection(),
                // History Section
                _buildHistorySection(),

                SizedBox(height: 16),
                // Start Button
                Center(
                  child: ElevatedButton(
                    onPressed: () {
                      _navigateToPerformPage();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xFF06A357),
                      padding:
                          EdgeInsets.symmetric(horizontal: 40, vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      'START CHALLENGE',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  bool _showInstructions = false;

  Widget _buildInstructionsHeader() {
    return InkWell(
      onTap: () {
        setState(() {
          _showInstructions = !_showInstructions;
        });
      },
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 0.0),
        child: Row(
          children: [
            Text(
              'How to perform',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).primaryColor.withOpacity(0.5),
              ),
            ),
            SizedBox(width: 8),
            Icon(
              _showInstructions ? Icons.expand_less : Icons.expand_more,
              color: Theme.of(context).primaryColor.withOpacity(0.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInstructions() {
    if (!_showInstructions) return SizedBox();

    switch (challengeBy) {
      case 'count':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: 8),
            Text(
              '* Tap the screen each time you complete a repetition\n'
              '* The counter will track your total count\n'
              '* Swipe to finish when you\'re done',
              style: TextStyle(
                fontSize: 16,
                color: Theme.of(context).primaryColor.withOpacity(0.5),
              ),
            ),
          ],
        );
      case 'timer':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: 8),
            Text(
              '1. Press start to begin the timer\n'
              '2. Perform as many repetitions as you can\n'
              '3. The timer will automatically record your score',
              style: TextStyle(
                fontSize: 16,
                color: Theme.of(context).primaryColor.withOpacity(0.7),
              ),
            ),
          ],
        );
      case 'map':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: 8),
            Text(
              '1. Start the challenge to open the map\n'
              '2. Move to track your distance\n'
              '3. Press finish when you complete your route',
              style: TextStyle(
                fontSize: 16,
                color: Theme.of(context).primaryColor.withOpacity(0.7),
              ),
            ),
          ],
        );
      default:
        return SizedBox();
    }
  }

  void _navigateToPerformPage() {
    switch (challengeBy) {
      case 'count':
        Get.to(() => CountPerformPage(
              challengeName: challengeName,
              previousBest: top.toString(),
              categoryId: widget.challenge['_id'],
            ));
        break;
      case 'timer':
        Get.to(() => TimerPerformPage(
              challengeName: challengeName,
              top: top.toString(),
              previousBest: top.toString(),
              categoryId: challengeCategoryId,
              name: challengeName,
            ));
        break;
      case 'map':
        Get.to(() => MapPerformPage(
            challengeName: challengeName,
            categoryId: widget.challenge['_id'],
            name: challengeName,
            top: top.toString()));
        break;
      default:
        Get.snackbar('Error', 'Unknown challenge type',
            backgroundColor: Colors.red, colorText: Colors.white);
    }
  }
}
