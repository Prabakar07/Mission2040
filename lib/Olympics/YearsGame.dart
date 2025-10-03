import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:dietplanner/Services/Services.dart';
import 'package:intl/intl.dart'; // For date formatting
import 'AllGames.dart';
import 'EventDetails.dart';
import 'OlympicLoader.dart';


class YearlyGames extends StatefulWidget {
  final int year;
  final String season;
  const YearlyGames({super.key, required this.year, required this.season});

  @override
  State<YearlyGames> createState() => _YearlyGamesState();
}

class _YearlyGamesState extends State<YearlyGames> {
  final List<Map<String, String>> allSports = [
    {'name': 'Snowboard', 'icon': 'assets/sportsIcon/snowboard.png'},
    {'name': 'Snowboarding', 'icon': 'assets/sportsIcon/snowboard.png'},
    {'name': 'Speed Skating', 'icon': 'assets/sportsIcon/speed_skating.png'},
    {'name': 'Sport Climbing', 'icon': 'assets/sportsIcon/sport_climbing.png'},
    {'name': 'Acrobatic Gymnastics', 'icon': 'assets/sportsIcon/acrobatic_gymnastics.png'},
    {'name': 'Fencing', 'icon': 'assets/sportsIcon/fencing.png'},
    {'name': 'Alpine Skiing', 'icon': 'assets/sportsIcon/alpine_skiing.png'},
    {'name': 'Figure Skating', 'icon': 'assets/sportsIcon/figure_skating.png'},
    {'name': 'Archery', 'icon': 'assets/sportsIcon/archery.png'},
    {'name': 'Flag Football', 'icon': 'assets/sportsIcon/flag_football.png'},
    {'name': 'Artistic Gymnastics', 'icon': 'assets/sportsIcon/artistic_gymnastics.png'},
    {'name': 'Football', 'icon': 'assets/sportsIcon/football.png'},
    {'name': 'Squash', 'icon': 'assets/sportsIcon/squash.png'},
    {'name': 'Artistic Swimming', 'icon': 'assets/sportsIcon/artistic_swimming.png'},
    {'name': 'Synchronized Swimming', 'icon': 'assets/sportsIcon/artistic_swimming.png'},
    {'name': 'Freestyle Skiing', 'icon': 'assets/sportsIcon/freestyle_skiing.png'},
    {'name': 'Surfing', 'icon': 'assets/sportsIcon/surfing.png'},
    {'name': 'Athletics', 'icon': 'assets/sportsIcon/athletics.png'},
    {'name': 'Futsal', 'icon': 'assets/sportsIcon/futsal.png'},
    {'name': 'Swimming', 'icon': 'assets/sportsIcon/swimming.png'},
    {'name': 'Badminton', 'icon': 'assets/sportsIcon/badminton.png'},
    {'name': 'Golf', 'icon': 'assets/sportsIcon/golf.png'},
    {'name': 'Table Tennis', 'icon': 'assets/sportsIcon/table_tennis.png'},
    {'name': 'Baseball 5', 'icon': 'assets/sportsIcon/baseball_5.png'},
    {'name': 'Handball', 'icon': 'assets/sportsIcon/handball.png'},
    {'name': 'Taekwondo', 'icon': 'assets/sportsIcon/taekwondo.png'},
    {'name': 'Baseball Softball', 'icon': 'assets/sportsIcon/baseball_softball.png'},
    {'name': 'Softball', 'icon': 'assets/sportsIcon/baseball_softball.png'},
    {'name': 'Baseball', 'icon': 'assets/sportsIcon/baseball_softball.png'},
    {'name': 'Tennis', 'icon': 'assets/sportsIcon/tennis.png'},
    {'name': 'Basketball', 'icon': 'assets/sportsIcon/basketball.png'},
    {'name': 'Hockey', 'icon': 'assets/sportsIcon/hockey.png'},
    {'name': 'Basketball 3x3', 'icon': 'assets/sportsIcon/basketball_3x3.png'},
    {'name': 'Beach Volleyball', 'icon': 'assets/sportsIcon/beach_volleyball.png'},
    {'name': 'Judo', 'icon': 'assets/sportsIcon/judo.png'},
    {'name': 'Ice Hockey', 'icon': 'assets/sportsIcon/ice_hockey.png'},
    {'name': 'Trampoline', 'icon': 'assets/sportsIcon/trampoline.png'},
    {'name': 'Trampolining', 'icon': 'assets/sportsIcon/trampoline.png'},
    {'name': 'Triathlon', 'icon': 'assets/sportsIcon/triathlon.png'},
    {'name': 'Volleyball', 'icon': 'assets/sportsIcon/volleyball.png'},
    {'name': 'Biathlon', 'icon': 'assets/sportsIcon/biathlon.png'},
    {'name': 'Karate', 'icon': 'assets/sportsIcon/karate.png'},
    {'name': 'Water Polo', 'icon': 'assets/sportsIcon/water_polo.png'},
    {'name': 'Bobsleigh', 'icon': 'assets/sportsIcon/bobsleigh.png'},
    {'name': 'Lacrosse', 'icon': 'assets/sportsIcon/lacrosse.png'},
    {'name': 'Weightlifting', 'icon': 'assets/sportsIcon/weightlifting.png'},
    {'name': 'Boxing', 'icon': 'assets/sportsIcon/boxing.png'},
    {'name': 'Luge', 'icon': 'assets/sportsIcon/luge.png'},
    {'name': 'Wrestling', 'icon': 'assets/sportsIcon/wrestling.png'},
    {'name': 'Marathon Swimming', 'icon': 'assets/sportsIcon/marathon_swimming.png'},
    {'name': 'Wushu', 'icon': 'assets/sportsIcon/wushu.png'},
    {'name': 'Modern Pentathlon', 'icon': 'assets/sportsIcon/modern_pentathlon.png'},
    {'name': 'Nordic Combined', 'icon': 'assets/sportsIcon/nordic_combined.png'},
    {'name': 'Breaking', 'icon': 'assets/sportsIcon/breaking.png'},
    {'name': 'Canoe Slalom', 'icon': 'assets/sportsIcon/canoe_slalom.png'},
    {'name': 'Canoeing', 'icon': 'assets/sportsIcon/canoe_slalom.png'},
    {'name': 'Canoe Sprint', 'icon': 'assets/sportsIcon/canoe_sprint.png'},
    {'name': 'Coastal Rowing', 'icon': 'assets/sportsIcon/coastal_rowing.png'},
    {'name': 'Cricket', 'icon': 'assets/sportsIcon/cricket.png'},
    {'name': 'Cross Country Skiing', 'icon': 'assets/sportsIcon/cross_country_skiing.png'},
    {'name': 'Curling', 'icon': 'assets/sportsIcon/curling.png'},
    {'name': 'Cycling', 'icon': 'assets/sportsIcon/cycling_bmx_freestyle.png'},
    {'name': 'Cycling BMX Freestyle', 'icon': 'assets/sportsIcon/cycling_bmx_freestyle.png'},
    {'name': 'Cycling BMX Racing', 'icon': 'assets/sportsIcon/cycling_bmx_racing.png'},
    {'name': 'Cycling Mountain Bike', 'icon': 'assets/sportsIcon/cycling_mountain_bike.png'},
    {'name': 'Cycling Road', 'icon': 'assets/sportsIcon/cycling_road.png'},
    {'name': 'Cycling Track', 'icon': 'assets/sportsIcon/cycling_track.png'},
    {'name': 'Diving', 'icon': 'assets/sportsIcon/dive.png'},
    {'name': 'Dive', 'icon': 'assets/sportsIcon/dive.png'},
    {'name': 'Equestrian', 'icon': 'assets/sportsIcon/equestrian.png'},
    {'name': 'Equestrianism', 'icon': 'assets/sportsIcon/equestrian.png'},
    {'name': 'Rhythmic Gymnastics', 'icon': 'assets/sportsIcon/rhythmic_gymnastics.png'},
    {'name': 'Gymnastics', 'icon': 'assets/sportsIcon/rhythmic_gymnastics.png'},
    {'name': 'Roller Speed Skating', 'icon': 'assets/sportsIcon/roller_speed_skating.png'},
    {'name': 'Rowing', 'icon': 'assets/sportsIcon/rowing.png'},
    {'name': 'Rugby Sevens', 'icon': 'assets/sportsIcon/rugby_sevens.png'},
    {'name': 'Rugby', 'icon': 'assets/sportsIcon/rugby_sevens.png'},
    {'name': 'Sailing', 'icon': 'assets/sportsIcon/sailing.png'},
    {'name': 'Shooting', 'icon': 'assets/sportsIcon/shooting.png'},
    {'name': 'Short Track Speed Skating', 'icon': 'assets/sportsIcon/short_track_speed_skating.png'},
    {'name': 'Skateboarding', 'icon': 'assets/sportsIcon/skateboarding.png'},
    {'name': 'Skeleton', 'icon': 'assets/sportsIcon/skeleton.png'},
    {'name': 'Ski Jumping', 'icon': 'assets/sportsIcon/ski_jumping.png'},
    {'name': 'Ski Mountaineering', 'icon': 'assets/sportsIcon/ski_mountaineering.png'},
  ];

  final String defaultIcon = 'assets/Olympic.png'; // Default image for sports not in allSports

  bool _isLoading = true;
  List<Map<String, String>> sports = [];
  Map<String, dynamic>? yearData;
  int visibleOlympicCount = 7;
  final GlobalKey _gamesKey = GlobalKey();
  final ScrollController _scrollController = ScrollController();
  int? selectedIndex; // Track the selected container index

  @override
  void initState() {
    super.initState();

    _fetchSportsData();

  }

  Future<void> _fetchSportsData() async {
    try {
      final response = await Services.fetchSportsCategories(
        year: widget.year,
        season: widget.season,
      );
      setState(() {
        yearData = response['YearData'];
        sports = response['data'].map<Map<String, String>>((sportName) {
          final sport = allSports.firstWhere(
                (s) => s['name'] == sportName,
            orElse: () => {'name': sportName, 'icon': defaultIcon},
          );
          return sport;
        }).toList();
        Future.delayed(Duration(milliseconds: 600), () {
          setState(() {
            _isLoading = false;
          });
        });
      });
    } catch (e) {
      print('Error fetching sports data: $e');
      setState(() {
        _isLoading = false;
        sports = allSports;
        yearData = {
          'City': 'Unknown',
          'Name': 'Unknown Event',
          'Year': widget.year,
          'Season': widget.season,
          'image': '',
          'Athletes': '0',
          'Nations': '0',
          'Events': '0',
          'startDate': '',
        };
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load Olympic data. Using default values.')),
      );
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToGames() {
    final RenderObject? renderObject = _gamesKey.currentContext?.findRenderObject();
    if (renderObject != null && renderObject is RenderBox) {
      final position = renderObject.localToGlobal(Offset.zero).dy;
      _scrollController.animateTo(
        position,
        duration: Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      bottom: true,
      top: true,
      child: Scaffold(
        body: _isLoading
            ? Center(child: OlympicRingsLoader()) // Use OlympicRingsLoader
            : SingleChildScrollView(
          controller: _scrollController,
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.only(top: 60.0, bottom: 12.0, left: 16.0, right: 16.0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    icon: Icon(Icons.chevron_left),
                    onPressed: () {
                      Navigator.pop(context);
                    },
                  ),
                ),
              ),
              Container(
                height: MediaQuery.of(context).size.height * 0.95,
                child: _buildPreview(context),
              ),
              Container(
                key: _gamesKey,
                child: _buildGames(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGames(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Stack(
          children: [
            // Move the heading down a bit
            Padding(
              padding: EdgeInsets.only(top: 0.0), // Push it below the city text
              child: Center(
                child: Text(
                  "SPORTS",
                  style: GoogleFonts.oswald(
                    textStyle: TextStyle(
                      fontSize: 50,
                      fontWeight: FontWeight.bold,
                      color: theme.primaryColor,
                      letterSpacing: 0,
                    ),
                  ),
                ),
              ),
            ),

            // City and Year info in top-left
            Positioned(
              left: 16,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 250), // or MediaQuery width * 0.5
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      yearData?['City'] ?? 'Unknown',
                      overflow: TextOverflow.ellipsis, // Prevents overflow
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.normal,
                        color: theme.primaryColor,
                      ),
                    ),
                    Text(
                      yearData?['Year']?.toString() ?? widget.year.toString(),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: Colors.deepOrange.shade900,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),

        SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 1,
            ),
            itemCount: sports.length,
            itemBuilder: (context, index) {
              return InkWell(
                onTap: () {
                  setState(() {
                    selectedIndex = index; // Update the selected index
                  });
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => EventDetails(
                        category: sports[index]['name']!,
                        year: widget.year,
                        season: widget.season,
                        gender: '',
                      ),
                    ),
                  );
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: selectedIndex == index ? Color(0xFF0A290B)
                        : Colors.transparent, // Change color to green if selected
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 90,
                        height: 90,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                        ),
                        child: Image.asset(
                          sports[index]['icon']!,
                          width: 72,
                          height: 72,
                          color: selectedIndex == index ? Colors.white : theme.primaryColor,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) => Image.asset(
                            defaultIcon,
                            width: 32,
                            height: 32,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        sports[index]['name']!,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: selectedIndex == index ? theme.primaryColor : theme.primaryColor,
                        ),
                        textAlign: TextAlign.center,
                      ),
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

  Widget _buildPreview(BuildContext context) {
    final theme = Theme.of(context);

    String formatDate(String? date) {
      if (date == null || date.isEmpty) return 'Unknown';
      try {
        final parsedDate = DateFormat('M/d/yyyy').parse(date);
        return DateFormat('MMM d, yyyy').format(parsedDate);
      } catch (e) {
        return date;
      }
    }

    String dateRange = yearData != null
        ? '${formatDate(yearData!['startDate'])} - ${formatDate(yearData!['endDate'])}'
        : 'Unknown';

    return Column(
      children: [
        Center(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 40.0, vertical: 20.0),
            child: yearData?['image']?.isNotEmpty ?? false
                ? Image.network(
              '${Services.baseURL}${yearData!['image']}',
              height: MediaQuery.of(context).size.height * 0.3,
              width: 350,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => Image.asset(
                'assets/Olympic.jpeg',
                height: MediaQuery.of(context).size.height * 0.3,
                width: 350,
                fit: BoxFit.contain,
              ),
            )
                : Image.asset(
              'assets/Olympic.jpeg',
              height: MediaQuery.of(context).size.height * 0.3,
              width: 350,
              fit: BoxFit.contain,
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
          child: Center(
            child: Text(
              'Olympic Games ${yearData?['Name'] ?? 'Unknown Event'}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: GoogleFonts.oswald(
                textStyle: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: theme.primaryColor,
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
          child: Container(
            width: double.infinity,
            height: 40,
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(8.0),
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 8.0),
              child: DropdownButton<String>(
                value: 'Overview',
                dropdownColor: theme.cardColor,
                isExpanded: true,
                underline: SizedBox.shrink(),
                style: TextStyle(
                  fontSize: 20,
                  color: theme.primaryColor,
                  fontWeight: FontWeight.w500,
                ),
                items: <String>['Overview', 'Sports']
                    .map<DropdownMenuItem<String>>((String value) {
                  return DropdownMenuItem<String>(
                    value: value,
                    child: Text(value),
                  );
                }).toList(),
                onChanged: (String? newValue) {
                  if (newValue == 'Sports') {
                    _scrollToGames();
                  }
                },
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                yearData?['Name'] ?? 'Unknown Event',
                style: GoogleFonts.roboto(
                  textStyle: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w400,
                    color: theme.primaryColor,
                  ),
                ),
              ),
              SizedBox(height: 15),
              _buildInfoRow(
                context,
                label: 'Country',
                value: yearData?['City'] ?? 'Unknown',
              ),
              SizedBox(height: 15),
              _buildInfoRow(
                context,
                label: 'Athletes',
                value: yearData?['Athletes']?.toString() ?? '0',
              ),
              SizedBox(height: 15),
              _buildInfoRow(
                context,
                label: 'Date',
                value: dateRange,
              ),
              SizedBox(height: 15),
              _buildInfoRow(
                context,
                label: 'Season',
                value: yearData?['Season'] ?? widget.season,
              ),
              SizedBox(height: 15),
              _buildInfoRow(
                context,
                label: 'Teams',
                value: yearData?['Nations']?.toString() ?? '0',
              ),
              SizedBox(height: 15),
              _buildInfoRow(
                context,
                label: 'Events',
                value: yearData?['Events']?.toString() ?? '0',
              ),
              SizedBox(height: 15),
              _buildInfoRow(
                context,
                label: 'Year',
                value: yearData?['Year']?.toString() ?? widget.year.toString(),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ElevatedButton(
                      onPressed: _scrollToGames,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xFF867751),
                        side: BorderSide.none,
                        shape: RoundedRectangleBorder(  borderRadius: BorderRadius.circular(5)),
                        padding:  EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      ),
                      child:  Row(
                        children: [
                          Text(
                            'Sports',
                            style: TextStyle(fontSize: 16, color: Colors.white),

                          ),
                          SizedBox(width: 15,),
                          Icon(Icons.arrow_downward,size: 16,color:  Colors.white,)
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow(BuildContext context, {required String label, required String value}) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.roboto(
            textStyle: TextStyle(
              fontSize: 18,
              color: Colors.grey,
            ),
          ),
        ),
        Text(
          value,
          style: GoogleFonts.roboto(
            textStyle: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: theme.textTheme.bodyLarge?.color,
            ),
          ),
        ),
      ],
    );
  }
}