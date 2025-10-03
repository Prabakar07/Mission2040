
import 'package:dietplanner/Services/Services.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:liquid_progress_indicator_v2/liquid_progress_indicator.dart';
import '../GetX/GetXController.dart';

class WaterIntakeHistoryPage extends StatefulWidget {
  // final List<Map<String, dynamic>> intakeHistory;
  final ScrollController scrollController;

  WaterIntakeHistoryPage({required this.scrollController,});

  @override
  _WaterIntakeHistoryPageState createState() => _WaterIntakeHistoryPageState();
}

class _WaterIntakeHistoryPageState extends State<WaterIntakeHistoryPage>
    with SingleTickerProviderStateMixin {
  final FoodController foodController = Get.put(FoodController());
  late AnimationController _controller;
  late Animation<double> _animation;
  Map<String, dynamic>? _bestDay;
  double _averageIntake = 0;
  List<Map<String, dynamic>> intakeHistory = [];
  bool isLoading = true;
  Map<String, dynamic>? _hoveredBar;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 200),
    );
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutQuart,
    );
    _fetchIntakeHistory();
    // _calculateStats();
    _startInitialAnimation();
    // _controller.forward();
  }

  void _startInitialAnimation() {
    _controller.forward(from: 0.0).whenComplete(() {
      if (mounted) {
        setState(() {}); // Force rebuild to set final value
      }
    });
  }

  String formatDate(String rawDate) {
    try {
      DateTime date = DateTime.parse(rawDate); // expects "yyyy-MM-dd"
      return DateFormat('d MMM yyyy').format(date); // e.g. "6 Mar 2025"
    } catch (e) {
      return rawDate; // fallback in case parsing fails
    }
  }

  void _calculateStats() {
    // Check if intakeHistory is null or empty
    if (intakeHistory.isEmpty) {
      print('intakeHistory is empty, setting defaults');
      _averageIntake = 0;
      _bestDay = null;
      return;
    }

    try {
      // Calculate total with null safety and type handling
      final total = intakeHistory.fold<double>(0.0, (sum, item) {
        final intake = item['intake'];
        double intakeValue;
        if (intake is num) {
          intakeValue = intake.toDouble();
        } else if (intake is String) {
          intakeValue = double.tryParse(intake) ?? 0.0;
        } else {
          intakeValue = 0.0;
        }
        print('Intake for ${item['date']}: $intakeValue');
        return sum + intakeValue;
      });

      // Calculate average
      _averageIntake = total / intakeHistory.length;
      print('Total intake: $total, Average intake: $_averageIntake');

      // Find best day
      _bestDay = intakeHistory.reduce((a, b) {
        final aIntake = (a['intake'] is num
            ? a['intake'].toDouble()
            : double.tryParse(a['intake'].toString()) ?? 0.0);
        final bIntake = (b['intake'] is num
            ? b['intake'].toDouble()
            : double.tryParse(b['intake'].toString()) ?? 0.0);
        return aIntake >= bIntake ? a : b;
      });
      print('Best day: ${_bestDay?['date']} with ${_bestDay?['intake']}ml');
    } catch (e, stackTrace) {
      print('Error in _calculateStats: $e');
      print('Stack trace: $stackTrace');
      _averageIntake = 0;
      _bestDay = null;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    //widget.scrollController.dispose();

    super.dispose();
  }


  Future<void> _fetchIntakeHistory() async {
    setState(() => isLoading = true);
    try {
      final response = await Services.getWeeklyReport(foodController.childId.value);
      print('Raw API response: $response');

      // Validate response
      if (response == null || response is! List || response.isEmpty) {
        print('Invalid or empty API response');
        setState(() {
          intakeHistory = [];
          _calculateStats();
          isLoading = false;
        });
        return;
      }

      final today = DateTime.now();
      final List<Map<String, dynamic>> filledHistory = [];

      for (int i = 6; i >= 0; i--) {
        final date = today.subtract(Duration(days: i));
        final formattedDate = DateFormat('yyyy-MM-dd').format(date);
        final dayLabel = DateFormat('E').format(date);

        // Find matching data
        Map<String, dynamic>? apiData;
        try {
          apiData = response.firstWhere(
                (item) {
              final createdAt = item['createdAt']?.toString();
              if (createdAt == null) return false;
              try {
                return DateFormat('yyyy-MM-dd')
                    .format(DateTime.parse(createdAt)) ==
                    formattedDate;
              } catch (e) {
                print('Error parsing createdAt: $createdAt, error: $e');
                return false;
              }
            },
          );
        } catch (e) {
          print('Error processing item: $e');
        }

        filledHistory.add({
          'date': formattedDate,
          'day': dayLabel,
          'intake': apiData != null
              ? (apiData['TotalInTake'] is num
              ? apiData['TotalInTake']
              : double.tryParse(apiData['TotalInTake']?.toString() ?? '0') ??
              0)
              : 0,
          'target': apiData != null
              ? (apiData['watertarget'] is num
              ? apiData['watertarget']
              : double.tryParse(apiData['watertarget']?.toString() ?? '2000') ??
              2000)
              : 2000,
          'isCompleted': apiData?['isCompleted'] ?? false,
        });
      }

      print('Processed history: $filledHistory');
      setState(() {
        intakeHistory = filledHistory;
        _calculateStats();
        isLoading = false;
      });
    } catch (e, stackTrace) {
      print('Error fetching history: $e');
      print('Stack trace: $stackTrace');
      setState(() {
        intakeHistory = [];
        _calculateStats();
        isLoading = false;
      });
    }
  }
  Widget build(BuildContext context) {
    if (isLoading) {
      return SafeArea(
        bottom: true,
        top: true,
        child: Scaffold(
          backgroundColor: Color(0xFF0D1B2A),
          body: Center(
            child: CircularProgressIndicator(color: Colors.blueAccent),
          ),
        ),
      );
    }

    // Only show "No data" if fetch is complete and list is still empty
    if (intakeHistory.isEmpty) {
      return SafeArea(
        bottom: true,
        top: true,
        child: Scaffold(
          backgroundColor: Color(0xFF0D1B2A),
          body: Center(
            child: Text(
              'No data available',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ),
      );
    }

      return SafeArea(
        bottom: true,
        top: true,
        child: Scaffold(
        body:  Container(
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
          child: SafeArea(
            child: SingleChildScrollView(
              controller: widget.scrollController,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: MediaQuery.of(context).size.height,
                ),
                child: IntrinsicHeight(
                  child: Column(
                    children: [
                      // Week Summary Section
                      Padding(
                        padding: EdgeInsets.all(28.0),
                        child: Container(
                          padding: EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 8,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Text(
                                'Week Summary',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                children: [
                                  _buildSummaryItem(
                                    icon: Icons.local_drink,
                                    value: '${_averageIntake.round()}ml',
                                    label: 'Daily Average',
                                  ),
                                  _buildSummaryItem(
                                    icon: Icons.star,
                                    value: '${_bestDay?['intake']}ml',
                                    label: 'Best Day',
                                    isHighlighted: true,
                                  ),
                                  _buildSummaryItem(
                                    icon: Icons.check_circle,
                                    value: '${intakeHistory.where((item) => item['intake'] >= item['target']).length}',
                                    label: 'Days Met',
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: 24),
                      Text(
                        'Your Daily Water Intake',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Daily progress toward your ${foodController.waterTarget.value} goal',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.blue.shade300,
                        ),
                      ),
                      // Removed fixed height, use a constrained height with Flexible
                      SizedBox(
                        height: 450, // Constrain to a reasonable height
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          physics: NeverScrollableScrollPhysics(),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: intakeHistory.map((data) {
                              final progress = (data['intake'] / data['target']).clamp(0.0, 1.0) ?? 0.0;
                              final isTargetMet = data['intake'] >= data['target'];
                              final isBestDay = _bestDay?['date'] == data['date'];
                              final animatedProgress = progress * _animation.value;

                              return GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _hoveredBar = _hoveredBar == data ? null : data;
                                  });
                                },
                                child: MouseRegion(
                                  onEnter: (_) => setState(() => _hoveredBar = data),
                                  onExit: (_) => setState(() => _hoveredBar = null),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 8.0),
                                    child: SizedBox(
                                      width: 40, // Fixed width to control horizontal space
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          if (_hoveredBar == data)
                                            IntrinsicWidth(
                                              child: Container(
                                                padding: EdgeInsets.all(4),
                                                decoration: BoxDecoration(
                                                  color: Colors.white,
                                                  borderRadius: BorderRadius.circular(6),
                                                ),
                                                child: Text(
                                                  '${(data['intake'] / 1000).toStringAsFixed(2)}L',
                                                  style: TextStyle(
                                                    color: Colors.black,
                                                    fontSize: 10,
                                                  ),
                                                  softWrap: false,
                                                 // overflow: TextOverflow.visible,
                                                  // overflow: TextOverflow.clip, // Prevent overflow
                                                ),
                                              ),
                                            ),
                                          SizedBox(height: 8),
                                          TweenAnimationBuilder(
                                            tween: Tween<double>(begin: 0, end: 1),
                                            duration: Duration(milliseconds: 800),
                                            curve: Curves.easeOutBack,
                                            builder: (context, value, child) {
                                              final clampedValue = value.clamp(0.0, 1.0);
                                              return Transform.translate(
                                                offset: Offset(0, -20 * (1 - clampedValue)),
                                                child: Opacity(
                                                  opacity: clampedValue,
                                                  child: child,
                                                ),
                                              );
                                            },
                                            child: Text(
                                              '${(progress * 100).toInt()}%',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                                color: isTargetMet
                                                    ? Colors.green.shade700
                                                    : Colors.orange.shade700,
                                              ),
                                              overflow: TextOverflow.ellipsis, // Prevent overflow
                                            ),
                                          ),
                                          SizedBox(height: 8),
                                          AnimatedBar(
                                            progress: animatedProgress,
                                            isTargetMet: isTargetMet,
                                            date: formatDate(data["date"]),
                                            rawDate: data["date"],

                                            isBestDay: isBestDay,
                                            isHovered: _hoveredBar == data,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                      SizedBox(height: 24),
                     Padding(
                        padding: EdgeInsets.symmetric(horizontal: 48.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            LegendItem(color: Colors.green, text: 'Target Met'),
                            LegendItem(color: Colors.orange, text: 'Below Target'),
                            LegendItem(color: Colors.blueAccent, text: 'Best Day'),

                          ],
                        ),
                      ),
                      SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
            ),
      );
  }

  Widget _buildSummaryItem({
    required IconData icon,
    required String value,
    required String label,
    bool isHighlighted = false,
  }) {
    return Column(
      children: [
        Container(
          padding: EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isHighlighted ? Colors.blue.shade100 : Colors.white,
            shape: BoxShape.circle,
            border: Border.all(
              color: isHighlighted ? Colors.blue.shade400 : Colors.grey.shade300,
              width: 2,
            ),
          ),
          child: Icon(
            icon,
            color: isHighlighted ? Colors.blue.shade800 : Colors.blue.shade600,
            size: 24,
          ),
        ),
        SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.blue.shade300,
          ),
        ),
      ],
    );
  }
}

class AnimatedBar extends StatelessWidget {
  final double progress;
  final bool isTargetMet;
  final String date;
  final bool isBestDay;
  final bool isHovered;
  final String rawDate;


  const AnimatedBar({
    required this.progress,
    required this.isTargetMet,
    required this.date,
    this.isBestDay = false,
    required this.rawDate, // new
    this.isHovered = false,
  });

  @override
  Widget build(BuildContext context) {
    final isToday = DateTime.tryParse(rawDate)?.difference(DateTime.now()).inDays == 0;

    return Column(
      children: [
        Container(
          height: 150,
          width: MediaQuery.of(context).size.width * 0.08,
          decoration: BoxDecoration(
            color: Colors.blue.shade50,
            borderRadius: BorderRadius.only(topLeft:Radius.circular(12),topRight: Radius.circular(12)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 6,
                offset: Offset(0, 3),
              ),
            ],
            border: isBestDay
                ? Border.all(
              color: Colors.white,
              width: 2,
            )
                : null,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.only(topLeft:Radius.circular(12),topRight: Radius.circular(12)),
            child: LiquidLinearProgressIndicator(
              value: progress,
              valueColor: AlwaysStoppedAnimation<Color>(
                isBestDay
                    ? Colors.blue.shade400
                    : isTargetMet
                    ? Colors.green.shade400
                    : Colors.orange.shade400,
              ),
              backgroundColor: Colors.transparent,
              borderRadius: 0,
              direction: Axis.vertical,
              center: isHovered
                  ? Text(
                '',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              )
                  : null,
            ),
          ),
        ),
        SizedBox(height: 8),
        TweenAnimationBuilder(
          tween: Tween<double>(begin: 0, end: 1),
          duration: Duration(milliseconds: 500),
          curve: Curves.easeOut,
          builder: (context, value, child) {
            return Opacity(
              opacity: value,
              child: Transform.translate(
                offset: Offset(0, 10 * (1 - value)),
                child: child,
              ),
            );
          },
          child: isToday?
          Text("Today",style: TextStyle(color: Colors.redAccent),):Text(
            date,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              height: 1.2,
              color: isToday ? Colors.greenAccent : Colors.grey.shade100,
            ),
          )

        ),
      ],
    );
  }
}

class LegendItem extends StatelessWidget {
  final Color color;
  final String text;

  const LegendItem({required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        SizedBox(width: 8),
        Text(
          text,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Colors.white, // Ensure visibility on dark background
          ),
        ),
      ],
    );
  }
}