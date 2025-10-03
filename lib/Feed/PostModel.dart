import 'dart:convert';
import 'package:intl/intl.dart';
import '../Services/Services.dart';
import 'package:hive/hive.dart';
part 'PostModel.g.dart';
@HiveType(typeId: 0)
class Post1 {
  @HiveField(0) final String id;
  @HiveField(1) final String type;
  @HiveField(2) final String postUserId;
  @HiveField(3) final String name;
  @HiveField(4) final String group;
  @HiveField(5) final String dateTime;
  @HiveField(6) final String message;
  @HiveField(7) final String activity;
  @HiveField(8) final String activityDate;
  @HiveField(9) final String distance;
  @HiveField(10) final String pace;
  @HiveField(11) final String steps;
  @HiveField(12) final String? postImage;
  @HiveField(13) final String duration;
  @HiveField(14) int kudos;
  @HiveField(15) final int comments;
  @HiveField(16) final String? imageUrl;
  @HiveField(17) final String? avatarUrl;
  @HiveField(18)  List<String> likedByUsersUrl;
  @HiveField(19) bool isLiked;
  @HiveField(20) final String mappingPointJson;
  List<Map<String, dynamic>> get mappingPoint =>
      List<Map<String, dynamic>>.from(jsonDecode(mappingPointJson));
  @HiveField(21) bool isFollowing;

  Post1({
    required this.id,
    required this.type,
    required this.postUserId,
    required this.name,
    required this.group,
    required this.dateTime,
    required this.message,
    required this.activity,
    required this.activityDate,
    required this.distance,
    required this.pace,
    required this.steps,
    required this.postImage,
    required this.duration,
    required this.kudos,
    required this.comments,
    this.imageUrl,
    this.avatarUrl,
    required this.likedByUsersUrl,
    required this.isLiked,
    required this.mappingPointJson,
    required this.isFollowing

  });

  factory Post1.fromJson(Map<String, dynamic> json) {
    final childInfo = json['childInfo'] as Map<String, dynamic>? ?? {};
    print('childInfo: $childInfo'); // Debug print
    print('name: ${childInfo['name']}'); // Debug print
    print('image: ${childInfo['image']}'); // Debug print
    final name = childInfo['name']?.toString() ?? 'Unknown User';
    final image = childInfo['image']?.toString();
    final username = childInfo['username']?.toString() ?? ' User';

    final challengeType = json['challengeType']?.toString() ?? 'Unknown';
    final type = challengeType;

    final activityDate = _parseDate(json['datetime']) ?? _parseDate(json['date']) ?? DateTime.now();
    final postedDate = _parseDate(json['postedOn']) ?? _parseDate(json['datetime']) ?? activityDate;

    final duration = _getDuration(challengeType, json['startTime'], json['endTime']);
    final pace = _getPace(challengeType, json['distance'], json['startTime'], json['endTime']);
    final mappingPoint = (challengeType == 'Running' ||challengeType == 'Cycling') ? jsonDecode(json['mappingPoint'] ?? '[]') : [];

    final avatarUrl = _formatUrl(childInfo['image']);
    final postImageUrl = _formatUrl(json['postImage']);
    final imageUrl = json['youtubelink'] ?? json['socilMediaLink'];

    final likedByUsersUrl = _extractLikedUserImages(json['likedByUsers']);
    final isLiked =  json['isLiked'] is bool ? json['isLiked'] : false;

    return Post1(
      id: json['_id']?.toString() ?? '',
      type: type,
      postUserId: childInfo['_id']?.toString() ?? '',
      name: childInfo['name']?.toString() ?? '',
      group: challengeType,
      dateTime: DateFormat('MMM d, yyyy h:mm a').format(postedDate),
      message: '$challengeType activity completed!',
      activity: challengeType,
      activityDate: DateFormat('MMM d, yyyy').format(activityDate),
      distance: _formatDistance(challengeType, json),
      pace: pace,
      steps: _formatSteps(challengeType, json),
      duration: duration,
      kudos: json['likes'] is int ? json['likes'] : 0,
      comments: json['comments'] is List ? json['comments'].length : 0,
      postImage: postImageUrl,
      imageUrl: imageUrl?.toString(),
      avatarUrl: avatarUrl,
      likedByUsersUrl: likedByUsersUrl,
      isLiked: json['isLiked'] is bool ? json['isLiked'] : false,
      mappingPointJson: jsonEncode(mappingPoint),

      isFollowing: json['isFollowing'] is bool ? json['isFollowing'] : false,
    );
  }

  static String _formatDistance(String type, Map<String, dynamic> json) {
    if (type == 'Running' && json['distance'] != null) {
      return 'Distance : ${json['distance']} km';
    }
    else if (type == 'Cycling' && json['distance'] != null) {
      return 'Distance : ${json['distance']} km';
    }
    else if (['Pullups', 'Pushups', 'Squats', 'Skipping'].contains(type) && json['count'] != null) {
      return 'Count : ${json['count']}';
    } else if (type == 'Plank' && json['count'] != null) {
      return 'Duration : ${json['count']} s';
    }
    return 'N/A';
  }

  static String _formatSteps(String type, Map<String, dynamic> json) {
    if (type == 'Running' && json['steps'] != null) {
      return 'Steps : ${json['steps']}';
    }
    else if (type == 'Cycling' && json['steps'] != null) {
      return 'Steps : ${json['steps']}';
    }else if (['Pullups', 'Pushups', 'Squats', 'Plank', 'Skipping',].contains(type)) {
      return 'Rep : 1';
    }
    return 'N/A';
  }

  static String _getDuration(String type, String? start, String? end) {
    if ((type != 'Running' && type != 'Cycling') || start == null || end == null) return '';
    try {
      final diff = _parseTime(end).difference(_parseTime(start));
      final parts = <String>[
        if (diff.inHours > 0) "${diff.inHours} hr",
        if (diff.inMinutes.remainder(60) > 0 || diff.inHours > 0)
          "${diff.inMinutes.remainder(60)} m",
        "${diff.inSeconds.remainder(60)} s"
      ];
      return "Duration : ${parts.join(' ')}";
    } catch (_) {
      return 'N/A';
    }
  }

  static String _getPace(String type, dynamic distance, String? start, String? end) {
    if (type != 'Running' || distance == null || start == null || end == null) return 'N/A';
    try {
      final startTime = _parseTime(start);
      final endTime = _parseTime(end);
      final minutes = endTime.difference(startTime).inMinutes.toDouble();
      final dist = (distance as num).toDouble();
      if (minutes <= 0 || dist <= 0) return 'low pace';
      final pace = minutes / dist;
      final min = pace.floor();
      final sec = ((pace - min) * 60).round();
      return '$min:${sec.toString().padLeft(2, '0')} min/km';
    } catch (_) {
      return 'N/A';
    }
  }

  static List<String> _extractLikedUserImages(dynamic likedByUsers) {
    if (likedByUsers is! List) return [];
    final reversed = likedByUsers.reversed.take(3);
    return reversed.map((user) {
      final img = user['image']?.toString();
      return _formatUrl(img) ?? '';
    }).toList();
  }

  static String? _formatUrl(dynamic url) {
    if (url is! String || url.isEmpty) return null;
    if (!url.startsWith('/')) return url;
    final base = Services.baseURL.endsWith('/')
        ? Services.baseURL.substring(0, Services.baseURL.length - 1)
        : Services.baseURL;
    return '$base$url';
  }

  static DateTime? _parseDate(dynamic val) {
    if (val == null) return null;
    try {
      return DateTime.parse(val.toString());
    } catch (_) {
      return null;
    }
  }

  static DateTime _parseTime(String time) {
    try {
      final parts = time.split(':');
      return DateTime(2025, 1, 1,
          int.parse(parts[0]), int.parse(parts[1]), parts.length > 2 ? int.parse(parts[2]) : 0);
    } catch (_) {
      return DateTime.now();
    }
  }
  Post1 copyWith({
    int? kudos,
    bool? isLiked,
    List<String>? likedByUsersUrl,
  }) {
    return Post1(
      id: this.id,
      type: this.type,
      postUserId: this.postUserId,
      name: this.name,
      group: this.group,
      dateTime: this.dateTime,
      message: this.message,
      activity: this.activity,
      activityDate: this.activityDate,
      distance: this.distance,
      pace: this.pace,
      steps: this.steps,
      postImage: this.postImage,
      duration: this.duration,
      kudos: kudos ?? this.kudos,
      comments: this.comments,
      imageUrl: this.imageUrl,
      avatarUrl: this.avatarUrl,
      likedByUsersUrl: likedByUsersUrl ?? this.likedByUsersUrl,
      isLiked: isLiked ?? this.isLiked,
      mappingPointJson: this.mappingPointJson,
      isFollowing: this.isFollowing,
    );
  }

  @override
  String toString() => '''
Post1(
  id: $id,
  type: $type,
  postUserId: $postUserId,
  name: $name,
  group: $group,
  dateTime: $dateTime,
  message: $message,
  activity: $activity,
  activityDate: $activityDate,
  distance: $distance,
  pace: $pace,
  steps: $steps,
  postImage: $postImage,
  duration: $duration,
  kudos: $kudos,
  comments: $comments,
  imageUrl: $imageUrl,
  avatarUrl: $avatarUrl,
  likedByUsersUrl: $likedByUsersUrl,
  isLiked: $isLiked,
  mappingPoint: $mappingPoint
  isFollowing:$isFollowing
)''';
}