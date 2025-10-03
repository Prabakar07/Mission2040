import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:intl/intl.dart';
import '../Feed/MapPostViewPage.dart';
import '../Feed/PostModel.dart';
import '../GetX/GetXController.dart';
import '../Services/Services.dart';

class RunHistoryScreen extends StatefulWidget {
  const RunHistoryScreen({super.key});

  @override
  State<RunHistoryScreen> createState() => _RunHistoryScreenState();
}

class _RunHistoryScreenState extends State<RunHistoryScreen> {

  List historyList = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    getRunningHistory();
  }

  Future<void> getRunningHistory() async {
    setState(() {
      _loading = true;
    });
    try {
      final FoodController childController = Get.find();
      final childId = childController.childId.value;
      List<Map<String, dynamic>> history = await Services.getRunningHistoryByChild(childId);
      print("📜 Running History: $history");
      setState(() {
        historyList = history;
        _loading = false;
      });
    } catch (e) {
      print("❌ Error fetching running history: $e");
      setState(() {
        historyList = [];
        _loading = false;
      });
    }
  }

  Future<void> _postRun(String temp, String childId) async {
    setState(() {
      for (var run in historyList) {
        if (run['localId'] == temp) {
          run['isPosted'] = "Posted";
          break;
        }
      }
    });

    await Services.updateStatus(temp, childId);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: true,
      top: true,
      child: Scaffold(
        appBar: AppBar(
          title: Text('Run History'),
        ),
        body: _loading
            ? Center(child: CircularProgressIndicator())
            : historyList.isEmpty
            ? Center(child: Text('No runs recorded yet'))
            : ListView.builder(
          itemCount: historyList.length,
          itemBuilder: (context, index) {
            final run = historyList.reversed.toList()[index];
            print("run");
            print(run.toString());
            final date = DateTime.parse(run['date']);
            double distance = run['distance'] is String
                ? double.tryParse(run['distance']) ?? 0.0
                : (run['distance'] as num?)?.toDouble() ?? 0.0;
            String distanceDisplay = distance >= 1
                ? "${distance.toStringAsFixed(2)} m"
                : "${(distance * 1000).toInt()} m";
            DateTime time = DateTime.parse(run['date'] ?? run['datetime']);
            final timePartsStart = run["startTime"].split(':');
            final timePartsEnd = run["endTime"].split(':');

            final start = DateTime(
              2025, 1, 1, // any dummy date
              int.parse(timePartsStart[0]),
              int.parse(timePartsStart[1]),
              int.parse(timePartsStart[2]),
            );

            final end = DateTime(
              2025, 1, 1,
              int.parse(timePartsEnd[0]),
              int.parse(timePartsEnd[1]),
              int.parse(timePartsEnd[2]),
            );

            final duration = end.difference(start);
            final minutes = duration.inMinutes;
            final seconds = duration.inSeconds % 60;

            String imageUrl = run["postImage"];
            if (imageUrl.contains('//api')) {
              imageUrl = imageUrl.replaceFirst('//api', '/api');
            }
           final post1LikeData = Post1.fromJson(run);
            return Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 4,
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Text(
                          "Distance : ${distanceDisplay}",
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          "Duration : ${minutes}m ${seconds}s",
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          "Time : ${DateFormat('hh:mm a').format(time)}",
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: CachedNetworkImage(
                        height: 200,
                        width: double.infinity,
                        imageUrl: "${Services.baseURL}${imageUrl}",
                        fit: BoxFit.fill,
                        placeholder: (context, url) => Center(
                          child: CircularProgressIndicator(color: Colors.green, strokeWidth: 2),
                        ),
                        errorWidget: (context, url, error) {
                          print('Failed to load post image: $error');
                          return Container(
                            color: Colors.grey[300],
                            height: 250,
                            child: const Center(
                              child: Icon(Icons.broken_image, size: 50, color: Colors.grey),
                            ),
                          );
                        },
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Text(
                          DateFormat.yMMMd().format(date),
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        run['isPosted']=="Draft"
                            ? TextButton.icon(
                            icon: Icon(Icons.publish, color: Colors.orange),
                            label: Text("Post", style: TextStyle(color: Colors.orange)),
                            onPressed: () =>{
                              _postRun(
                                  run['localId'],
                                  run['childId']
                              ),
                            }
                        )
                            : TextButton.icon(
                            icon: Icon(Icons.publish, color: Color(0xFF00800D)),
                            label: Text("Posted", style: TextStyle(color: Color(0xFF00800D))),
                            onPressed: () =>{                            }
                        ),
                        TextButton.icon(
                            icon: Icon(Icons.remove_red_eye_rounded, color: Colors.blueAccent),
                            label: Text("View", style: TextStyle(color: Colors.blueAccent)),
                            onPressed: () =>{
                            Navigator.push(
                            context,
                            MaterialPageRoute(
                            builder: (context) => Mappostviewpage(post: post1LikeData)),
                            )
                            }
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );

          },
        ),
      ),
    );
  }

}
