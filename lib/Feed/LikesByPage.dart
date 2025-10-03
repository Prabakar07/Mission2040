import 'dart:convert';
import 'package:dietplanner/GetX/GetXController.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:get/get.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import '../Profile/ProfilePage.dart';
import '../services/services.dart';
import '../viewersProfile/viewersProfilePage.dart';
import 'PostModel.dart';
class LikesByPage extends StatefulWidget {
  final Post1 post;
  const LikesByPage({
    super.key,
    required this.post,
  });
  @override
  State<LikesByPage> createState() => _LikesByPageState();
}
class _LikesByPageState extends State<LikesByPage> {
  List<Map<String, dynamic>> likedBy = [];
  bool isLoading = true;
  String? errorMessage;
  final FoodController foodController = Get.find<FoodController>();
  final GlobalKey mapKey = GlobalKey();

  bool isFetchingMoreHistory = false;
  bool _isScrolled = false;
  bool _isLoadingAchievements = true; // Track loading state for achievements
  bool _isLoadingHistory = true; // Track loading state for history
  bool hasMoreHistory = true;
  int historyPageNumber = 1;
  final int historyPageSize = 25;
  late AnimationController _animationController;
  final ScrollController _scrollController = ScrollController();
  // final FoodController foodController = Get.find<FoodController>();
  @override
  void initState() {
    super.initState();
    _fetchLikedBy();

    _scrollController.addListener(() {
      setState(() {
        _isScrolled = _scrollController.offset > 0;
      });
    });

    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
          _scrollController.position.maxScrollExtent - 200 &&
          hasMoreHistory &&
          !isFetchingMoreHistory &&
          !_isLoadingHistory) {
        _fetchLikedBy();
      }
    });
  }
  @override
  void dispose() {

    super.dispose();
  }
  Future<void> _fetchLikedBy() async {
    try {
      final fetchedLikedBy = await Services.getLikedBY(
          childId: foodController.childId.value,
          challengeId: widget.post.id,
          isRunning:widget.post.type == "Running" || widget.post.type == "Cycling",
      skip: historyPageNumber,
    limit: historyPageSize,
      );
      print(
          'likedByPage: Fetched ${fetchedLikedBy.length} LikedBy: $fetchedLikedBy');
      setState(() {
        if (historyPageNumber == 1) {
          likedBy = fetchedLikedBy;
        } else {
          likedBy.addAll(fetchedLikedBy);
        }

        if (fetchedLikedBy.length < historyPageSize) {
          hasMoreHistory = false;
        } else {
          historyPageNumber++;
        }
        _isLoadingHistory = false;
        isFetchingMoreHistory = false;

        isLoading = false;
        errorMessage = fetchedLikedBy.isEmpty ? 'No likes found' : null;
      });
    } catch (e) {
      print('LikedByPage: Error fetching Likesby: $e');
      setState(() {
        _isLoadingHistory = false;
        isFetchingMoreHistory = false;
        errorMessage = 'Failed to load likedBy: $e';
        isLoading = false;
      });
    }
  }
  String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      final now = DateTime.now();
      final difference = now.difference(date);
      if (difference.inSeconds < 60) return 'Just now';
      if (difference.inMinutes < 60) return '${difference.inMinutes}m';
      if (difference.inHours < 24) return '${difference.inHours}h';
      if (difference.inDays < 7) return '${difference.inDays}d';
      final weeks = (difference.inDays / 7).floor();
      return '${weeks}w';
    } catch (e) {
      print('Error parsing date: $dateStr, error: $e');
      return dateStr;
    }
  }
  Widget _buildAvatar(String? imageUrl) {
    return CircleAvatar(
      radius: 25,
      backgroundColor: Color(0XFF045b31),
      child: ClipOval(
        child: imageUrl != null && imageUrl.isNotEmpty
            ? CachedNetworkImage(
          imageUrl: imageUrl,
          fit: BoxFit.cover,
          width: 50,
          height: 50,
          errorWidget: (context, url, error) {
            print(
                'LikesByPage: Failed to load avatar image: $url, error: $error');
            return _buildDefaultAvatar();
          },
        )
            : _buildDefaultAvatar(),
      ),
    );
  }
  Widget _buildDefaultAvatar() {
    return Image.asset(
      'assets/profile.jpeg',
      fit: BoxFit.cover,
      width: 40,
      height: 40,
      errorBuilder: (context, error, stackTrace) {
        print('LikesByPAGE: Failed to load asset image: $error');
        return const Icon(Icons.person, size: 20, color: Colors.grey);
      },
    );
  }
  (String, String) _splitLabelValue(String text) {
    final parts = text.split(' : ');
    if (parts.length == 2) {
      return (parts[0].trim(), parts[1].trim());
    }
    return ('', text.trim());
  }
  List<List<double>> _convertRouteToPoints(List<dynamic> mappingPoint) {
    return mappingPoint
        .map<List<double>>((point) => [point['lon'] * 1.0, point['lat'] * 1.0])
        .toList();
  }
  Widget _buildPostCard() {
    final post = widget.post;
    final (distanceLabel, distanceValue) = _splitLabelValue(post.distance);
    final (stepsLabel, stepsValue) = _splitLabelValue(post.steps);
    final (durationLabel, durationValue) = _splitLabelValue(post.duration);

    return Card(
      color: Theme.of(context).scaffoldBackgroundColor,
      margin: EdgeInsets.only(bottom: 0),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (post.type != "Running" &&
              post.postImage != null &&
              post.postImage!.isNotEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 20.0),
              child: Container(
                height: 320,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(0.0),
                  child: Image(
                    image: NetworkImage(
                      post.postImage!.replaceFirst('//api', '/api'),
                    ),
                    fit: BoxFit.fitWidth,
                    errorBuilder: (context, error, stackTrace) {
                      print('Failed to load post image: $error');
                      return Container(
                        color: Colors.grey[300],
                        child: const Center(
                          child: Icon(
                            Icons.broken_image,
                            size: 50,
                            color: Colors.grey,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            )
          // Map for running posts
          else if (post.type == "Running" &&
              post.mappingPoint != null &&
              post.mappingPoint!.isNotEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 5.0),
              child: Container(
                height: MediaQuery.of(context).size.height * 0.6,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 0, vertical: 0),
                  decoration: BoxDecoration(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: RepaintBoundary(
                    key: mapKey,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: MapWidget(
                        key: ValueKey('map_${post.id}'),
                        cameraOptions: CameraOptions(
                          center: Point(
                            coordinates: Position(
                              (post.mappingPoint![0]['lon'] ?? 0.0) as double,
                              (post.mappingPoint![0]['lat'] ?? 0.0) as double,
                            ),
                          ),
                          zoom: 14.0,
                        ),
                        styleUri: "mapbox://styles/mapbox/dark-v11",
                        onMapCreated: (MapboxMap mapboxMap) async {
                          // Disable user interactions
                          await mapboxMap.gestures
                              .updateSettings(GesturesSettings(
                            scrollEnabled: true,
                            quickZoomEnabled: true,
                            rotateEnabled: true,
                            pitchEnabled: true,
                          ));
                          final List<List<double>> lineCoords =
                          _convertRouteToPoints(post.mappingPoint!);
                          final geoJson = jsonEncode({
                            "type": "Feature",
                            "geometry": {
                              "type": "LineString",
                              "coordinates": lineCoords,
                            },
                          });

                          await mapboxMap.style.addSource(GeoJsonSource(
                            id: 'route_source_${post.id}',
                            data: geoJson,
                          ));

                          await mapboxMap.style.addLayer(LineLayer(
                            id: 'route_layer_${post.id}',
                            sourceId: 'route_source_${post.id}',
                            lineColor: Colors.red.value, // Red line
                            lineWidth: 4,
                          ));
                        },
                      ),
                    ),
                  ),
                ),
              ),
            )
          // Fallback for no image or map
          else
            Padding(
              padding: EdgeInsets.fromLTRB(25.0, 0.0, 25.0, 10.0),
              child: Text(
                " ",
                style: TextStyle(
                  color: Theme.of(context).primaryColor,
                  fontSize: 15,
                ),
              ),
            ),
          //
          SizedBox(height: 0),
          Padding(
            padding: EdgeInsets.fromLTRB(25.0, 0.0, 25.0, 0.0),
            child: Text(
              post.message,
              style: TextStyle(
                color: Theme.of(context).primaryColor,
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          InkWell(
            onTap: () => post.postUserId == foodController.childId.value
                ? Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ProfilePage(),
              ),
            )
                : Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ViewersProfilePage(
                  userId: post.postUserId,
                  profileDetails: {},
                ),
              ),
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(25.0, 0.0, 25.0, 0.0),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 15,
                    backgroundImage: post.avatarUrl != null
                        ? NetworkImage(post.avatarUrl!)
                        : const AssetImage('assets/profile.jpeg')
                    as ImageProvider,
                    onBackgroundImageError: post.avatarUrl != null
                        ? (exception, stackTrace) {
                      print('Failed to load avatar image: $exception');
                    }
                        : null,
                  ),
                  SizedBox(width: 15),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              post.name,
                              style: TextStyle(
                                color: Theme.of(context).primaryColor,
                                fontWeight: FontWeight.normal,
                                fontSize: 15,
                              ),
                            ),
                            SizedBox(width: 15),
                            Text(
                              "(${post.group})",
                              style: TextStyle(
                                color: Theme.of(context)
                                    .primaryColor
                                    .withOpacity(0.7),
                                fontWeight: FontWeight.normal,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Text(
                              post.dateTime ?? 'Unknown time',
                              style: TextStyle(
                                color: Theme.of(context)
                                    .primaryColor
                                    .withOpacity(0.7),
                                fontWeight: FontWeight.normal,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          Padding(
            padding: EdgeInsets.fromLTRB(10.0, 0.0, 25.0, 0.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(18.0, 0.0, 18.0, 18.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              distanceLabel,
                              style: TextStyle(
                                color: Color(0xFFFFD700),
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              distanceValue,
                              style: TextStyle(
                                color: Theme.of(context).primaryColor,
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(width: 30),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              stepsLabel,
                              style: TextStyle(
                                color: Color(0xFFFFD700),
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              stepsValue,
                              style: TextStyle(
                                color: Theme.of(context).primaryColor,
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(width: 30),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              durationLabel,
                              style: TextStyle(
                                color: Color(0xFFFFD700),
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              durationValue,
                              style: TextStyle(
                                color: Theme.of(context).primaryColor,
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  Widget _buildCommentItem(Map<String, dynamic> likedby) {
    print('LikedBy pAGE: Building LIKEDBY item: $likedby');
    final imageUrl = Services.getFullImageUrl(likedby['image']?.toString());
    var followingStatus = likedby["isFollowing"] as bool? ?? false;
    var followerStatus = likedby["isFollower"] as bool? ?? false;
    final name = likedby['name']?.toString() ?? '';
    final username = likedby['username']?.toString() ?? "";
    final childId =likedby['_id'] ?? 0;
    final createdAt = likedby['createdAt']?.toString() ?? '';

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.0, horizontal: 10.0),
      child: ListTile(
        leading: GestureDetector(
            onTap: () =>childId == foodController.childId.value

                ? Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ProfilePage(),
              ),
            )
                : Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ViewersProfilePage(
                  userId: childId ?? 0,
                  profileDetails: {},
                ),
              ),
            ),
            child: _buildAvatar(imageUrl)),
        title: Row(
          children: [
            Text(
              username,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(
              width: 10,
            ),
            Icon(
              Icons.circle,
              size: 5,
            ),
            SizedBox(
              width: 10,
            ),
            Text(
              _formatDate(createdAt),
              style: TextStyle(
                color: Colors.grey[500],
                fontSize: 12,
              ),
            ),
          ],
        ),
        trailing: childId != foodController.childId.value
            ? IntrinsicWidth(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 4.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                StatefulBuilder(
                  builder: (BuildContext context, StateSetter setButtonState) {
                    String buttonText;
                    IconData buttonIcon;
                    Color buttonColor;

                    if (followingStatus) {
                      buttonText = "Unfollow";
                      buttonIcon = Icons.person_remove;
                      buttonColor = Colors.black54;
                    } else if (followerStatus && !followingStatus) {
                      buttonText = "Follow back";
                      buttonIcon = Icons.person_add;
                      buttonColor = Colors.green.shade900;
                    } else {
                      buttonText = "Follow";
                      buttonIcon = Icons.person_add;
                      buttonColor = Colors.green.shade900;
                    }

                    return GestureDetector(
                      onTap: () async {
                        final originalState = followingStatus;
                        setButtonState(() {
                          followingStatus = !followingStatus;
                        });

                        final input = {
                          "id": foodController.childId.value,
                          "childId": childId,
                          "status": followingStatus
                              ? "following"
                              : "Unfollowing",
                        };

                        try {
                          final result =
                          await Services.updateFollowingStatus(input);
                          if (result.isEmpty) {
                            setButtonState(() {
                              followingStatus = originalState;
                            });
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content:
                                  Text("Failed to update follow status"),
                                ),
                              );
                            }
                          }
                        } catch (e) {
                          setButtonState(() {
                            followingStatus = originalState;
                          });
                        }
                      },
                      child: Container(
                        width: 100,
                        padding:
                        EdgeInsets.symmetric(horizontal: 2, vertical: 5),
                        decoration: BoxDecoration(
                          color: buttonColor,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(buttonIcon, color: Colors.white, size: 19),
                            SizedBox(width: 6),
                            Text(
                              buttonText,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),

                SizedBox(width: 12),
              ],
            ),
          ),
        )
            : null,
        // subtitle: Column(
        //   crossAxisAlignment: CrossAxisAlignment.start,
        //   children: [
        //     Text(
        //       commentText,
        //       style: TextStyle(
        //           fontSize: 14, color: Theme.of(context).primaryColor),
        //     ),
        //     // SizedBox(height: 4),
        //   ],
        // ),
      ),
    );
  }
  Widget _buildLoadingState() {
    return  Padding(
      padding: EdgeInsets.symmetric(vertical: 36.0),
      child: Center(
        child: SizedBox(
          width: 60,
          height: 60,
          child: CircularProgressIndicator(
            color: Colors.grey,
            strokeWidth: 2,
          ),
        ),
      ),
    );
  }
  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            "",
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.red, fontSize: 16),
          ),
          const SizedBox(height: 16),
          Text('No likes for this post yet'),
        ],
      ),
    );
  }
  Widget _buildEmptyState() {
    return  Center(
      child: Text(
        'No Likes yet',
        style: TextStyle(fontSize: 16,color:Theme.of(context).primaryColor),
      ),
    );
  }
  Widget _buildLikedBYList() {
    print(
          'LikedByPage: Building comment list with ${likedBy.length} Likes');
    return SingleChildScrollView(
      child: Column(
        children: [
          // _buildPostCard(),
          Padding(
            padding: const EdgeInsets.only(
              left: 22.0,
              top: 15,
              bottom: 5,
            ),
            // child: Align(
            //     alignment: Alignment.centerLeft,
            //       child: Text("LikedBy",
            //         style: TextStyle(
            //             color: Theme.of(context).primaryColor,
            //             fontSize: 22,
            //             fontWeight: FontWeight.w800))),
          ),
          if (likedBy.isEmpty) _buildEmptyState(),
          if (likedBy.isNotEmpty)
            ...likedBy
                .asMap()
                .entries
                .map((entry) => _buildCommentItem(entry.value))
                .toList(),
        ],
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    print(
        'LikedBypAGE: Building UI, isLoading: $isLoading, errorMessage: $errorMessage, LikedBY: ${likedBy.length}');
    return SafeArea(
      bottom: true,
      top: true,
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        appBar: AppBar(
          leading: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: IconButton(
            onPressed: () => Navigator.pop(context),icon: Icon(Icons.arrow_back,     color: Theme.of(context).primaryColor, size: 23,),),
          ),
          title: Text('Likes',
              style: TextStyle(color: Theme.of(context).primaryColor)),
          backgroundColor: Theme.of(context).cardColor,
          foregroundColor: Colors.white,
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: isLoading
                    ? _buildLoadingState()
                    : errorMessage != null
                    ? _buildErrorState()
                    : _buildLikedBYList(),
              ),

            ],
          ),
        ),
      ),
    );
  }
}
