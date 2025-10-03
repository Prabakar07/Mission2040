class Conversation {
  final String userId;
  final String name;
  final String? image;
  final String lastMessage;
  final String? lastMessageAt;
  final String sentBy;
  final bool seenByRecipient;
  final int unreadCount;
  final bool isOnline;

  Conversation({
    required this.userId,
    required this.name,
    this.image,
    required this.lastMessage,
    this.lastMessageAt,
    required this.sentBy,
    required this.seenByRecipient,
    required this.unreadCount,
    required this.isOnline,
  });

  factory Conversation.fromJson(Map<String, dynamic> json) {
    return Conversation(
      userId: json['userId'],
      name: json['name'],
      image: json['image'],
      lastMessage: json['lastMessage'],
      lastMessageAt: json['lastMessageAt'],
      sentBy: json['sentBy'],
      seenByRecipient: json['seenByRecipient'],
      unreadCount: json['unreadCount'],
      isOnline: json['isOnline'],
    );
  }
}
