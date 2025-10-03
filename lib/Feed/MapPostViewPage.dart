import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dietplanner/Feed/commentPage.dart';
import 'package:dietplanner/GetX/GetXController.dart';
import 'package:dietplanner/Services/Services.dart';
import 'package:dietplanner/viewersProfile/viewersProfilePage.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:like_button/like_button.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as MapBox;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../Chat/shareToChatPage.dart';
import '../Profile/ProfilePage.dart';
import 'LikesByPage.dart';
import 'PostModel.dart';

class Mappostviewpage extends StatefulWidget {
  final Post1 post;
  const Mappostviewpage({
    super.key,
    required this.post,
  });

  @override
  State<Mappostviewpage> createState() => _MappostviewpageState();
}

class _MappostviewpageState extends State<Mappostviewpage>
    with TickerProviderStateMixin {
  final FoodController foodController = Get.put(FoodController());
  bool _isLiking = false;
  Timer? _debounceTimer;
  final GlobalKey mapKey = GlobalKey();
  final ValueNotifier<double> _sheetSizeNotifier = ValueNotifier<double>(0.0);
  final DraggableScrollableController _draggableController =
  DraggableScrollableController();
  bool _showAppBar = false;
  late AnimationController _overlayAnimationController;
  double lastZoomLevel = 0;
  late Animation<double> _overlayScaleAnimation;
  late Animation<double> _overlayOpacityAnimation;
  String userText = "";
  @override
  void initState() {
    super.initState();
    _overlayAnimationController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 500), // Overlay animation duration
    );
    _overlayScaleAnimation = Tween<double>(begin: 0.0, end: 1.5).animate(
      CurvedAnimation(
          parent: _overlayAnimationController, curve: Curves.easeOut),
    );
    _overlayOpacityAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
          parent: _overlayAnimationController,
          curve: Interval(0.5, 1.0, curve: Curves.easeIn)),
    );
    _overlayAnimationController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _overlayAnimationController.reverse();
      }
    });
    _draggableController.addListener(() {
      _sheetSizeNotifier.value = _draggableController.size;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _draggableController.animateTo(
        0.5,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    });
  }

  String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      final now = DateTime.now();
      final difference = now.difference(date);

      if (difference.inDays == 0) return 'Today';
      if (difference.inDays == 1) return 'Yesterday';
      if (difference.inDays <= 7) return '${difference.inDays}d ago';
      return DateFormat('MMM d, yyyy').format(date);
    } catch (e) {
      print('CommentPage: Error parsing date: $dateStr, error: $e');
      return dateStr;
    }
  }

  Widget _buildAvatar(String? imageUrl) {
    return CircleAvatar(
      radius: 20,
      backgroundColor: Colors.grey[200],
      child: ClipOval(
        child: imageUrl != null && imageUrl.isNotEmpty
            ? CachedNetworkImage(
          imageUrl: imageUrl,
          fit: BoxFit.cover,
          width: 40,
          height: 40,
          placeholder: (context, url) =>
          const CircularProgressIndicator(strokeWidth: 1),
          errorWidget: (context, url, error) {
            print(
                'CommentPage: Failed to load avatar image: $url, error: $error');
            return _buildDefaultAvatar();
          },
        )
            : _buildDefaultAvatar(),
      ),
    );
  }

  Future<void> _toggleLike(
      String postId, bool isLiked, String challengeType) async {
    try {
      final response = await Services.likePost(
        id: postId,
        childId: foodController.childId.value,
        isRunning: challengeType == 'Running' || challengeType == 'Cycling',
      );
      if (response['success'] != true) {
        throw Exception('Failed to toggle like: ${response['message']}');
      }
      if (response['data'] != null && response['data']['likes'] is int) {
        setState(() {
          widget.post.kudos = response['data']['likes'];
        });
      }
    } catch (e) {
      throw Exception('Error toggling like: $e');
    }
  }

  void debounce(Duration duration, VoidCallback callback) {
    if (_debounceTimer?.isActive ?? false) {
      _debounceTimer!.cancel();
    }
    _debounceTimer = Timer(duration, callback);
  }

  Widget _buildDefaultAvatar() {
    return Image.asset(
      'assets/profile.jpeg',
      fit: BoxFit.cover,
      width: 40,
      height: 40,
      errorBuilder: (context, error, stackTrace) {
        print('CommentPage: Failed to load asset image: $error');
        return const Icon(Icons.person, size: 20, color: Colors.grey);
      },
    );
  }

  Future<void> _shareRun(id, date, distance, duration, GlobalKey mapKey) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );
    try {
      final post = widget.post;
      String shareText = "🌟 Mission 2040 🌟\n\n"
          "${post.name} completed a ${post.group} activity!\n"
          "${post.distance}\n"
          "${post.duration}";

      if (post.postImage != null && post.postImage!.isNotEmpty) {
        String imageUrl = post.postImage!;
        if (imageUrl.contains('//api')) {
          imageUrl = imageUrl.replaceFirst('//api', '/api');
        }
        final response = await http.get(Uri.parse(imageUrl));
        if (response.statusCode == 200) {
          final tempDir = await getTemporaryDirectory();
          final file = File('${tempDir.path}/post_image_${post.id}.jpg');
          await file.writeAsBytes(response.bodyBytes);
          await Share.shareXFiles(
            [XFile(file.path)],
            text: shareText,
            subject: "Mission 2040 - ${post.name}'s ${post.group} Activity",
          );
          await file.delete();
        } else {
          print('Failed to download image: HTTP ${response.statusCode}');
          await Share.share(
            shareText,
            subject: "Mission 2040 - ${post.name}'s ${post.group} Activity",
          );
        }
      } else {
        await Share.share(
          shareText,
          subject: "Mission 2040 - ${post.name}'s ${post.group} Activity",
        );
      }
    } catch (e) {
      print('Error sharing run: $e');
      Get.snackbar('Error', 'Unable to share run with map image.');
    }
  }

  MapBox.MapboxMap? _mapboxMap;
  Uint8List? _startMarkerImage;
  Uint8List? _endMarkerImage;
  MapBox.PolylineAnnotationManager? _polylineManager;
  MapBox.PointAnnotationManager? _pointAnnotationManager;
  MapBox.PointAnnotation? _startMarker;
  MapBox.PointAnnotation? _endMarker;

  Future<void> _addMarkerImagesToStyle() async {
    if (_mapboxMap == null) return;

    try {
      if (_startMarkerImage != null) {
        final hasImage = await _mapboxMap!.style.hasStyleImage('start-marker');
        if (!hasImage) {
          await _mapboxMap!.style.addStyleImage(
            'start-marker',
            1.0,
            MapBox.MbxImage(
              width: 100,
              height: 100,
              data: _startMarkerImage!,
            ),
            false,
            [],
            [],
            null,
          );
        }
      }
      if (_endMarkerImage != null) {
        final hasImage = await _mapboxMap!.style.hasStyleImage('end-marker');
        if (!hasImage) {
          await _mapboxMap!.style.addStyleImage(
            'end-marker',
            1.0,
            MapBox.MbxImage(
              width: 100,
              height: 100,
              data: _endMarkerImage!,
            ),
            false,
            [],
            [],
            null,
          );
        }
      }
    } catch (e) {
      print("Error adding marker images: $e");
    }
  }

  Future<void> _loadMarkerImages() async {
    try {
      // Load start marker
      final ByteData startBytes = await rootBundle.load('assets/green.png');
      _startMarkerImage = startBytes.buffer.asUint8List();

      // Load end marker
      final ByteData endBytes = await rootBundle.load('assets/logo.jpg');
      _endMarkerImage = endBytes.buffer.asUint8List();
    } catch (e) {
      print("Could not load marker images: $e");
    }
  }

  Future<void> _initStartMarker(double lng, double lat) async {
    if (_startMarkerImage == null) return;

    _pointAnnotationManager ??=
    await _mapboxMap!.annotations.createPointAnnotationManager();

    if (_startMarker == null) {
      _startMarker = await _pointAnnotationManager?.create(
        MapBox.PointAnnotationOptions(
          geometry: MapBox.Point(
            coordinates: MapBox.Position(lng, lat),
          ),
          image: _startMarkerImage, // Use style ID instead of raw bytes
          iconSize: 0.4,
        ),
      );
    }
  }

  Future<void> _initEndMarker(double lng, double lat) async {
    if (_endMarkerImage == null) return;

    _pointAnnotationManager ??=
    await _mapboxMap!.annotations.createPointAnnotationManager();

    if (_endMarker == null) {
      _endMarker = await _pointAnnotationManager?.create(
        MapBox.PointAnnotationOptions(
          geometry: MapBox.Point(
            coordinates: MapBox.Position(lng, lat),
          ),
          image: _endMarkerImage, // Use style ID instead of raw bytes
          iconSize: 0.4,
        ),
      );
    }
  }

  Widget _buildPostCard() {
    final post = widget.post;
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (post.type != "Running" &&
              post.type != "Cycling" &&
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
          else if ((post.type == "Running" || post.type == "Cycling") &&
              post.mappingPoint != null &&
              post.mappingPoint!.isNotEmpty)

            Padding(
              padding: EdgeInsets.symmetric(vertical: 10.0),
              child: Container(
                height: MediaQuery.of(context).size.height,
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
                      child: MapBox.MapWidget(
                          key: ValueKey('map_${post.id}'),
                          cameraOptions: MapBox.CameraOptions(
                            center: MapBox.Point(
                              coordinates: MapBox.Position(
                                (post.mappingPoint![0]['lon'] ?? 0.0) as double,
                                (post.mappingPoint![0]['lat'] ?? 0.0) as double,
                              ),
                            ),
                            zoom: 16.0,
                          ),
                          styleUri: "mapbox://styles/mapbox/dark-v11",
                          onMapCreated: (MapBox.MapboxMap mapboxMap) async {
                            _mapboxMap = mapboxMap;
                            await _loadMarkerImages();

                            final List mappingPoints = post.mappingPoint!;
                            final double startLat =
                            (mappingPoints.first['lat'] ?? 0.0) as double;
                            final double startLon =
                            (mappingPoints.first['lon'] ?? 0.0) as double;
                            final double endLat =
                            (mappingPoints.last['lat'] ?? 0.0) as double;
                            final double endLon =
                            (mappingPoints.last['lon'] ?? 0.0) as double;

                            // Add marker images to style FIRST
                            await _addMarkerImagesToStyle();

                            // Disable gestures
                            await mapboxMap.gestures
                                .updateSettings(MapBox.GesturesSettings(
                              scrollEnabled: true,
                              quickZoomEnabled: true,
                              rotateEnabled: true,
                              pitchEnabled: true,
                              doubleTapToZoomInEnabled: true,
                              pinchToZoomEnabled: true,
                            ));

                            // Polyline route
                            final List<List<double>> lineCoords =
                            _convertRouteToPoints(post.mappingPoint!);
                            final geoJson = jsonEncode({
                              "type": "Feature",
                              "geometry": {
                                "type": "LineString",
                                "coordinates": lineCoords,
                              },
                            });

                            await mapboxMap.style
                                .addSource(MapBox.GeoJsonSource(
                              id: 'route_source_${post.id}',
                              data: geoJson,
                            ));

                            await mapboxMap.style.addLayer(MapBox.LineLayer(
                              id: 'route_layer_${post.id}',
                              sourceId: 'route_source_${post.id}',
                              lineColor: Colors.red.value,
                              lineWidth: 4,
                            ));

                            // Annotation managers
                            _polylineManager = await mapboxMap.annotations
                                .createPolylineAnnotationManager();
                            _pointAnnotationManager = await mapboxMap
                                .annotations
                                .createPointAnnotationManager();

                            // Add markers AFTER images are added to style
                            await _initStartMarker(startLon, startLat);
                            await _initEndMarker(endLon, endLat);
                          }),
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
        ],
      ),
    );
  }


  void _handleZoomChange(double sheetSize) {
    if (_mapboxMap == null) return;

    const double minZoom = 14.0;
    const double maxZoom = 16.0;
    const double zoomThreshold = 0.1;

    double zoomLevel = maxZoom - (sheetSize * (maxZoom - minZoom));

    if ((zoomLevel - lastZoomLevel).abs() > zoomThreshold) {
      lastZoomLevel = zoomLevel;
      _mapboxMap?.flyTo(
        MapBox.CameraOptions(
          zoom: zoomLevel,
        ),
        MapBox.MapAnimationOptions(duration: 300),
      );
    }
  }
  Widget _buildPostDetails() {
    final post = widget.post;
    final (distanceLabel, distanceValue) = _splitLabelValue(post.distance);
    final (stepsLabel, stepsValue) = _splitLabelValue(post.steps);
    final (durationLabel, durationValue) = _splitLabelValue(post.duration);

    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(25.0, 25.0, 25.0, 15.0),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () {
                    post.postUserId == foodController.childId.value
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
                    );
                    // Navigator.push(
                    //   context,
                    //   MaterialPageRoute(
                    //     builder: (context) => ViewersProfilePage(
                    //       userId: post.postUserId,
                    //       profileDetails: {},
                    //     ),
                    //   ),
                    // );
                  },
                  child: _buildAvatar(post.avatarUrl),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        post.name,
                        style: TextStyle(
                          color: Theme.of(context).primaryColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      Row(
                        children: [
                          Text(
                            "${post.group} ",
                            style: TextStyle(
                              color: Theme.of(context)
                                  .primaryColor
                                  .withOpacity(0.7),
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            _formatDate(post.dateTime),
                            style: TextStyle(
                              color: Theme.of(context)
                                  .primaryColor
                                  .withOpacity(0.7),
                              fontSize: 13,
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
          Padding(
            padding: const EdgeInsets.fromLTRB(25.0, 0.0, 25.0, 0.0),
            child: Text(
              post.message,
              style: TextStyle(
                color: Theme.of(context).primaryColor,
                fontSize: 18,
                fontWeight: FontWeight.w300,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10.0, 0.0, 25.0, 0.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(18.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              distanceLabel,
                              style: const TextStyle(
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
                        const SizedBox(width: 30),
                        const SizedBox(width: 30),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              durationLabel,
                              style: const TextStyle(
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
          // Padding(
          //   padding: EdgeInsets.fromLTRB(25.0, 0.0, 25.0, 15.0),
          //   child: Row(
          //     children: [
          //       if (post.likedByUsersUrl.any((url) => url.isNotEmpty))
          //         SizedBox(
          //           width: post.likedByUsersUrl.length * 25 + 10,
          //           height: 40,
          //           child: Stack(
          //             children:
          //                 List.generate(post.likedByUsersUrl.length, (index) {
          //               final imageUrl = post.likedByUsersUrl[index];
          //               return Positioned(
          //                 left: index * 20.0,
          //                 child: ClipOval(
          //                   child: Container(
          //                     width: 30,
          //                     height: 30,
          //                     color: Colors.grey[200],
          //                     child: imageUrl.isNotEmpty
          //                         ? CachedNetworkImage(
          //                             imageUrl: imageUrl,
          //                             fit: BoxFit.cover,
          //                             placeholder: (context, url) => Center(
          //                                 child: CircularProgressIndicator(
          //                                     strokeWidth: 1)),
          //                             errorWidget: (context, url, error) {
          //                               print(
          //                                   'Failed to load: $url, error: $error');
          //                               return Image.asset(
          //                                 'assets/profile.jpeg',
          //                                 fit: BoxFit.cover,
          //                               );
          //                             },
          //                           )
          //                         : Image.asset(
          //                             'assets/profile.jpeg',
          //                             fit: BoxFit.cover,
          //                             errorBuilder:
          //                                 (context, error, stackTrace) {
          //                               print(
          //                                   'Failed to load avatar fallback: $error');
          //                               return Icon(Icons.person,
          //                                   size: 16, color: Colors.grey);
          //                             },
          //                           ),
          //                   ),
          //                 ),
          //               );
          //             }),
          //           ),
          //         ),
          //       if (post.likedByUsersUrl.any((url) => url.isNotEmpty))
          //         SizedBox(width: 6),
          //       Text(
          //         "${post.kudos} gave kudos",
          //         style: TextStyle(color: Theme.of(context).primaryColor),
          //       ),
          //       const Spacer(),
          //       if (post.comments > 0)
          //         Text(
          //           post.comments == 1
          //               ? "${post.comments} comment"
          //               : "${post.comments} comments",
          //           style: TextStyle(
          //             color: Theme.of(context).primaryColor,
          //           ),
          //         ),
          //     ],
          //   ),
          // ),
          // SizedBox(height: 10),
          Padding(
            padding: EdgeInsets.fromLTRB(0.0, 0.0, 0.0, 15.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Row(
                      children: [
                        LikeButton(
                          size: 30,
                          isLiked: post.isLiked,
                          //  likeCount: post.kudos,
                          animationDuration: Duration(milliseconds: 2500),
                          circleColor: CircleColor(
                            start:
                            Colors.redAccent.shade100, // light red circle burst
                            end: Colors.redAccent.shade400,
                          ),
                          bubblesColor: BubblesColor(
                            dotPrimaryColor: Colors.red, // deep red bubbles
                            dotSecondaryColor: Colors.pinkAccent,
                          ),
                          likeBuilder: (bool isLiked) {
                            return Icon(
                              isLiked
                                  ? Icons.favorite
                                  : Icons.favorite_border_outlined,
                              color: isLiked
                                  ? Colors.red
                                  : Theme.of(context).primaryColor,
                              size: 30,
                            );
                          },
                          // countBuilder: (int? count, bool isLiked, String text) {
                          //   return Text(
                          //     text,
                          //     style: TextStyle(
                          //       color: isLiked ? Colors.green : Colors.grey,
                          //       fontWeight: FontWeight.bold,
                          //     ),
                          //   );
                          // },
                          onTap: (bool isLiked) async {
                            final previousIsLiked = isLiked;
                            final previousKudos = post.kudos;
                            final previousLikedBy =
                            List<String>.from(post.likedByUsersUrl);
                            final currentUserAvatarUrl =
                            "${Services.baseURL}${foodController.image.value}"
                                .replaceAll("//api", "/api");

                            if (currentUserAvatarUrl.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('User avatar URL is empty')),
                              );
                              return previousIsLiked;
                            }

                            setState(() {
                              post.isLiked = !isLiked;
                              post.kudos += post.isLiked ? 1 : -1;
                              if (post.isLiked) {
                                if (!post.likedByUsersUrl
                                    .contains(currentUserAvatarUrl)) {
                                  post.likedByUsersUrl
                                      .insert(0, currentUserAvatarUrl);
                                }
                              } else {
                                post.likedByUsersUrl.remove(currentUserAvatarUrl);
                              }
                            });

                            try {
                              await _toggleLike(post.id, post.isLiked, post.group);
                            } catch (e) {
                              setState(() {
                                post.isLiked = previousIsLiked;
                                post.kudos = previousKudos;
                                post.likedByUsersUrl = previousLikedBy;
                              });
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                    content: Text('Failed to toggle like: $e')),
                              );
                            }

                            return !isLiked;
                          },
                        ),
                        InkWell(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => LikesByPage(post: post),
                              ),
                            );
                          },
                          child: Text(
                            "  ${post.kudos} likes",
                            style: TextStyle(color: Theme.of(context).primaryColor,fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Row(
                  children: [
                    IconButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => CommentPage(post: post),
                          ),
                        );
                      },
                      icon: Icon(
                        Icons.comment_bank_outlined,
                        color: Theme.of(context).primaryColor,
                        size: 25,
                      ),
                    ),
                  ],
                ),
                // IconButton(
                //   icon: Icon(
                //     Icons.share_outlined,
                //     color: Theme.of(context).primaryColor,
                //     size: 25,
                //   ),
                //   onPressed: () async {
                //     if (post.type == "Running" || post.type == "Cycling") {
                //       await _shareRun(post.id, post.dateTime, post.distance,
                //           post.duration, mapKey);
                //     } else {
                //       String? userText;
                //
                //       await showModalBottomSheet(
                //         context: context,
                //         isScrollControlled: true,
                //         shape: RoundedRectangleBorder(
                //           borderRadius:
                //           BorderRadius.vertical(top: Radius.circular(20)),
                //         ),
                //         builder: (context) {
                //           return Padding(
                //             padding: EdgeInsets.only(
                //               bottom: MediaQuery.of(context).viewInsets.bottom,
                //               top: 16,
                //               left: 16,
                //               right: 16,
                //             ),
                //             child: Column(
                //               mainAxisSize: MainAxisSize.min,
                //               children: [
                //                 Row(
                //                   children: [
                //                     Text(
                //                       "Add a message to share",
                //                       style: TextStyle(
                //                           fontSize: 18,
                //                           fontWeight: FontWeight.bold),
                //                     ),
                //                   ],
                //                 ),
                //                 SizedBox(height: 12),
                //                 TextField(
                //                   maxLines: 2,
                //                   onChanged: (value) => userText = value,
                //                   decoration: InputDecoration(
                //                     hintText: "Write something...",
                //                     border: OutlineInputBorder(
                //                       borderRadius: BorderRadius.circular(12),
                //                     ),
                //                     contentPadding: EdgeInsets.symmetric(
                //                         horizontal: 12, vertical: 10),
                //                   ),
                //                 ),
                //                 SizedBox(height: 16),
                //                 Row(
                //                   children: [
                //                     Expanded(
                //                       child: TextButton(
                //                         onPressed: () => Navigator.pop(context),
                //                         child: Text("Cancel"),
                //                       ),
                //                     ),
                //                     SizedBox(width: 8),
                //                     Expanded(
                //                       child: ElevatedButton(
                //                         onPressed: () {
                //                           Navigator.pop(
                //                               context); // close bottom sheet
                //                         },
                //                         style: ElevatedButton.styleFrom(
                //                           padding: EdgeInsets.symmetric(
                //                               vertical: 14),
                //                           shape: RoundedRectangleBorder(
                //                             borderRadius:
                //                             BorderRadius.circular(12),
                //                           ),
                //                         ),
                //                         child: Text("Share"),
                //                       ),
                //                     ),
                //                   ],
                //                 ),
                //                 SizedBox(height: 16),
                //               ],
                //             ),
                //           );
                //         },
                //       );
                //
                //       // Show loader while preparing to share
                //       EasyLoading.show(status: "Please Wait...");
                //       try {
                //         String shareText = "🌟 Mission 2040 🌟\n\n"
                //             "${post.name} completed a ${post.group} activity!\n"
                //             "${post.distance}\n"
                //             "${post.duration}\n"
                //             "${post.type == "Running" || post.type == "Cycling"
                //             ? "${Services.shareUrl}share?id=${post.id}&isRunning=true"
                //             : "${Services.shareUrl}share?id=${post.id}"}";
                //         // Add user input message to the share text
                //         if (userText!.trim().isNotEmpty) {
                //           shareText = "$userText\n\n$shareText";
                //         }
                //
                //         if (post.postImage != null &&
                //             post.postImage!.isNotEmpty) {
                //           String imageUrl = post.postImage!;
                //           if (imageUrl.contains('//api')) {
                //             imageUrl = imageUrl.replaceFirst('//api', '/api');
                //           }
                //           final response = await http.get(Uri.parse(imageUrl));
                //           if (response.statusCode == 200) {
                //             final tempDir = await getTemporaryDirectory();
                //             final file = File(
                //                 '${tempDir.path}/post_image_${post.id}.jpg');
                //             await file.writeAsBytes(response.bodyBytes);
                //             EasyLoading.dismiss();
                //             await Share.shareXFiles(
                //               [XFile(file.path)],
                //               text: shareText,
                //               subject:
                //               "Mission 2040 - ${post.name}'s ${post.group} Activity",
                //             );
                //             await file.delete();
                //           } else {
                //             EasyLoading.dismiss();
                //             print(
                //                 'Failed to download image: HTTP ${response.statusCode}');
                //             await Share.share(
                //               shareText,
                //               subject:
                //               "Mission 2040 - ${post.name}'s ${post.group} Activity",
                //             );
                //           }
                //         } else {
                //           EasyLoading.dismiss();
                //           await Share.share(
                //             shareText,
                //             subject:
                //             "Mission 2040 - ${post.name}'s ${post.group} Activity",
                //           );
                //         }
                //       } catch (e) {
                //         EasyLoading.dismiss();
                //         print('Error during sharing: $e');
                //         ScaffoldMessenger.of(context).showSnackBar(
                //           SnackBar(content: Text('Failed to share: $e')),
                //         );
                //       } finally {
                //         EasyLoading.dismiss();
                //         Navigator.of(context).pop();
                //       }
                //     }
                //   },
                // ),
                IconButton(
                  icon: Icon(
                    CupertinoIcons.paperplane,
                    color: Theme.of(context).primaryColor,
                    size: 25,
                  ),
                  onPressed: () async {
                    await showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                        BorderRadius.vertical(top: Radius.circular(20)),
                      ),
                      builder: (context) {
                        return Padding(
                          padding: EdgeInsets.only(
                            bottom: MediaQuery.of(context).viewInsets.bottom,
                            top: 16,
                            left: 16,
                            right: 16,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    "Add a message to share",
                                    style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                              SizedBox(height: 12),
                              TextField(
                                maxLines: 2,
                                onChanged: (value) => userText = value,
                                decoration: InputDecoration(
                                  hintText: "Write something...",
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  contentPadding: EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 10),
                                ),
                              ),
                              SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextButton(
                                      onPressed: () => Navigator.pop(context),
                                      child: Text("Cancel"),
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Center(
                                    child: Column(
                                      children: [
                                        ElevatedButton(
                                          onPressed: () async {
                                            Navigator.pop(context);
                                            EasyLoading.show(status: "Please Wait...");
                                            try {
                                              String shareText =
                                                  "🌟 Mission 2040 🌟\n\n"
                                                  "${post.name} completed a ${post.group} activity!\n"
                                                  "${post.distance}\n"
                                                  "${post.duration}\n"
                                                  "${post.type == "Running" || post.type == "Cycling" ? "${Services.shareUrl}share?id=${post.id}&isRunning=true" : ""}";

                                              if (userText != null && userText!.trim().isNotEmpty) {
                                                shareText = "$userText\n\n$shareText";
                                              }

                                              if (post.postImage != null && post.postImage!.isNotEmpty) {
                                                String imageUrl = post.postImage!;
                                                if (imageUrl.contains('//api')) {
                                                  imageUrl = imageUrl.replaceFirst('//api', '/api');
                                                }
                                                final response = await http.get(Uri.parse(imageUrl));
                                                if (response.statusCode == 200) {
                                                  final tempDir = await getTemporaryDirectory();
                                                  final file = File('${tempDir.path}/post_image_${post.id}.jpg');
                                                  await file.writeAsBytes(response.bodyBytes);

                                                  EasyLoading.dismiss();
                                                  await Share.shareXFiles(
                                                    [XFile(file.path)],
                                                    text: shareText,
                                                    subject: "Mission 2040 - ${post.name}'s ${post.group} Activity",
                                                  );

                                                  await file.delete();
                                                } else {
                                                  EasyLoading.dismiss();
                                                  await Share.share(
                                                    shareText,
                                                    subject: "Mission 2040 - ${post.name}'s ${post.group} Activity",
                                                  );
                                                }
                                              } else {
                                                EasyLoading.dismiss();
                                                await Share.share(
                                                  shareText,
                                                  subject: "Mission 2040 - ${post.name}'s ${post.group} Activity",
                                                );
                                              }
                                            } catch (e) {
                                              EasyLoading.dismiss();
                                              print('Error during sharing: $e');
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                SnackBar(content: Text('Failed to share: $e')),
                                              );
                                            }
                                          },
                                          style: ElevatedButton.styleFrom(
                                            shape: const CircleBorder(),
                                            padding: const EdgeInsets.all(16), // size of circle
                                          ),
                                          child: const Icon(
                                            Icons.share, // share icon
                                            size: 24,
                                          ),
                                        ),
                                        SizedBox(height: 4,),
                                        Text("share more")
                                      ],
                                    ),
                                  ),
                                  Expanded(
                                    child: Column(
                                      children: [
                                        ElevatedButton(
                                          onPressed: () {
                                            Navigator.pop(context);
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (context) =>
                                                    ShareToChatPage(
                                                        post: post,
                                                        userText: userText!),
                                              ),
                                            );
                                          },
                                          style: ElevatedButton.styleFrom(
                                            shape: const CircleBorder(), // makes it round
                                            padding: const EdgeInsets.all(20),
                                          ),
                                          child: Icon(CupertinoIcons.paperplane),
                                        ),
                                        SizedBox(height: 4,),
                                        Text("send to")
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 20),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCommentList() {
    return Column(
      children: [
        _buildPostCard(),
      ],
    );
  }

  List<List<double>> _convertRouteToPoints(List<dynamic> mappingPoint) {
    return mappingPoint
        .map<List<double>>((point) => [point['lon'] * 1.0, point['lat'] * 1.0])
        .toList();
  }

  (String, String) _splitLabelValue(String text) {
    final parts = text.split(' : ');
    if (parts.length == 2) {
      return (parts[0].trim(), parts[1].trim());
    }
    return ('', text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: true,
      top: true,
      child: Scaffold(
        extendBodyBehindAppBar: true,
        body: SafeArea(
          child: Stack(
            children: [
              Column(
                children: [
                  _buildCommentList(),
                ],
              ),
              ValueListenableBuilder<double>(
                valueListenable: _sheetSizeNotifier,
                builder: (context, size, child) {
                  if (_mapboxMap != null) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      _handleZoomChange(size);
                    });
                  }
                  if (size >= 0.8) {
                    return Positioned(
                      top: MediaQuery.of(context).padding.top,
                      left: 0,
                      right: 0,
                      child: AppBar(
                        toolbarHeight: MediaQuery.of(context).size.height * 0.1,
                        leading: GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Icon(
                            Icons.chevron_left_rounded,
                            color: Theme.of(context).primaryColor,
                            size: 35,
                          ),
                        ),
                        title: Text(
                          "${widget.post.group}",
                          style: TextStyle(color: Theme.of(context).primaryColor),
                        ),
                        backgroundColor: Theme.of(context).cardColor,
                        elevation: 0,
                      ),
                    );
                  } else {
                    return Positioned(
                      top: MediaQuery.of(context).padding.top + 45,
                      left: 20,
                      child: GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.8),
                            shape: BoxShape.circle,
                          ),
                          padding: EdgeInsets.all(6),
                          child: Icon(
                            Icons.chevron_left_rounded,
                            color: Theme.of(context).primaryColor,
                            size: 35,
                          ),
                        ),
                      ),
                    );
                  }
                },
              ),
              DraggableScrollableSheet(
                controller: _draggableController,
                initialChildSize: 0.5,
                minChildSize: 0.13,
                maxChildSize: 0.9,
                snap: false,
                snapSizes: [0.2, 0.5, 0.9],
                builder:
                    (BuildContext context, ScrollController scrollController) {
                  return Container(
                    decoration: BoxDecoration(
                      color: Theme.of(context).scaffoldBackgroundColor,
                      borderRadius:
                      BorderRadius.vertical(top: Radius.circular(25)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 10,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                    child: SingleChildScrollView(
                      controller: scrollController,
                      child: Column(
                        children: [
                          ValueListenableBuilder<double>(
                            valueListenable: _sheetSizeNotifier,
                            builder: (context, size, child) {
                              return size < 0.9
                                  ? Padding(
                                padding: const EdgeInsets.symmetric(
                                    vertical: 10),
                                child: Container(
                                  width: 40,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    color: Colors.grey[400],
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              )
                                  : const SizedBox.shrink();
                            },
                          ),
                          _buildPostDetails(),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _draggableController.dispose();
    super.dispose();
  }
}
