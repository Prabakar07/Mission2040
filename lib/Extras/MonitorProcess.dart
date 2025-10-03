import 'package:double_back_to_close_app/double_back_to_close_app.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:syncfusion_flutter_calendar/calendar.dart';
import '../GetX/GetXController.dart';
import '../Services/Services.dart';
import 'Reports.dart';

class CalendarPage extends StatefulWidget {
  @override
  _CalendarPageState createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  DateTime _selectedDay = DateTime.now();
  DateTime _focusedDay = DateTime.now();
  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;
  var currentChild = "";
  Map<DateTime, double> percentageData = {};
  bool isLoading = true;
  DateTime _currentDate = DateTime.now();
  final CalendarController _calendarController = CalendarController(); // Add controller

  @override
  void initState() {
    super.initState();
    fetchReport();
  }

  @override
  void dispose() {
    _calendarController.dispose(); // Dispose controller
    super.dispose();
  }

  void _updateMonthYear(int month, int year) {
    setState(() {
      _selectedMonth = month;
      _selectedYear = year;
      _focusedDay = DateTime(year, month);
      isLoading = true;
      _currentDate = DateTime(year, month); // Update current date
    });

    // Update calendar view to new month/year
    _calendarController.displayDate = DateTime(year, month);

    fetchReport();
  }

  Future<void> fetchReport() async {
    try {
      final FoodController childController = Get.find();
      currentChild = childController.childId.value;

      DateTime startOfMonth = DateTime(_selectedYear, _selectedMonth, 1);
      DateTime endOfMonth = DateTime(_selectedYear, _selectedMonth + 1, 0);

      String formattedStart = DateFormat('yyyy-MM-dd').format(startOfMonth);
      String formattedEnd = DateFormat('yyyy-MM-dd').format(endOfMonth);

      List<Map<String, dynamic>> response = await Services.getWeekWiseReport(
          currentChild, formattedStart, formattedEnd);

      percentageData.clear();

      if (response.isNotEmpty) {
        for (var item in response) {
          DateTime parsedDate = DateTime.parse(item['date']).toLocal();
          DateTime normalizedDate =
          DateTime(parsedDate.year, parsedDate.month, parsedDate.day);
          double percentage = (item['overallpercent'] ?? 0).toDouble();
          percentageData[normalizedDate] = percentage;
        }
      }

      // Fill missing dates with 0.0
      for (DateTime date = startOfMonth;
      date.isBefore(endOfMonth) || date.isAtSameMomentAs(endOfMonth);
      date = date.add(Duration(days: 1))) {
        percentageData.putIfAbsent(date, () => 0.0);
      }

      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    } catch (e) {
      print("❌ Error fetching food data: $e");
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: true,
      top: true,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Text("Monitor Process",
              style: GoogleFonts.lato(
                  color: Theme.of(context).primaryColor,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0,
                  fontSize: 23)),
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          elevation: 1,
          shadowColor: Theme.of(context).primaryColor,
        ),
          body: DoubleBackToCloseApp(
            snackBar: SnackBar(
              content: Row(
                children:  [
                  Icon(Icons.arrow_back_ios_new, color:Colors.red),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Heading out? Tap back again to exit...',
                      style: TextStyle(fontWeight: FontWeight.w600,color:Theme.of(context).primaryColor),
                    ),
                  ),
                ],
              ),
              backgroundColor: Colors.grey,
              behavior: SnackBarBehavior.floating,
              margin: EdgeInsets.all(16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              duration: Duration(seconds: 2),
            ),
            child: Skeletonizer(
              enabled: isLoading,
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8.0,vertical: 5),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Select Month & Year",
                              style: GoogleFonts.lato(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).primaryColor,
                              ),
                            ),
                            SizedBox(height: 12),
                            Row(
                              children: [
                                // Month Dropdown
                                Expanded(
                                  child: Skeleton.leaf(
                                    child: Container(
                                      decoration: BoxDecoration(
                                        border: Border.all(color: Colors.blueAccent, width: 2),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                      child: DropdownButtonFormField<int>(
                                        value: _selectedMonth,
                                        decoration: InputDecoration.collapsed(hintText: ''),
                                        dropdownColor: Theme.of(context).scaffoldBackgroundColor,
                                        icon: Icon(Icons.calendar_today, color: Colors.blueAccent),
                                        style: TextStyle(color: Colors.black87, fontSize: 16),
                                        items: List.generate(12, (index) {
                                          return DropdownMenuItem(
                                            value: index + 1,
                                            child: Text(
                                              DateFormat.MMMM().format(DateTime(0, index + 1)),
                                              style: TextStyle(
                                                color: Theme.of(context).primaryColor,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          );
                                        }),
                                        onChanged: (value) {
                                          if (value != null) {
                                            _updateMonthYear(value, _selectedYear);
                                          }
                                        },
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(width: 12),
                                // Year Dropdown
                                Expanded(
                                  child: Skeleton.leaf(
                                    child: Container(
                                      decoration: BoxDecoration(
                                        border: Border.all(color: Colors.deepOrangeAccent, width: 2),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                      child: DropdownButtonFormField<int>(
                                        value: _selectedYear,
                                        decoration: InputDecoration.collapsed(hintText: ''),
                                        dropdownColor: Theme.of(context).scaffoldBackgroundColor,
                                        icon: Icon(Icons.event, color: Colors.deepOrangeAccent),
                                        style: TextStyle(color: Colors.black87, fontSize: 16),
                                        items: List.generate(10, (index) {
                                          int year = DateTime.now().year - 1 + index;
                                          return DropdownMenuItem(
                                            value: year,
                                            child: Text(
                                              year.toString(),
                                              style: TextStyle(
                                                color: Theme.of(context).primaryColor,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          );
                                        }),
                                        onChanged: (value) {
                                          if (value != null) {
                                            _updateMonthYear(_selectedMonth, value);
                                          }
                                        },
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 20),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        child: Skeleton.leaf(
                          child: Text(
                            "Select any date for a detailed view of your diet process",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).primaryColor,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: 20),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 5),
                        child: Skeleton.leaf(
                          child: Card(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                            elevation: 10,
                            color: Colors.white,
                            child: Padding(
                              padding: const EdgeInsets.all(8),
                              child: Stack(
                                children: [
                                  SizedBox(
                                    height: 580,
                                    child: SfCalendar(
                                      controller: _calendarController,
                                      view: CalendarView.month,
                                      showCurrentTimeIndicator: false,
                                      cellBorderColor: Colors.black,
                                      dataSource: _getCalendarDataSource(),
                                      minDate: _getMinDate(),
                                      maxDate: _getMaxDate(),
                                      initialDisplayDate: DateTime(_selectedYear, _selectedMonth),
                                      headerHeight: 50,
                                      headerStyle: CalendarHeaderStyle(
                                        backgroundColor: Colors.transparent,
                                        textStyle: TextStyle(
                                          color: Colors.transparent,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 18,
                                        ),
                                      ),
                                      viewHeaderHeight: 50,
                                      viewHeaderStyle: ViewHeaderStyle(
                                        dayTextStyle: TextStyle(
                                          color: Colors.black,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 16,
                                        ),
                                      ),
                                      onViewChanged: (ViewChangedDetails details) {
                                        if (mounted) {
                                          int middleIndex = details.visibleDates.length ~/ 2;
                                          DateTime middleDate = details.visibleDates[middleIndex];
                                          WidgetsBinding.instance.addPostFrameCallback((_) {
                                            setState(() {
                                              _currentDate = middleDate;
                                              _selectedMonth = middleDate.month;
                                              _selectedYear = middleDate.year;
                                            });
                                          });
                                        }
                                      },
                                      selectionDecoration: BoxDecoration(
                                        color: Colors.transparent,
                                        border: Border.all(color: Colors.transparent),
                                      ),
                                      monthCellBuilder: _buildMonthCell,
                                      onTap: _handleCalendarTap,
                                      todayHighlightColor: Colors.blueAccent,
                                      monthViewSettings: MonthViewSettings(
                                        appointmentDisplayMode: MonthAppointmentDisplayMode.none,
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    top: 0,
                                    left: 0,
                                    right: 0,
                                    child: Skeleton.leaf(
                                      child: Container(
                                        height: 50,
                                        decoration: BoxDecoration(
                                          color: Colors.grey.shade300,
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        alignment: Alignment.center,
                                        child: Text(
                                          DateFormat('MMMM yyyy').format(_currentDate),
                                          // DateFormat('MMMM yyyy')
                                          //     .format(DateTime(_selectedYear, _selectedMonth)),
                                          style: TextStyle(
                                            color: Colors.black,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 18,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          )


      ),
    );

  }

  PercentageCalendarDataSource _getCalendarDataSource() {
    List<Appointment> appointments = [];
    percentageData.forEach((date, percentage) {
      appointments.add(
        Appointment(
          startTime: date,
          endTime: date.add(Duration(hours: 1)),
          subject: '${percentage.toStringAsFixed(1)}%',
          color: getColorForPercentage(percentage),
        ),
      );
    });
    return PercentageCalendarDataSource(appointments);
  }

  Color getColorForPercentage(double percentage) {
    if (percentage >= 80) return Colors.green;
    if (percentage >= 50) return Colors.orange;
    return Colors.red;
  }

  DateTime _getMinDate() {
    return DateTime.now().subtract(Duration(days: 365 * 2)); // 2 years back
  }

  DateTime _getMaxDate() {
    return DateTime.now().add(Duration(days: 365 * 2)); // 2 years ahead
  }

  Widget _buildMonthCell(BuildContext context, MonthCellDetails details) {
    bool isCurrentMonth = details.date.month == _selectedMonth;
    bool isToday = details.date.year == DateTime.now().year &&
        details.date.month == DateTime.now().month &&
        details.date.day == DateTime.now().day;
    bool isSunday = details.date.weekday == DateTime.sunday;

    double? percentage = percentageData[details.date];
    Color bgColor = isCurrentMonth ? Colors.grey.shade300 : Colors.transparent;

    if (isSunday) {
      bgColor = Colors.grey.shade600;
    }

    Color textColor = Colors.black;
    String textToShow = "";

    if (percentage != null) {
      if (percentage == 0.0) {
        textToShow = " - ";
        textColor = Colors.grey;
      } else {
        textColor = getColorForPercentage(percentage);
        textToShow = "${percentage.toStringAsFixed(1)}%";
      }
    }

    return Padding(
      padding: const EdgeInsets.all(2.0),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (details.date.isAfter(DateTime.now())) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text("You cannot select a future date!"),
                duration: Duration(seconds: 2),
              ),
            );
            return;
          }
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => Detailspage(selectedDate: details.date),
            ),
          );
        },
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            color: bgColor,
          ),
          padding: const EdgeInsets.all(2),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                details.date.day.toString(),
                style: TextStyle(
                  fontWeight: isCurrentMonth ? FontWeight.bold : FontWeight.normal,
                  fontSize: 16,
                  color: Colors.black,
                ),
              ),
              if (isCurrentMonth)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(
                    textToShow,
                    style: TextStyle(
                      fontSize: 12,
                      color: textColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _handleCalendarTap(CalendarTapDetails details) {
    if (details.targetElement == CalendarElement.calendarCell && details.date != null) {
      DateTime tappedDate = details.date!;
      if (tappedDate.isAfter(DateTime.now())) {
        _showInvalidDateAlert(context, "Not Available", "You cannot view for future dates.");
        return;
      }
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => Detailspage(selectedDate: tappedDate),
        ),
      );
    }
  }

  void _showInvalidDateAlert(BuildContext context, String title, String message) {
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(height: 10),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.redAccent,
                  ),
                ),
                SizedBox(height: 10),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: Colors.black87),
                ),
                SizedBox(height: 20),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                    backgroundColor: Colors.blueGrey,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.calendar_today, color: Colors.white),
                  label: Text("Pick Again",
                      style: TextStyle(color: Colors.white, fontSize: 16)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class PercentageCalendarDataSource extends CalendarDataSource {
  PercentageCalendarDataSource(List<Appointment> source) {
    appointments = source;
  }
}
