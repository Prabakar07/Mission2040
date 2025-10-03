import 'package:flutter/material.dart';
import 'package:dietplanner/Services/Services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'Medallevels.dart';
import 'OlympicLoader.dart';


class EventDetails extends StatefulWidget {
  final String category;
  final int year;
  final String season;
  final String gender;

  const EventDetails({
    super.key,
    required this.category,
    required this.year,
    required this.season,
    required this.gender,
  });

  @override
  State<EventDetails> createState() => _EventDetailsState();
}

class _EventDetailsState extends State<EventDetails> {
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
  bool _isLoading = true;
  List<String> events = [];
  List<String> filteredEvents = [];
  String? errorMessage;
  String selectedGender = '';
  String searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  // Track the selected ListTile index (for click)
  int? _selectedIndex;
  // Track the hovered ListTile index (for hover)
  int? _hoveredIndex;

  // Helper method to get icon path based on category
  String? _getIconPath(String category) {
    final sport = allSports.firstWhere(
          (sport) => sport['name']?.toLowerCase() == category.toLowerCase(),
      orElse: () => {'icon': 'assets/sportsIcon/swimming.png'},
    );
    return sport['icon'];
  }

  @override
  void initState() {
    super.initState();
    selectedGender = widget.gender;
    _searchController.addListener(_onSearchChanged);
    _fetchEvents();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchEvents() async {
    setState(() {
      _isLoading = true;
      errorMessage = null;
    });
    try {
      final response = await Services.fetchEventsByCategory(
        category: widget.category,
        year: widget.year,
        season: widget.season,
        gender: selectedGender,
      );
      setState(() {
        events = response['data'].cast<String>();
        _filterEvents();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        errorMessage = 'Failed to load events: $e';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load events')),
      );
    }
  }

  void _onGenderChanged(String? newGender) {
    if (newGender != null && newGender != selectedGender) {
      setState(() {
        selectedGender = newGender;
      });
      _fetchEvents();
    }
  }

  void _onSearchChanged() {
    setState(() {
      searchQuery = _searchController.text;
      _filterEvents();
    });
  }

  void _filterEvents() {
    if (searchQuery.isEmpty) {
      filteredEvents = List.from(events);
    } else {
      filteredEvents = events
          .where((event) => event.toLowerCase().contains(searchQuery.toLowerCase()))
          .toList();
    }
  }

  void _clearSearch() {
    setState(() {
      _searchController.clear();
      searchQuery = '';
      _filterEvents();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final String? iconPath = _getIconPath(widget.category); // Get icon path for the category

    return SafeArea(
      bottom: true,
      top: true,
      child: Scaffold(
        body: Column(
          children: [
            // Category Title
            Padding(
              padding: EdgeInsets.only(top: 60.0, bottom: 12.0, left: 16.0, right: 16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  IconButton(
                    icon: Icon(Icons.chevron_left),
                    onPressed: () {
                      Navigator.pop(context);
                    },
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '${widget.category} Events',
                      style: GoogleFonts.oswald(
                        textStyle: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: theme.textTheme.titleLarge?.color,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Search Bar
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search events...',
                  hintStyle: GoogleFonts.roboto(
                    textStyle: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[500],
                    ),
                  ),
                  prefixIcon: Icon(Icons.search, color: theme.primaryColor),
                  suffixIcon: searchQuery.isNotEmpty
                      ? IconButton(
                    icon: Icon(Icons.clear, color: theme.primaryColor),
                    onPressed: _clearSearch,
                  )
                      : null,
                  filled: true,
                  fillColor: theme.cardColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12.0),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: EdgeInsets.symmetric(vertical: 0, horizontal: 16.0),
                ),
                style: GoogleFonts.roboto(
                  textStyle: TextStyle(
                    fontSize: 16,
                    color: theme.textTheme.bodyLarge?.color,
                  ),
                ),
                onChanged: (value) {
                  // Handled by _searchController listener
                },
              ),
            ),

            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 12.0, vertical: 0.0),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8.0),
                    ),
                    child: DropdownButton<String>(
                      value: selectedGender,
                      dropdownColor: theme.cardColor,
                      underline: SizedBox.shrink(),
                      style: TextStyle(
                        fontSize: 16,
                        color: theme.primaryColor,
                        fontWeight: FontWeight.w500,
                      ),
                      icon: Icon(Icons.filter_list, color: theme.primaryColor),
                      items: [
                        DropdownMenuItem(value: '', child: Text('All')),
                        DropdownMenuItem(value: 'M', child: Text('Men\'s')),
                        DropdownMenuItem(value: 'F', child: Text('Women\'s')),
                      ],
                      onChanged: _onGenderChanged,
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8.0),
                    ),
                    child: Text(
                      'Total Events: ${filteredEvents.length}',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: theme.primaryColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _isLoading
                  ? Center(child: OlympicRingsLoader()) // Use OlympicRingsLoader instead of CircularProgressIndicator
                  : errorMessage != null
                  ? Center(
                child: Text(
                  errorMessage!,
                  style: TextStyle(color: Colors.red, fontSize: 16),
                ),
              )
                  : filteredEvents.isEmpty
                  ? Center(
                child: Text(
                  'No events found for ${widget.category}',
                  style: TextStyle(
                    fontSize: 16,
                    color: theme.textTheme.bodyLarge?.color,
                  ),
                ),
              )
                  : ListView.separated(
                clipBehavior: Clip.none, // Prevent clipping of Stack children
                itemCount: filteredEvents.length,
                separatorBuilder: (context, index) => Divider(
                  height: 1,
                  color: Colors.grey.shade200,
                ),
                itemBuilder: (context, index) {
                  bool isSelected = _selectedIndex == index;
                  bool isHovered = _hoveredIndex == index;

                  return MouseRegion(
                    onEnter: (_) {
                      setState(() {
                        _hoveredIndex = index;
                      });
                    },
                    onExit: (_) {
                      setState(() {
                        _hoveredIndex = null;
                      });
                    },
                    child: Center(
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          ListTile(
                            contentPadding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 5.0),
                            tileColor: isSelected || isHovered
                                ? theme.primaryColor
                                : null,
                            title: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Text(
                                    filteredEvents[index],
                                    style: GoogleFonts.roboto(
                                      textStyle: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                        color: isSelected || isHovered
                                            ? theme.scaffoldBackgroundColor
                                            : theme.primaryColor,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            trailing: Icon(
                              Icons.chevron_right,
                              color: theme.iconTheme.color,
                            ),
                            onTap: () async {
                              setState(() {
                                _selectedIndex = index;
                              });
                              await Future.delayed(Duration(milliseconds: 999));
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => Medallevels(
                                    event: filteredEvents[index],
                                    year: widget.year,
                                    season: widget.season,
                                  ),
                                ),
                              );
                              setState(() {
                                _selectedIndex = null;
                              });
                            },
                            hoverColor: theme.primaryColor.withOpacity(0.1),
                          ),
                          if ((isSelected || isHovered) && iconPath != null)
                            Positioned(
                              right: 40.0,
                              top: -18.0, // Negative top to overflow upward
                              child: Container(
                                height: 100.0,
                                width: 100.0,
                                decoration: BoxDecoration(
                                  color: theme.primaryColor,
                                  borderRadius: BorderRadius.all(Radius.circular(8)),
                                ),
                                child: Center(
                                  child: Image.asset(
                                    iconPath,
                                    width: 60.0,
                                    height: 60.0,
                                    color: theme.scaffoldBackgroundColor,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}