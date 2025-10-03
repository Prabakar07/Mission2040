import 'package:cached_network_image/cached_network_image.dart';
import 'package:dietplanner/BottomNavigation/BottomNavigation.dart';
import 'package:dietplanner/Chat/Feeds.dart';
import 'package:dietplanner/Profile/ProfilePage.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:lottie/lottie.dart';
import 'package:socket_io_client/socket_io_client.dart' as socket_io;
import 'package:skeletonizer/skeletonizer.dart';
import 'dart:async';

import '../GetX/GetXController.dart';
import '../Services/Services.dart';
import 'SocketService.dart';
import 'chatScreen_test.dart';

class ChatListScreen extends StatefulWidget {
  @override
  _ChatListScreenState createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  String senderId = '';
  List<Map<String, dynamic>> conversations = [];
  socket_io.Socket? socket;
  final SocketService socketService = SocketService();
  final FoodController childController = Get.find();
  int page = 1;
  final int limit = 20;
  bool isLoadingMore = false;
  bool hasMoreConversations = true;
  ScrollController scrollController = ScrollController();
  TextEditingController _searchController = TextEditingController();
  bool isInitialLoading = true;
  final Map<String, Timer> debounceStatus = {};

  @override
  void initState() {
    super.initState();
    setState(() {
      senderId = childController.childId.value;
    });
    if (senderId.isNotEmpty) {
      _initSocket();
      _loadConversations();
      print("sanjeeva");
    }
    scrollController.addListener(() {
      if (scrollController.position.pixels >=
              scrollController.position.maxScrollExtent - 100 &&
          !isLoadingMore &&
          hasMoreConversations) {
        _loadMoreConversations();
      }
    });
  }

  void _initSocket() {
    socket = socketService.connectSocket(senderId);
    socket!.onConnect((_) {
      print("✅ Connected to socket");
      if (conversations.isNotEmpty) {
        final userIds = conversations.map((c) => c['userId']).toList();
        socket!.emit('requestOnlineStatuses', {'userIds': userIds});
      }
    });

    socket!.on('userOnlineStatus', (data) {
      if (debounceStatus.containsKey(data['childId'])) {
        debounceStatus[data['childId']]!.cancel();
      }
      debounceStatus[data['childId']] =
          Timer(const Duration(milliseconds: 1000), () {
        setState(() {
          for (var conv in conversations) {
            if (conv['userId'] == data['childId']) {
              conv['isOnline'] = data['isOnline'];
            }
          }
          conversations = List.from(conversations); // Force rebuild
        });
        debounceStatus.remove(data['childId']);
      });
    });

    socket!.on('onlineStatuses', (data) {
      final statuses = List<Map<String, dynamic>>.from(data['statuses']);
      setState(() {
        for (var conv in conversations) {
          final status = statuses.firstWhere(
            (s) => s['childId'] == conv['userId'],
            orElse: () => {'isOnline': false},
          );
          conv['isOnline'] = status['isOnline'];
        }
        conversations = List.from(conversations); // Force rebuild
      });
    });
    socket!.on('newMessage', (msg) {
      _updateConversation(msg);
    });
    socket!.on('messageSent', (msg) {
      _updateConversation(msg);
    });
    socket!.on('messageSeen', (seen) {
      setState(() {
        final conv = conversations.firstWhere(
          (c) =>
              c['userId'] ==
              (seen['conversationKey'].contains(senderId)
                  ? seen['conversationKey']
                      .replace(senderId, '')
                      .replace('_', '')
                  : senderId),
          orElse: () => {},
        );
        if (conv.isNotEmpty) {
          conv['seenByRecipient'] = true;
          conv['unreadCount'] = 0;
        }
        conversations = List.from(conversations); // Force rebuild
      });
    });
  }

  Future<void> _loadConversations() async {
    try {
      final newConversations =
          await Services.loadConversations(page, limit, _searchController.text);
      setState(() {
        conversations = newConversations;
        hasMoreConversations = newConversations.length == limit;
        isInitialLoading = false;
      });
      final userIds = conversations.map((conv) => conv['userId']).toList();
      if (userIds.isNotEmpty) {
        socket!.emit('requestOnlineStatuses', {'userIds': userIds});
      }
    } catch (e) {
      isInitialLoading = false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading conversations: $e')),
      );
    }
  }

  Future<void> _loadMoreConversations() async {
    if (isLoadingMore || !hasMoreConversations) return;
    setState(() {
      isLoadingMore = true;
      page++;
    });
    try {
      final newConversations =
          await Services.loadConversations(page, limit, _searchController.text);
      setState(() {
        conversations.addAll(newConversations);
        hasMoreConversations = newConversations.length == limit;
        isLoadingMore = false;
      });
      final userIds = newConversations.map((conv) => conv['userId']).toList();
      if (userIds.isNotEmpty) {
        socket!.emit('requestOnlineStatuses', {'userIds': userIds});
      }
    } catch (e) {
      setState(() {
        isLoadingMore = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading more conversations: $e')),
      );
    }
  }

  Future<void> _refresh() async {
    page = 1;
    _searchController.clear();
    await _loadConversations();
  }

  void _updateConversation(Map<String, dynamic> msg) {
    final recipientId =
        msg['senderId'] == senderId ? msg['recipientId'] : msg['senderId'];
    final isSentByMe = msg['senderId'] == senderId;
    final convIndex =
        conversations.indexWhere((c) => c['userId'] == recipientId);

    final conv = {
      'userId': recipientId,
      'name':
          convIndex >= 0 ? conversations[convIndex]['name'] : 'Unknown User',
      'image': convIndex >= 0 ? conversations[convIndex]['image'] : null,
      'lastMessage': msg['message'] ?? conversations[convIndex]['userName'] ,
      'lastMessageAt': msg['createdAt']?? "",
      'sentBy': msg['senderId']  ?? "",
      'seenByRecipient': isSentByMe ? true : false,
      'unreadCount': isSentByMe
          ? 0
          : (convIndex >= 0 ? conversations[convIndex]['unreadCount'] + 1 : 1),
      'isOnline': convIndex >= 0 ? conversations[convIndex]['isOnline'] : false,
    };

    setState(() {
      if (convIndex >= 0) {
        conversations[convIndex] = conv;
      } else {
        conversations.insert(0, conv); // Insert at top for new
      }
      conversations.sort((a, b) => DateTime.parse(b['lastMessageAt'])
          .compareTo(DateTime.parse(a['lastMessageAt'])));
      conversations = List.from(conversations); // Force rebuild
    });
  }

  String _formatTimestamp(String? lastMessageAt, bool? seenByRecipient) {
    if (lastMessageAt == null || lastMessageAt.isEmpty) return "";

    DateTime? messageDate;
    try {
      messageDate = DateTime.tryParse(lastMessageAt);
    } catch (e) {
      return "";
    }
    if (messageDate == null) return "";

    final now = DateTime.now();
    final diff = now.difference(messageDate);

    final diffMins = diff.inMinutes;
    final diffHours = diff.inHours;
    final diffDays = diff.inDays;
    final diffWeeks = (diffDays / 7).floor();

    final seen = seenByRecipient == true;

    if (diffMins < 1) {
      return seen ? "seen just now" : "sent just now";
    } else if (diffMins < 60) {
      return seen ? "seen ${diffMins}m ago" : "sent ${diffMins}m ago";
    } else if (diffHours < 24) {
      return seen ? "seen ${diffHours}h ago" : "sent ${diffHours}h ago";
    } else if (diffDays < 7) {
      return "${diffDays}d";
    } else if (diffWeeks < 4) {
      return "${diffWeeks}w";
    } else {
      return seen ? "seen" : "sent";
    }
  }


  void _selectConversation(Map<String, dynamic> conv) {
    Get.to(ChatTest(
      recipientId: conv['userId'] ?? "",
      imgepath: conv['image'] ?? "",
      name: conv['name'] ?? "",
    ));
  }

  List<Map<String, dynamic>> _dummyConversations() {
    return List.generate(
        10,
        (index) => {
              'userId': 'dummy$index',
              'name': 'Loading User',
              'image': null,
              'lastMessage': 'This is a placeholder   ',
              'lastMessageAt': DateTime.now().toIso8601String(),
              'sentBy': 'dummy',
              'seenByRecipient': false,
              'unreadCount': 0,
              'isOnline': false,
            });
  }

  @override
  void dispose() {
    socketService.disconnect();
    scrollController.dispose();
    _searchController.dispose();
    debounceStatus.values.forEach((timer) => timer.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () {

        Get.offAll(
          () => BottomNavigation(
            index: 0,
            tab: 5,
            age: childController.age.value,
            gender: childController.gender.value ?? "",
            bmi: childController.bmi.value,
            childId: childController.childId.value,
          ),
          transition: Transition.rightToLeft,
          duration: Duration(milliseconds: 400),
        );
        return Future.value(true);
      },
      child: SafeArea(
        bottom: true,
        top: true,
        child: Scaffold(
          appBar: AppBar(
            elevation: 0,
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            title: Text(
              childController.name.value.toString(),
              style: TextStyle(
                color: Theme.of(context).primaryColor,
                fontWeight: FontWeight.w600,
                fontSize: 18,
              ),
            ),
            centerTitle: false,
            leading: IconButton(
              onPressed: () {
                // Get.off(FeedsPage());
                Get.offAll(
                  () => BottomNavigation(
                    index: 0,
                    tab: 5,
                    age: childController.age.value,
                    gender: childController.gender.value ?? "",
                    bmi: childController.bmi.value,
                    childId: childController.childId.value,
                  ),
                  transition: Transition.rightToLeft,
                  duration: Duration(milliseconds: 400),
                );
              },
              icon: Icon(
                Icons.arrow_back_outlined,
                color: Theme.of(context).primaryColor,
                size: 25,
              ),
            ),
          ),
          body: Skeletonizer(
            enabled: isInitialLoading,
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: CustomScrollView(
                controller: scrollController,
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: TextFormField(
                        controller: _searchController,
                        onChanged: (value) {
                          setState(() {
                            isInitialLoading = true;
                          });
                          page = 1;
                          _loadConversations();
                        },
                        style: TextStyle(color: Theme.of(context).primaryColor),
                        decoration: InputDecoration(
                          hintText: 'Search',
                          hintStyle: TextStyle(color: Colors.white, fontSize: 16),
                          prefixIcon: Icon(Icons.search, color: Colors.grey),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                            icon: Icon(Icons.clear, color: Colors.grey),
                            onPressed: () {
                              _searchController.clear();
                              isInitialLoading = true;
                              page = 1;
                              _loadConversations();
                            },
                          )
                              : null,
                          filled: true,
                          fillColor: Colors.grey[900],
                          contentPadding: EdgeInsets.symmetric(vertical: 10),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(30),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                  ),

                  conversations.isEmpty && !isInitialLoading
                      ? SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Lottie.network(
                            'https://lottie.host/32f43f6f-5c70-4789-9230-a3d09febd281/i09JuPfgLo.json',
                            width: 200,
                            height: 200,
                            fit: BoxFit.contain,
                          ),
                          SizedBox(height: 16),
                          Text(
                            'No Conversation Yet',
                            style: TextStyle(
                              fontSize: 18,
                              color: Theme.of(context).primaryColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                      : SliverList(
                    delegate: SliverChildBuilderDelegate(
                          (context, index) {
                        if (isLoadingMore && index == conversations.length) {
                          return Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Center(
                              child: LoadingAnimationWidget.fourRotatingDots(
                                color: Theme.of(context).primaryColor,
                                size: 30,
                              ),
                            ),
                          );
                        }

                        final conv = isInitialLoading
                            ? _dummyConversations()[index]
                            : conversations[index];

                        return ListTile(
                          onTap: isInitialLoading ? null : () => _selectConversation(conv),
                          leading: Stack(
                            children: [
                              CircleAvatar(
                                radius: 30,
                                backgroundImage: CachedNetworkImageProvider(
                                  SocketService.imgUrl + (conv['image'] ?? ''),
                                ),
                              ),
                              if (conv['isOnline'])
                                Positioned(
                                  bottom: 0,
                                  right: 0,
                                  child: Container(
                                    width: 14,
                                    height: 14,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.green,
                                      border: Border.all(color: Colors.white, width: 2),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          title: Text(
                            conv['name']?.toString() ?? "",
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                            (conv['lastMessage'] != null && conv['lastMessage'].toString().isNotEmpty)
                                ? (conv['lastMessage'].toString().length > 30
                                ? '${conv['lastMessage'].toString().substring(0, 30)}...'
                                : conv['lastMessage'].toString())
                                : (conv['username']?.toString() ?? ""),
                            style: TextStyle(
                              color: (conv['seenByRecipient'] == true ||
                                  conv['sentBy']?.toString() == senderId)
                                  ? Colors.grey
                                  : Colors.white,
                              fontWeight: (conv['seenByRecipient'] == true ||
                                  conv['sentBy']?.toString() == senderId)
                                  ? FontWeight.normal
                                  : FontWeight.bold,
                            ),
                          ),
                          trailing: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                _formatTimestamp(
                                  conv['lastMessageAt']?.toString(),
                                  conv['seenByRecipient'] == true,
                                ),
                                style: const TextStyle(fontSize: 12, color: Colors.grey),
                              ),
                              if ((conv['unreadCount'] ?? 0) > 0 &&
                                  conv['sentBy']?.toString() != senderId)
                                Container(
                                  width: 20,
                                  height: 20,
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.blue,
                                  ),
                                  child: Center(
                                    child: Text(
                                      (conv['unreadCount'] ?? 0).toString(),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                      childCount: isInitialLoading
                          ? _dummyConversations().length
                          : conversations.length + (isLoadingMore ? 1 : 0),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
