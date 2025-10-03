import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';
import 'package:audioplayers/audioplayers.dart';
import 'package:confetti/confetti.dart';
import 'package:dietplanner/Screens/LastSixDaysHistory.dart';
import 'package:dietplanner/Services/Services.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart' as intl;
import '../BottomNavigation/BottomNavigation.dart';
import '../GetX/GetXController.dart';
import '../GetX/WaterIntake1.dart';

class WaterIntakePage extends StatefulWidget {
  final int currentIndex;

  const WaterIntakePage({
    Key? key,
    this.currentIndex = 0, // 👈 default value
  }) : super(key: key);

  @override
  State<WaterIntakePage> createState() => _WaterIntakePageState();
}

class _WaterIntakePageState extends State<WaterIntakePage> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  final FoodController foodController = Get.put(FoodController());
  String? parentId = Services.pref.getString("parentId");
  final WaterIntakeController _controller = Get.put(WaterIntakeController());
  final TextEditingController _inputController = TextEditingController();
  bool isFlying = false;
  int flyAmount = 0;
  Offset flyingOffset = Offset(0, 0);
  late ConfettiController _confettiController;
  bool _showConfetti = false;
  List<Map<String, dynamic>> _waterHistory = [];
  bool _isDialogShown = false;
  bool _isLoading = true;
  int? _pendingMl;
  Timer? _undoTimer;
  int _lastConfirmedIntake = 0;
  int _lastConfirmedRemaining = 0;
  bool _isNavigatingBack = false;
  List<Map<String, dynamic>> intakeHistory = [];
  Timer? _debounce;
  bool _isHistoryLoading = false; // Loading state for History button
  bool _isWeekHistoryLoading = false;
  final List<Map<String, dynamic>> _pendingIntakes = [];
  bool _isProcessingIntake = false;
  bool _isSnackbarActive = false;
  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(duration: Duration(seconds: 1));
    _loadData();
    _fetchIntakeHistory();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkWaterTargetStatus();
    });
  }

  @override
  void dispose() {
    _undoTimer?.cancel();
    _inputController.dispose();
    _confettiController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    await fetchWaterIntakeStats();
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _checkWaterTargetStatus() async {
    // Check if water target needs to be set
    if (!foodController.isWaterIntake.value && mounted) {
      await _showEditWaterTargetDialog();
      foodController.markWaterIntakeAsTrue();
      await _updateWaterTargetStatus();
    }
  }

  Future<void> _updateWaterTargetStatus() async {
    try {
      final response = await http.get(Uri.parse(
          '${Services.baseURL}api/updateWaterTarget/${foodController.childId.value}'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          print("{'success'}ra");
          foodController.isWaterIntake.value = true;
        }
      }
    } catch (e) {
      print('Error updating water target status: $e');
    }
  }

  Future<void> _fetchIntakeHistory() async {
    try {
      final response =
      await Services.getWeeklyReport(foodController.childId.value);
      Map<String, dynamic> apiDataByDate = {
        for (var item in response)
          intl.DateFormat('yyyy-MM-dd')
              .format(DateTime.parse(item['createdAt'])): item
      };
      final today = DateTime.now();
      final List<Map<String, dynamic>> filledHistory = [];
      for (int i = 6; i >= 0; i--) {
        // Include today (i=0)
        final date = today.subtract(Duration(days: i));
        final formattedDate = intl.DateFormat('yyyy-MM-dd').format(date);
        final dayLabel = intl.DateFormat('E').format(date); // Mon, Tue, etc.
        if (apiDataByDate.containsKey(formattedDate)) {
          final item = apiDataByDate[formattedDate];
          filledHistory.add({
            'date': formattedDate,
            'day': dayLabel,
            'intake': item['TotalInTake'] ?? 0,
            'target': item['watertarget'] ?? 2000,
            'isCompleted': item['isCompleted'] ?? false,
          });
        } else {
          filledHistory.add({
            'date': formattedDate,
            'day': dayLabel,
            'intake': 0,
            'target': 2000,
            'isCompleted': false,
          });
        }
      }
      setState(() {
        intakeHistory = filledHistory;
      });
    } catch (e) {
      print("Error fetching history: $e");
    }
  }

  Future<void> saveWaterIntake(int ml, {bool isConfirmed = false}) async {
    if (!isConfirmed) {
      // Add to pending queue
      setState(() {
        _pendingIntakes.add({
          'ml': ml,
          'intakeBefore': _controller.apiIntakeAmount.value,
          'remainingBefore': _controller.remainingIntake.value,
        });
        // Optimistically update UI
        _controller.apiIntakeAmount.value += ml;
        _controller.remainingIntake.value =
            _controller.dailyTarget.value - _controller.apiIntakeAmount.value;
        _controller.updateWaterLevel(
            _controller.apiIntakeAmount.value / _controller.dailyTarget.value);
        _isSnackbarActive = true; // Show snackbar, hide buttons
      });

      // if (!_isNavigatingBack && mounted) {
      //   ScaffoldMessenger.of(context).showSnackBar(
      //     SnackBar(
      //       duration: const Duration(seconds: 5),
      //       padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      //       elevation: 0,
      //       behavior: SnackBarBehavior.floating,
      //       shape: RoundedRectangleBorder(
      //         borderRadius: BorderRadius.circular(10),
      //         side: const BorderSide(color: Colors.transparent),
      //       ),
      //       backgroundColor: Colors.black.withOpacity(0.9),
      //       content: Row(
      //         mainAxisAlignment: MainAxisAlignment.spaceBetween,
      //         children: [
      //           Expanded(
      //               child: Text('Adding $ml ml',
      //                   style: const TextStyle(color: Colors.white))),
      //           TextButton(
      //             child: const Text('Undo', style: TextStyle(color: Colors.green)),
      //             onPressed: () {
      //               ScaffoldMessenger.of(context).hideCurrentSnackBar();
      //               _undoWaterIntake();
      //             },
      //           ),
      //           TextButton(
      //             child: const Text('Confirm',
      //                 style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
      //             onPressed: () {
      //               ScaffoldMessenger.of(context).hideCurrentSnackBar();
      //               _finalizeWaterIntake();
      //             },
      //           ),
      //         ],
      //       ),
      //     ),
      //   );
      // }

      // Start auto-confirm timer for the latest intake
      _undoTimer?.cancel();
      _undoTimer = Timer(const Duration(seconds: 5), () {
        if (mounted) {
          _finalizeWaterIntake();
        }
      });
      return;
    }

    // Confirmed state - process pending intakes sequentially
    if (_isProcessingIntake || _pendingIntakes.isEmpty) return;

    setState(() => _isProcessingIntake = true);

    try {
      // Process the first pending intake
      final pendingIntake = _pendingIntakes.first;
      final int mlToSave = pendingIntake['ml'];

      final response = await Services.createWaterIntake(
        childId: foodController.childId.value,
        parentId: parentId.toString(),
        intakeQuantity: mlToSave.toString(),
        createdBy: foodController.name.string,
      );

      final data = response['data'];
      final consumed = data['TotalInTake'] ?? 0;
      final remaining = data['NeedToAchieve'] ?? 0;
      final isCompleted = response['data']['isCompleted'] ?? false;

      // Update controller with API response
      _controller.updateFromApiResponse(consumed, remaining);
      _inputController.clear();

      // Remove the processed intake from the queue
      setState(() {
        _pendingIntakes.removeAt(0);
        _lastConfirmedIntake = consumed;
        _lastConfirmedRemaining = remaining;
        _isSnackbarActive = _pendingIntakes.isNotEmpty; // Keep snackbar active if queue not empty
      });

      // Show completion dialog if target is met
      if (isCompleted && !_showConfetti && !_isDialogShown && mounted) {
        setState(() {
          _playNotificationSound();
          _showConfetti = true;
          _isDialogShown = true;
        });
        _confettiController.play();
        Future.delayed(Duration(seconds: 1), () {
          if (mounted) showCompletionDialog(context);
        });
      }

      // Show success snackbar
      if (mounted) {
        Get.rawSnackbar(
          snackPosition: SnackPosition.TOP,
          backgroundColor: Colors.transparent,
          margin: const EdgeInsets.only(top: 16, left: 300),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          animationDuration: Duration.zero,
          borderRadius: 10,
          duration: const Duration(seconds: 1),
          isDismissible: true,
          dismissDirection: DismissDirection.startToEnd,
          snackStyle: SnackStyle.FLOATING,
          forwardAnimationCurve: Curves.easeOutCirc,
          barBlur: 10,
          messageText: SizedBox(
            width: MediaQuery.of(context).size.width * 0.4,
            child: Row(
              children: [
                Text(
                  "$mlToSave ml added!",
                  style: const TextStyle(
                      color: Colors.orangeAccent, fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 5),
                const Icon(Icons.thumb_up, color: Colors.green),
              ],
            ),
          ),
        );
      }

      // Process next intake in the queue
      if (_pendingIntakes.isNotEmpty && mounted) {
        _finalizeWaterIntake();
      }
    } catch (e) {
      // Rollback only the failed intake
      if (mounted && _pendingIntakes.isNotEmpty) {
        setState(() {
          _pendingIntakes.removeAt(0);
          _controller.apiIntakeAmount.value = _lastConfirmedIntake;
          _controller.remainingIntake.value = _lastConfirmedRemaining;
          _controller.updateWaterLevel(
              _controller.apiIntakeAmount.value / _controller.dailyTarget.value);
          _isSnackbarActive = _pendingIntakes.isNotEmpty; // Update snackbar state
        });
        Get.snackbar(
          'Error',
          'Failed to save $ml ml: ${e.toString()}',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red.shade100,
          colorText: Colors.black,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessingIntake = false);
      }
    }
  }

  void _undoWaterIntake() {
    _undoTimer?.cancel();
    _undoTimer = null;
    if (mounted && _pendingIntakes.isNotEmpty) {
      setState(() {
        final lastIntake = _pendingIntakes.removeLast();
        _controller.apiIntakeAmount.value = _lastConfirmedIntake;
        _controller.remainingIntake.value = _lastConfirmedRemaining;
        _controller.updateWaterLevel(
            _controller.apiIntakeAmount.value / _controller.dailyTarget.value);
        _isSnackbarActive = _pendingIntakes.isNotEmpty; // Hide buttons if queue not empty
      });
      Get.snackbar(
        'Undo',
        'Water intake undone',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.orange.shade100,
        colorText: Colors.black,
      );
    }
  }
  // void _showEditWaterTargetDialog() {
  //   final currentTarget = _controller.dailyTarget.value;
  //   final TextEditingController targetController = TextEditingController(
  //     text: currentTarget.toString(),
  //   );
  //
  //   showDialog(
  //     context: context,
  //     builder: (context) => AlertDialog(
  //       title: const Text('Edit Water Target'),
  //       content: Column(
  //         mainAxisSize: MainAxisSize.min,
  //         children: [
  //           const Text('Enter new daily water intake target (ml):'),
  //           const SizedBox(height: 16),
  //           TextField(
  //             controller: targetController,
  //             keyboardType: TextInputType.number,
  //             inputFormatters: [FilteringTextInputFormatter.digitsOnly],
  //             decoration: const InputDecoration(
  //               border: OutlineInputBorder(),
  //               hintText: 'e.g. 2000',
  //             ),
  //           ),
  //         ],
  //       ),
  //       actions: [
  //         TextButton(
  //           onPressed: () => Navigator.pop(context),
  //           child: const Text('Cancel'),
  //         ),
  //         TextButton(
  //           onPressed: () async {
  //             final newTarget = int.tryParse(targetController.text);
  //             if (newTarget != null && newTarget > 0) {
  //               Navigator.pop(context);
  //               try {
  //                 setState(() => _isLoading = true);
  //                 await _controller.updateWaterTarget(newTarget);
  //                 await fetchWaterIntakeStats();
  //               } catch (e) {
  //                 Get.snackbar(
  //                   'Error',
  //                   'Failed to update target: ${e.toString()}',
  //                   snackPosition: SnackPosition.BOTTOM,
  //                 );
  //               } finally {
  //                 if (mounted) {
  //                   setState(() => _isLoading = false);
  //                 }
  //               }
  //             } else {
  //               Get.snackbar(
  //                 'Invalid Input',
  //                 'Please enter a valid positive number',
  //                 snackPosition: SnackPosition.BOTTOM,
  //               );
  //             }
  //           },
  //           child: const Text('Update'),
  //         ),
  //       ],
  //     ),
  //   );
  // }
  ///
  // Future<void> _showEditWaterTargetDialog() async {
  //   final currentTarget = _controller.dailyTarget.value;
  //   final TextEditingController targetController = TextEditingController(
  //     text: currentTarget.toString(),
  //   );
  //
  //   showDialog(
  //     context: context,
  //     barrierDismissible: false,
  //     builder: (context) => AlertDialog(
  //       backgroundColor: Theme.of(context).cardColor,
  //       shape: RoundedRectangleBorder(
  //         borderRadius: BorderRadius.circular(25),
  //           side:BorderSide(color: Colors.white12)
  //       ),
  //       title:  Text(
  //         'Edit Water Target',
  //         style: TextStyle(
  //           color: Theme.of(context).primaryColor,
  //           fontWeight: FontWeight.bold,
  //         ),
  //       ),
  //       content: Column(
  //         mainAxisSize: MainAxisSize.min,
  //         children: [
  //            Text(
  //             'Enter new daily water intake target (ml):',
  //             style: TextStyle(
  //               color:  Theme.of(context).primaryColor,
  //               fontSize: 14,
  //             ),
  //           ),
  //            SizedBox(height: 16),
  //           TextField(
  //             controller: targetController,
  //             keyboardType: TextInputType.number,
  //             inputFormatters: [FilteringTextInputFormatter.digitsOnly],
  //             decoration: InputDecoration(
  //               filled: true,
  //               fillColor: Colors.grey.shade600,
  //                 border: OutlineInputBorder(
  //                 borderRadius: BorderRadius.circular(10),
  //                   borderSide:BorderSide(color: Colors.white12)
  //               ),
  //               suffixText:"ml",
  //               suffixStyle: TextStyle(color:  Theme.of(context).primaryColor),
  //               hintText: 'Eg: 2000',
  //               hintStyle:  TextStyle(color: Colors.grey),
  //             ),
  //           ),
  //         ],
  //       ),
  //       actions: [
  //         TextButton(
  //           onPressed: () => Navigator.pop(context),
  //           child: const Text(
  //             'Cancel',
  //             style: TextStyle(color: Colors.grey),
  //           ),
  //         ),
  //         ElevatedButton(
  //           style: ElevatedButton.styleFrom(
  //             backgroundColor:  Color(0xFF4583CA),
  //             shape: RoundedRectangleBorder(
  //               borderRadius: BorderRadius.circular(8),
  //             ),
  //           ),
  //           onPressed: () async {
  //             final newTarget = int.tryParse(targetController.text);
  //             if (newTarget != null && newTarget > 0) {
  //               Navigator.pop(context);
  //               try {
  //                 setState(() => _isLoading = true);
  //                 await _controller.updateWaterTarget(newTarget);
  //                 await fetchWaterIntakeStats();
  //               } catch (e) {
  //                 Get.snackbar(
  //                   'Error',
  //                   'Failed to update target: ${e.toString()}',
  //                   snackPosition: SnackPosition.BOTTOM,
  //                   backgroundColor: Colors.red.shade100,
  //                   colorText: Colors.black,
  //                 );
  //               } finally {
  //                 if (mounted) {
  //                   setState(() => _isLoading = false);
  //                 }
  //               }
  //             } else {
  //               Get.snackbar(
  //                 'Invalid Input',
  //                 'Please enter a valid positive number',
  //                 snackPosition: SnackPosition.BOTTOM,
  //                 backgroundColor: Colors.orange.shade100,
  //                 colorText: Colors.black,
  //               );
  //             }
  //           },
  //           child:  Text('Update',style:TextStyle(color:  Theme.of(context).primaryColor),),
  //         ),
  //       ],
  //     ),
  //   );
  // }

  Future<void> _showEditWaterTargetDialog() async {
    final currentTarget = _controller.dailyTarget.value;
    final TextEditingController targetController = TextEditingController(
      text: currentTarget.toString(),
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "Edit Water Target",
              style: TextStyle(
                color:Color(0XFF045b31),
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 20),
            TextField(
              controller: targetController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: "Enter daily water target (ml)",
                labelStyle: TextStyle(color: Color(0XFF045b31)),
                filled: true,
                fillColor: Colors.grey[900],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                suffixText: "ml",
                suffixStyle: TextStyle(color: Colors.white),
              ),
            ),
            SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: Color(0XFF045b31)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text("Cancel",
                        style: TextStyle(color: Color(0XFF045b31))),
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0XFF045b31),
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: () async {
                      final newTarget = int.tryParse(targetController.text);
                      if (newTarget == null || newTarget <= 0) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content:
                            Text("Please enter a valid positive number"),
                          ),
                        );
                        return;
                      }

                      Navigator.of(context).pop();
                      try {
                        setState(() => _isLoading = true);
                        await _controller.updateWaterTarget(newTarget);
                        await fetchWaterIntakeStats();
                      } catch (e) {
                        Get.snackbar(
                          'Error',
                          'Failed to update target: ${e.toString()}',
                          snackPosition: SnackPosition.BOTTOM,
                          backgroundColor: Colors.red.shade100,
                          colorText: Colors.black,
                        );
                      } finally {
                        if (mounted) {
                          setState(() => _isLoading = false);
                        }
                      }
                    },
                    child: Text("Submit"),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // void _undoWaterIntake() {
  //   _undoTimer?.cancel();
  //   _undoTimer = null;
  //   if (mounted && _pendingIntakes.isNotEmpty) {
  //     setState(() {
  //       final lastIntake = _pendingIntakes.removeLast();
  //       _controller.apiIntakeAmount.value = _lastConfirmedIntake;
  //       _controller.remainingIntake.value = _lastConfirmedRemaining;
  //       _controller.updateWaterLevel(
  //           _controller.apiIntakeAmount.value / _controller.dailyTarget.value);
  //     });
  //     Get.snackbar(
  //       'Undo',
  //       'Water intake undone',
  //       snackPosition: SnackPosition.BOTTOM,
  //       backgroundColor: Colors.orange.shade100,
  //       colorText: Colors.black,
  //     );
  //   }
  // }

  void _finalizeWaterIntake() {
    _undoTimer?.cancel();
    _undoTimer = null;
    if (_pendingIntakes.isNotEmpty) {
      setState(() => _isSnackbarActive = true); // Ensure buttons remain hidden
      saveWaterIntake(_pendingIntakes.first['ml'], isConfirmed: true);
    } else {
      setState(() => _isSnackbarActive = false); // Show buttons when queue is empty
    }
  }
  void triggerFlyAnimation(int amount, Offset buttonPosition) {
    if (!mounted) return;

    setState(() {
      flyAmount = amount;
      flyingOffset = buttonPosition;
      isFlying = true;
    });

    Future.delayed(const Duration(milliseconds: 700), () {
      if (mounted) {
        setState(() => isFlying = false);
      }
    });
  }

  Future<void> _handleWeekTap() async {
    if (_debounce?.isActive ?? false) return;
    setState(() => _isWeekHistoryLoading = true);
    _debounce = Timer(Duration(milliseconds: 600), () async {
      try {
        await fetchWaterIntakeStats();
        if (mounted) {
          _LastWeek(context);
        }
      } catch (e) {
        print('Error in _handleWeekTap: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to load week history: $e')),
          );
        }
      } finally {
        if (mounted) {
          setState(() => _isWeekHistoryLoading = false);
        }
      }
    });
  }

  Future<void> _handleHistoryTap() async {
    if (_debounce?.isActive ?? false) return;
    setState(() => _isHistoryLoading = true);
    _debounce = Timer(Duration(milliseconds: 600), () async {
      try {
        await fetchWaterIntakeStats();
        if (mounted) {
          _showWaterHistoryBottomSheet(context);
        }
      } catch (e) {
        print('Error in _handleHistoryTap: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to load history: $e')),
          );
        }
      } finally {
        if (mounted) {
          setState(() => _isHistoryLoading = false);
        }
      }
    });
  }

  Future<void> fetchWaterIntakeStats() async {
    try {
      final result = await Services.getWaterIntakeByDate(
        childId: foodController.childId.value,
      );
      final consumed = result['TotalInTake'] ?? 0;
      final remaining = result['NeedToAchieve'] ?? 0;
      final isCompleted = result['isCompleted'] ?? false;
      final dailyTarget =
          result['watertarget'] ?? foodController.waterTarget.value;
      _waterHistory =
      List<Map<String, dynamic>>.from(result['waterIntake'] ?? []);

      _controller.updateFromApiResponse(consumed, remaining,
          dailyTarget: dailyTarget);
      if (isCompleted && !_showConfetti && mounted) {
        setState(() => _showConfetti = true);
        _playNotificationSound();
        _confettiController.play();
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) {
            Get.snackbar(
              "Awesome job!",
              "you've reached your daily goal! Stay hydrated and keep pushing forward – you're doing great!",
              snackPosition: SnackPosition.TOP,
              duration: const Duration(seconds: 5),
              backgroundColor: Colors.white70,
              colorText: Colors.black,
            );
          }
        });
      }
    } catch (e) {
      print("❌ Failed to load initial water intake: $e");
    }
  }

  void _playNotificationSound() async {
    try {
      await _audioPlayer.play(AssetSource('drinkcomplete.wav'));
    } catch (e) {
      print("Error playing notification sound: $e");
    }
  }

  void _showWaterHistoryBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      backgroundColor: Colors.transparent.withOpacity(0.9),
      builder: (_) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.5,
          padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Column(
            children: [
              // Draggable handle indicator
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.grey[600],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              // Title
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: const Text(
                  "Today's Intakes",
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
              // Content
              Expanded(
                child: _waterHistory.isEmpty
                    ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.water_drop,
                        size: 50,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        "No Water Intake Recorded",
                        style: TextStyle(
                          fontSize: 18,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                )
                    : ListView.builder(
                  itemCount: _waterHistory.length,
                  itemBuilder: (context, index) {
                    final entry = _waterHistory[index];
                    final quantity = entry['intakeQuantity'];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      color: Colors.transparent.withOpacity(0.05),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: Colors.blue.withOpacity(0.2),
                          width: 1,
                        ),
                      ),
                      child: ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.blue.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.water_drop,
                            color: Colors.blue[300],
                          ),
                        ),
                        title: Text(
                          "$quantity ml",
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        subtitle: Text(
                          formatUtcTime(entry['intakeTime']),
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.7),
                          ),
                        ),
                        trailing: Text(
                          "${intl.DateFormat('EEE').format(DateTime.parse(entry['intakeTime']).toLocal())}",
                          style: TextStyle(
                            color: Colors.blue[200],
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // void _LastWeek(BuildContext context) {
  //   showModalBottomSheet(
  //     context: context,
  //     isScrollControlled: true,
  //     shape: RoundedRectangleBorder(
  //       borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
  //     ),
  //     builder: (_) {
  //       return DraggableScrollableSheet(
  //         expand: false,
  //         maxChildSize: 0.9,
  //         minChildSize: 0.5,
  //         initialChildSize: 0.5, // Start with a reasonable size
  //         builder: (context, scrollController) {
  //           return GestureDetector(
  //             behavior: HitTestBehavior.opaque, // Makes the entire area draggable
  //             onVerticalDragUpdate: (details) {
  //               scrollController.jumpTo(scrollController.offset - details.delta.dy);
  //             },
  //             child: WaterIntakeHistoryPage(
  //               intakeHistory: intakeHistory,
  //               scrollController: scrollController,
  //             ),
  //           );
  //         },
  //       );
  //     },
  //   );
  // }
  void _LastWeek(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      backgroundColor: Color(0xFF0D1B2A),
      builder: (_) {
        return DraggableScrollableSheet(
          expand: false,
          maxChildSize: 0.9,
          minChildSize: 0.5,
          initialChildSize: 0.5,
          builder: (context, scrollController) {
            return Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF0D1B2A),
                    Color(0xFF1B263B),
                    Color(0xFF415A77),
                  ],
                ),
              ),
              child: Column(
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.grey[600],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  // Scrollable content
                  Expanded(
                    child: WaterIntakeHistoryPage(
                      scrollController: scrollController,
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  String formatUtcTime(String utcTime) {
    try {
      final dateTime = DateTime.parse(utcTime);
      return intl.DateFormat('h:mm a').format(dateTime);
    } catch (e) {
      print('Error formatting UTC time: $utcTime, error: $e');
      return utcTime;
    }
  }

  @override
  Widget build(BuildContext context) {
    final FoodController controller = Get.put(FoodController());
    return WillPopScope(
      onWillPop: () async {
        _isNavigatingBack = true;
        if (_pendingMl != null) {
          _finalizeWaterIntake();
        }
        Get.offAll(BottomNavigation(
          index: widget.currentIndex,
          age: controller.age.value,
          gender: controller.gender.value,
          bmi: controller.bmi.value,
          childId: controller.childId.value,
        ));
        return false;
      },
      child: SafeArea(
        bottom: true,
        top: true,
        child: Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            leading: IconButton(
              onPressed: () {
                _isNavigatingBack = true;
                if (_pendingMl != null) {
                  _finalizeWaterIntake();
                }
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => BottomNavigation(
                      index: widget.currentIndex,
                      age: controller.age.value,
                      gender: controller.gender.value,
                      bmi: controller.bmi.value,
                      childId: controller.childId.value,
                    ),
                  ),
                );
              },
              icon: const Icon(
                CupertinoIcons.back,
                size: 20,
                color: Colors.white,
              ),
            ),
            automaticallyImplyLeading: false,
            title:
            const Text('Water Time', style: TextStyle(color: Colors.white)),
            backgroundColor: const Color(0xFF0D1B2A),
            actions: [
              IconButton(
                icon: const Icon(Icons.edit, color: Colors.white),
                onPressed: _showEditWaterTargetDialog,
              ),
            ],
          ),
          body: Stack(
            children: [
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0xFF0D1B2A),
                      Color(0xFF1B263B),
                      Color(0xFF415A77),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
              SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.max,
                  children: [
                    const SizedBox(height: 20),
                    _buildWaterLoadingAnimation(),
                    const SizedBox(height: 10),
                    // if (_isSnackbarActive == false)
                    _buildIntakeControls(),
                    const SizedBox(height: 5),
                    _buildDailyStats(),
                  ],
                ),
              ),
              if (isFlying)
                Positioned(
                  top: flyingOffset.dy - 100,
                  left: flyingOffset.dx,
                  child: AnimatedOpacity(
                    opacity: isFlying ? 1 : 0,
                    duration: const Duration(milliseconds: 700),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.0, end: 1.0),
                      duration: const Duration(milliseconds: 3000),
                      builder: (_, value, child) {
                        final fontSize = lerpDouble(4.0, 35.0, value)!;
                        final verticalOffset = lerpDouble(0, -100, value)!;
                        return Transform.translate(
                          offset: Offset(0, verticalOffset),
                          child: Text(
                            '+$flyAmount ml',
                            style: TextStyle(
                              fontSize: fontSize,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFFE64A11),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              if (_showConfetti)
                Align(
                  alignment: Alignment.topCenter,
                  child: ConfettiWidget(
                    confettiController: _confettiController,
                    blastDirectionality: BlastDirectionality.explosive,
                    numberOfParticles: 10, // 🔽 Fewer particles
                    gravity: 0.7, // 🔼 Higher gravity = shorter travel
                    emissionFrequency:
                    0.02, // 🔽 Slows emission rate (optional for continuous)
                    maxBlastForce: 10, // 🔽 Lower blast force = shorter distance
                    minBlastForce: 5, // 🔽 Minimum blast force also reduced
                    shouldLoop: false,
                    colors: const [
                      Colors.green,
                      Colors.blue,
                      Colors.pink,
                      Colors.orange,
                      Colors.purple
                    ],
                    createParticlePath: (size) => drawStarPath(),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWaterLoadingAnimation() {
    String gender = foodController.gender.value.toLowerCase();
    bool isFemale = ['female', 'girl', 'girls'].contains(gender);
    return Obx(() {
      return Center(
        child: Stack(
          alignment: Alignment.center,
          children: [
            ShaderMask(
              shaderCallback: (Rect bounds) {
                return LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    const Color(0xBD42A5F5),
                    const Color(0x9D353132),
                  ],
                  stops: [
                    _controller.waterLevel.value,
                    _controller.waterLevel.value
                  ],
                ).createShader(bounds);
              },
              blendMode: BlendMode.srcATop,
              child: Image.asset(
                isFemale ? 'assets/human_girl.png' : 'assets/human_body3.png',
                width: MediaQuery.of(context).size.width * 0.6,
                height: MediaQuery.of(context).size.height * 0.4,
                fit: BoxFit.fitHeight,
              ),
            ),
            Positioned(
              bottom: 5,
              left: 15,
              top: 200,
              child: Column(
                children: [
                  Text(
                    "${(_controller.apiIntakeAmount.value).toStringAsFixed(0)}ml",
                    style: const TextStyle(
                      fontSize: 20.0,
                      fontWeight: FontWeight.w900,
                      color: Colors.blue,
                    ),
                  ),
                  Text(
                    "${(_controller.waterLevel.value * 100).toStringAsFixed(0)}%",
                    style: const TextStyle(fontSize: 12.0, color: Colors.green),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  // Widget _buildIntakeControls() {
  //   return Column(
  //     mainAxisAlignment: MainAxisAlignment.center,
  //     children: [
  //       const SizedBox(height: 20),
  //       Row(
  //         mainAxisAlignment: MainAxisAlignment.spaceAround,
  //         children: [
  //           Column(
  //             children: [
  //               _buildQuickAddButton(100, Icons.water_drop),
  //               const Text('100 ml',
  //                   style: TextStyle(
  //                       color: Colors.white,
  //                       fontSize: 12,
  //                       fontWeight: FontWeight.w500)),
  //             ],
  //           ),
  //           Column(
  //             children: [
  //               _buildQuickAddButton(200, Icons.add),
  //               const Text('+200 ml',
  //                   style: TextStyle(
  //                       color: Colors.white,
  //                       fontSize: 12,
  //                       fontWeight: FontWeight.w500)),
  //             ],
  //           ),
  //           Column(
  //             children: [
  //               _buildQuickAddButton(300, Icons.add),
  //               const Text('+300 ml',
  //                   style: TextStyle(
  //                       color: Colors.white,
  //                       fontSize: 12,
  //                       fontWeight: FontWeight.w500)),
  //             ],
  //           ),
  //           Column(
  //             children: [
  //               _buildQuickAddButton(500, Icons.add),
  //               const Text('+500 ml',
  //                   style: TextStyle(
  //                       color: Colors.white,
  //                       fontSize: 12,
  //                       fontWeight: FontWeight.w500)),
  //             ],
  //           ),
  //         ],
  //       ),
  //       const SizedBox(height: 20),
  //     ],
  //   );
  // }
  Widget _buildIntakeControls() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: _isSnackbarActive
          ? Container(
        key: ValueKey('snackbar'),
        margin: const EdgeInsets.symmetric(horizontal: 10),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.9),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Adding ${_pendingIntakes.last['ml']} ml',
                style: const TextStyle(color: Colors.white),
              ),
            ),
            TextButton(
              child: const Text('Undo', style: TextStyle(color: Colors.green)),
              onPressed: () {
                _undoWaterIntake();
              },
            ),
            TextButton(
              child: const Text('Confirm',
                  style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
              onPressed: () {
                _finalizeWaterIntake();
              },
            ),
          ],
        ),
      )
          : Column(
        key: ValueKey('buttons'),
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Column(
                children: [
                  _buildQuickAddButton(100, Icons.water_drop),
                  const Text('100 ml',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w500)),
                ],
              ),
              Column(
                children: [
                  _buildQuickAddButton(200, Icons.add),
                  const Text('+200 ml',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w500)),
                ],
              ),
              Column(
                children: [
                  _buildQuickAddButton(300, Icons.add),
                  const Text('+300 ml',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w500)),
                ],
              ),
              Column(
                children: [
                  _buildQuickAddButton(500, Icons.add),
                  const Text('+500 ml',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w500)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
  Widget _buildQuickAddButton(int amount, IconData icon) {
    return AnimatedOpacity(
      opacity: _isSnackbarActive ? 0.0 : 1.0, // Fade out when snackbar is active
      duration: const Duration(milliseconds: 200),
      child: Builder(
        builder: (context) {
          return GestureDetector(
            onTap: _isSnackbarActive
                ? null
                : () {
              // Debounce rapid clicks
              if (_debounce?.isActive ?? false) return;
              _debounce = Timer(Duration(milliseconds: 300), () {
                final renderBox = context.findRenderObject() as RenderBox?;
                if (renderBox == null) return;

                final size = renderBox.size;
                final offset = renderBox.localToGlobal(Offset.zero);
                final center = offset + Offset(size.width / 2, size.height / 2);

                triggerFlyAnimation(amount, center);
                saveWaterIntake(amount);
              });
            },
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.blue, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.9),
                    blurRadius: 4,
                    spreadRadius: 1,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 3),
                  Icon(icon, color: Colors.blue, size: 23),
                  const SizedBox(height: 3),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDailyStats() {
    return Obx(() {
      return Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Colors.white, Colors.white70],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Text(
                    'Daily Hydration',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // InkWell(
                      //   child: Row(
                      //     children: [
                      //       const Text("History", style: TextStyle(color: Colors.black)),
                      //       const Icon(Icons.arrow_drop_down, color: Colors.black),
                      //     ],
                      //   ),
                      //   onTap: _handleHistoryTap,
                      // ),
                      ElevatedButton(
                        onPressed: _isHistoryLoading ? null : _handleHistoryTap,
                        style: ElevatedButton.styleFrom(
                          padding:
                          EdgeInsets.symmetric(horizontal: 5, vertical: 5),
                          backgroundColor: Colors.transparent,
                          shadowColor:
                          Colors.transparent, // Removes elevation shadow
                          elevation: 0,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_isHistoryLoading)
                              SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.black,
                                ),
                              )
                            else
                              Icon(Icons.arrow_drop_down, color: Colors.black),
                            SizedBox(width: 8),
                            Text(
                              'History',
                              style:
                              TextStyle(color: Colors.black, fontSize: 16),
                            ),
                          ],
                        ),
                      ),
                      ElevatedButton(
                        onPressed:
                        _isWeekHistoryLoading ? null : _handleWeekTap,
                        style: ElevatedButton.styleFrom(
                          padding:
                          EdgeInsets.symmetric(horizontal: 5, vertical: 5),
                          backgroundColor: Colors.transparent,
                          shadowColor:
                          Colors.transparent, // Removes elevation shadow
                          elevation: 0,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_isWeekHistoryLoading)
                              SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.black,
                                ),
                              )
                            else
                              Icon(Icons.arrow_drop_down, color: Colors.black),
                            SizedBox(width: 8),
                            Text(
                              'Week History',
                              style:
                              TextStyle(color: Colors.black, fontSize: 16),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Goal:',
                      style: TextStyle(fontSize: 16, color: Colors.black)),
                  Row(
                    children: [
                      Text('${_controller.dailyTarget} ml',
                          style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.green)),
                      SizedBox(
                        width: 5,
                      ),
                      GestureDetector(
                        onTap: _showEditWaterTargetDialog,
                        child: Container(
                          height: 22,
                          width: 22,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Theme.of(context).primaryColor,
                          ),
                          child: Icon(
                            Icons.edit,
                            color: Colors.green,
                            size: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Consumed:',
                      style: TextStyle(fontSize: 16, color: Colors.black)),
                  Text('${_controller.apiIntakeAmount.value} ml',
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black)),
                ],
              ),
              const SizedBox(height: 16),
              LinearProgressIndicator(
                value: _controller.waterLevel.value,
                backgroundColor: Colors.grey.shade200,
                color: Colors.blue,
                minHeight: 12,
                borderRadius: BorderRadius.circular(6),
              ),
            ],
          ),
        ),
      );
    });
  }

  void showCompletionDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white.withOpacity(1.0),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        titlePadding: const EdgeInsets.only(top: 10),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
        title: Icon(Icons.celebration_sharp, size: 50, color: Colors.amber),
        // title:  Icon(Icons.celebration_sharp, size: 60, color: Colors.amber),//
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Congratulations!',
                style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.black)),
            const SizedBox(height: 10),
            const Text('You\'ve reached your daily water intake goal!',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.normal,
                    color: Colors.black38)),
          ],
        ),
        actions: [
          TextButton(
            child: const Text('OK',
                style: TextStyle(fontSize: 18, color: Colors.black38)),
            onPressed: () {
              setState(() => _showConfetti = false);
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }

  Path drawStarPath() {
    const double starRadius = 10;
    const int points = 5;
    final double angle = (math.pi * 2) / points;
    Path path = Path();
    for (int i = 0; i < points; i++) {
      double x = starRadius * math.cos(angle * i);
      double y = starRadius * math.sin(angle * i);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    return path;
  }
}
