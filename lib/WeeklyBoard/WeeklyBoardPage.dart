import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class WeeklyHistoryWidget extends StatefulWidget {
  final List<Map<String, dynamic>> weekData;
  final DateTime? selectedDate;
  final Function(DateTime) onDateSelected;
  final Color primaryColor;
  final Color cardColor;

  const WeeklyHistoryWidget({
    super.key,
    required this.weekData,
    this.selectedDate,
    required this.onDateSelected,
    required this.primaryColor,
    required this.cardColor,
  });

  @override
  _WeeklyHistoryWidgetState createState() => _WeeklyHistoryWidgetState();
}

class _WeeklyHistoryWidgetState extends State<WeeklyHistoryWidget> {
  bool isWeekDropdownExpanded = false;

  List<Widget> getRearrangedDays() {
    List<String> days = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"];
    DateTime now = DateTime.now();
    String today = DateFormat('EEE').format(now);
    int todayIndex = days.indexWhere((day) => day.toLowerCase() == today.toLowerCase());

    if (todayIndex == -1) return [];

    List<DateTime> rearrangedDates = [];
    for (int i = todayIndex - 2; i <= todayIndex + 4; i++) {
      DateTime date = now.add(Duration(days: i - todayIndex));
      rearrangedDates.add(date);
    }

    Map<String, double> dayWisePercent = {};
    for (var entry in widget.weekData) {
      DateTime date = DateTime.parse(entry["date"]);
      String dayAbbr = DateFormat('EEE').format(date);
      dayWisePercent[dayAbbr] = (entry["overallpercent"] as num?)?.toDouble() ?? 0.0;
    }

    return List.generate(7, (index) {
      DateTime date = rearrangedDates[index];
      String day = DateFormat('EEE').format(date);
      bool isSelected = widget.selectedDate != null &&
          date.year == widget.selectedDate!.year &&
          date.month == widget.selectedDate!.month &&
          date.day == widget.selectedDate!.day;
      bool isToday = date.year == now.year &&
          date.month == now.month &&
          date.day == now.day;
      double? percent = dayWisePercent[day];

      return GestureDetector(
        onTap: () {
          setState(() {
            isWeekDropdownExpanded = false;
          });
          widget.onDateSelected(date);
        },
        child: Padding(
          padding: const EdgeInsets.only(right: 10.0),
          child: Container(
            height: 70,
            width: 80,
            padding: EdgeInsets.all(2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(5),
              color: isSelected
                  ? Colors.lightGreen.shade600
                  : (isToday
                  ? Colors.blue
                  : widget.primaryColor.withOpacity(0.2)),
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
                    color: widget.primaryColor,
                  ),
                ),
                SizedBox(height: 1),
                Text(
                  percent != null ? "${percent.toStringAsFixed(1)}%" : " - ",
                  style: TextStyle(
                    color: widget.primaryColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: () {
            setState(() {
              isWeekDropdownExpanded = !isWeekDropdownExpanded;
            });
          },
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                Text(
                  isSameDate(widget.selectedDate, DateTime.now())
                      ? 'Today'
                      : DateFormat('EEE, MMM d').format(widget.selectedDate ?? DateTime.now()),
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: widget.primaryColor,
                  ),
                ),
                Icon(
                  isWeekDropdownExpanded ? Icons.arrow_drop_up : Icons.arrow_drop_down,
                  color: widget.primaryColor,
                ),
              ],
            ),
          ),
        ),
        if (isWeekDropdownExpanded)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: getRearrangedDays(),
            ),
          ),
      ],
    );
  }

  bool isSameDate(DateTime? a, DateTime b) {
    if (a == null) return false;
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}
