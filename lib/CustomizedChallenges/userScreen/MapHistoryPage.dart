import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../Services/Services.dart';
import 'CustomizedMapView.dart';


class MapChallengeHistoryScreen extends StatefulWidget {
  final String challengeCategoryId;

  const MapChallengeHistoryScreen({super.key, required this.challengeCategoryId});

  @override
  State<MapChallengeHistoryScreen> createState() => _MapChallengeHistoryScreenState();
}

class _MapChallengeHistoryScreenState extends State<MapChallengeHistoryScreen> {
  List historyList = [];
  bool _isLoadingHistory = true;
  bool isFetchingMoreHistory = false;
  bool hasMoreHistory = true;
  int historyPageNumber = 1;
  final int historyPageSize = 10;

  @override
  void initState() {
    super.initState();
    fetchCustomizedChallengeHistory();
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
        "categoryId": widget.challengeCategoryId,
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

  Future<void> _postRun(String temp, String childId) async {
    setState(() {
      for (var run in historyList) {
        if (run['_id'] == temp) {
          run['isPosted'] = "Posted";
          break;
        }
      }
    });

    await Services.updateStatus(temp, childId);
  }

  String _formatDuration(String startTime, String endTime) {
    try {
      final startParts = startTime.split(':');
      final endParts = endTime.split(':');

      final start = DateTime(
        2025, 1, 1,
        int.parse(startParts[0]),
        int.parse(startParts[1]),
        startParts.length > 2 ? int.parse(startParts[2]) : 0,
      );

      final end = DateTime(
        2025, 1, 1,
        int.parse(endParts[0]),
        int.parse(endParts[1]),
        endParts.length > 2 ? int.parse(endParts[2]) : 0,
      );

      final duration = end.difference(start);
      final hours = duration.inHours;
      final minutes = duration.inMinutes.remainder(60);
      final seconds = duration.inSeconds.remainder(60);

      if (hours > 0) {
        return '${hours}h ${minutes}m ${seconds}s';
      } else if (minutes > 0) {
        return '${minutes}m ${seconds}s';
      } else {
        return '${seconds}s';
      }
    } catch (e) {
      print("Error formatting duration: $e");
      return 'N/A';
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: true,
      top: true,
      child: Scaffold(
        appBar: AppBar(
          title: Text('Map Challenge History'),
        ),
        body: _isLoadingHistory && historyPageNumber == 1
            ? Center(child: CircularProgressIndicator())
            : historyList.isEmpty
            ? Center(child: Text('No map challenges recorded yet'))
       : NotificationListener<ScrollNotification>(
          onNotification: (scrollNotification) {
            if (scrollNotification.metrics.pixels ==
                scrollNotification.metrics.maxScrollExtent &&
                hasMoreHistory &&
                !isFetchingMoreHistory) {
              fetchCustomizedChallengeHistory();
            }
            return false;
          },
          child: ListView.builder(
          itemCount: historyList.length + (hasMoreHistory ? 1 : 0),
          itemBuilder: (context, index) {
            if (index == historyList.length) {
              return Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(),
                ),

              );
            }

            final run = historyList[index];
            final date = DateTime.parse(run['createdAt'] ?? run['date']);
            double distance = run['distance'] is String
                ? double.tryParse(run['distance']) ?? 0.0
                : (run['distance'] as num?)?.toDouble() ?? 0.0;
            String distanceDisplay = distance >= 1
                ? "${distance.toStringAsFixed(2)} m"
                : "${(distance * 1000).toInt()} m";

            String durationText = _formatDuration(
              run['startTime'] ?? "",
              run['endTime'] ?? "",
            );

            String imageUrl = run["postImage"] ?? "";
            if (imageUrl.isNotEmpty && imageUrl.contains('//api')) {
              imageUrl = imageUrl.replaceFirst('//api', '/api');
            }

            return Card(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              elevation: 4,
              margin: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 8),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Flexible(
                          child: Text(
                            "Distance: $distanceDisplay",
                            style: TextStyle(fontWeight: FontWeight.bold),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Flexible(
                          child: Text(
                            "Duration: $durationText",
                            style: TextStyle(fontWeight: FontWeight.bold),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Flexible(
                          child: Text(
                            "Date: ${DateFormat('MMM d').format(date)}",
                            style: TextStyle(fontWeight: FontWeight.bold),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 10),
                    if (imageUrl.isNotEmpty)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: CachedNetworkImage(
                          height: 200,
                          width: double.infinity,
                          imageUrl: "${Services.baseURL}${imageUrl}",
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Center(
                            child: CircularProgressIndicator(
                                color: Colors.green, strokeWidth: 2),
                          ),
                          errorWidget: (context, url, error) {
                            print('Failed to load map image: $error');
                            return Container(
                              color: Colors.grey[300],
                              height: 200,
                              child: const Center(
                                child: Icon(Icons.broken_image,
                                    size: 50, color: Colors.grey),
                              ),
                            );
                          },
                        ),
                      )
                    else
                      Container(
                        height: 200,
                        color: Colors.grey[200],
                        child: Center(
                          child: Text(
                            'No Map Image Available',
                            style: TextStyle(color: Colors.grey),
                          ),
                        ),
                      ),
                    SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Text(
                          DateFormat.yMMMd().format(date),
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        // run['isPosted'] == "Draft"
                        //     ? TextButton.icon(
                        //   icon: Icon(Icons.publish, color: Colors.orange),
                        //   label: Text("Post", style: TextStyle(color: Colors.orange)),
                        //   onPressed: () => _postRun(run['_id'], run['childId']),
                        // )
                        //     : TextButton.icon(
                        //   icon: Icon(Icons.publish, color: Color(0xFF00800D)),
                        //   label: Text("Posted", style: TextStyle(color: Color(0xFF00800D))),
                        //   onPressed: () {},
                        // ),
                        TextButton.icon(
                          icon: Icon(Icons.remove_red_eye_rounded, color: Colors.blueAccent),
                          label: Text("View", style: TextStyle(color: Colors.blueAccent)),
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => MapViewPage(
                                runData: run, // Pass the raw run data directly
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),),
    );
  }
}