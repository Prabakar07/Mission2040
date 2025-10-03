import 'dart:math' as math;
import 'package:dietplanner/Services/Services.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'OlympicLoader.dart';
import 'YearsGame.dart';


class Allgames extends StatefulWidget {
  const Allgames({super.key});

  @override
  State<Allgames> createState() => _AllgamesState();
}

class _AllgamesState extends State<Allgames> {
  bool _isLoading = true;
  int visibleOlympicCount = 7;
  List<dynamic> olympicData = [];

  @override
  void initState() {
    super.initState();
    _fetchOlympicData();
  }

  Future<void> _fetchOlympicData() async {
    try {
      final data = await Services.fetchOlympicData();
      setState(() {
        olympicData = data;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Try again for sometimes')),
      );
    }
  }

  void _loadMoreOlympics() {
    setState(() {
      visibleOlympicCount += 7;
      if (visibleOlympicCount > olympicData.length) {
        visibleOlympicCount = olympicData.length;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      bottom: true,
      top: true,
      child: Scaffold(
        body: _isLoading
            ? Center(child: OlympicRingsLoader()) // Use the new OlympicRingsLoader widget
            : SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(padding: EdgeInsets.only(top: 60.0)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Text(
                  "OLYMPIC GAMES",
                  style: GoogleFonts.oswald(
                    textStyle: TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.bold,
                      color: theme.primaryColor,
                      letterSpacing: -1.9,
                    ),
                  ),
                ),
              ),
              SizedBox(height: 20),
              Padding(
                padding:  EdgeInsets.symmetric(horizontal: 16.0),
                child: Text(
                  "The Olympic Games are the world's only truly global, multi-sport, celebratory athletics competition. With more than 200 countries participating in over 400 events across the Summer and Winter Games, the Olympics are where the world comes to compete, feel inspired, and be together.",
                  style: TextStyle(
                      fontSize: 18,
                      color: theme.primaryColor.withOpacity(0.8)),
                ),
              ),
               SizedBox(height: 40),
              Padding(
                padding:  EdgeInsets.symmetric(horizontal: 16.0),
                child: Center(
                  child: Text(
                    "RELIVE PAST GAMES",
                    style: GoogleFonts.oswald(
                      textStyle: TextStyle(
                        fontSize: 50,
                        fontWeight: FontWeight.bold,
                        color: theme.primaryColor,
                        letterSpacing: -1.9,
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding:
                const EdgeInsets.symmetric(horizontal: 8.0, vertical: 0.0),
                child: Column(
                  children: [
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: visibleOlympicCount,
                      itemBuilder: (context, index) {
                        if (index >= olympicData.length) {
                          return const SizedBox.shrink();
                        }
                        final olympic = olympicData[index];
                        final year = olympic['Year']?.toString() ?? 'Unknown';
                        final name = olympic['Name'] ?? 'Unknown Event';
                        final season = olympic['Season'] ?? 'Unknown';
                        final imageUrl = olympic['image'] as String? ?? '';
                        return Card(
                          margin: EdgeInsets.zero,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(1),
                          ),
                          child: InkWell(
                            onTap: () {
                              try {
                                final yearInt = int.parse(year);
                                if (season.isEmpty || season == 'Unknown') {
                                  throw Exception('Invalid season');
                                }

                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => YearlyGames(
                                      year: yearInt,
                                      season: season,
                                    ),
                                  ),
                                );
                              } catch (e) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                      content: Text(
                                          'Invalid year or season for $name')),
                                );
                              }
                            },
                            child: Container(
                              height: 150,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: theme.cardColor,
                                borderRadius:
                                const BorderRadius.all(Radius.circular(1)),
                              ),
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          "$name ",
                                          style: TextStyle(
                                            fontSize: 25,
                                            fontWeight: FontWeight.w600,
                                            color: theme.primaryColor,
                                          ),
                                        ),
                                        SizedBox(height: 25),
                                        Text(
                                          "$season",
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w300,
                                            color: theme.primaryColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    width: 90,
                                    height: 90,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(10),
                                      color: Colors.white,
                                    ),
                                    child: ClipRRect(
                                      borderRadius:
                                      const BorderRadius.all(Radius.circular(10)),
                                      child: imageUrl.isNotEmpty
                                          ? Image.network(
                                        '${Services.baseURL}$imageUrl',
                                        fit: BoxFit.fitWidth,
                                        errorBuilder:
                                            (context, error, stackTrace) {
                                          return Image.asset(
                                            'assets/Olympic.jpeg',
                                            fit: BoxFit.fitHeight,
                                          );
                                        },
                                      )
                                          : Image.asset(
                                        'assets/Olympic.jpeg',
                                        fit: BoxFit.fitHeight,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                      separatorBuilder: (context, index) =>
                       SizedBox(height: 1),
                    ),
                    if (visibleOlympicCount < olympicData.length)
                    Padding(
                        padding:  EdgeInsets.only(top: 16.0),
                        child: Center(
                          child: GestureDetector(
                            onTap: _loadMoreOlympics,
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.transparent,
                                  width: 2,
                                ),
                              ),
                              child: CustomLoadMoreIcon(
                                color: Colors.grey,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }



}
class CustomLoadMoreIcon extends StatelessWidget {
  final Color color;

  const CustomLoadMoreIcon({Key? key, required this.color}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      foregroundPainter: LoadMoreIconPainter(color: color),
      child:  Center(
        child: Icon(
          Icons.arrow_downward,
          color: Theme.of(context).primaryColor,
          size: 15,
        ),
      ),
    );
  }
}
class LoadMoreIconPainter extends CustomPainter{
  final Color color;
  LoadMoreIconPainter({required this.color});
  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    final double radius = size.width / 2;
    const int numLines = 15;
    const double lineLength = 6.0;
    canvas.save();
    for (int i = 0; i < numLines; i++) {
    double angle = (i * 360 / numLines) * (math.pi / 180);
    double x1 = radius + radius * 0.9 * math.cos(angle);
    double y1 = radius + radius * 0.9 * math.sin(angle);
    double x2 = radius + (radius - lineLength) * math.cos(angle);
    double y2 = radius + (radius - lineLength) * math.sin(angle);
    canvas.drawLine(
    Offset(x1, y1),
    Offset(x2, y2),
    paint,
    );
    }
    canvas.restore();
    }

    @override
    bool shouldRepaint(CustomPainter oldDelegate) => false;
  }