// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'PostModel.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class Post1Adapter extends TypeAdapter<Post1> {
  @override
  final int typeId = 0;

  @override
  Post1 read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Post1(
      id: fields[0] as String,
      type: fields[1] as String,
      postUserId: fields[2] as String,
      name: fields[3] as String,
      group: fields[4] as String,
      dateTime: fields[5] as String,
      message: fields[6] as String,
      activity: fields[7] as String,
      activityDate: fields[8] as String,
      distance: fields[9] as String,
      pace: fields[10] as String,
      steps: fields[11] as String,
      postImage: fields[12] as String?,
      duration: fields[13] as String,
      kudos: fields[14] as int,
      comments: fields[15] as int,
      imageUrl: fields[16] as String?,
      avatarUrl: fields[17] as String?,
      likedByUsersUrl: (fields[18] as List).cast<String>(),
      isLiked: fields[19] as bool,
      mappingPointJson: jsonEncode(fields[20]),
      isFollowing: fields[21] as bool,
    );
  }

  @override
  void write(BinaryWriter writer, Post1 obj) {
    writer
      ..writeByte(22)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.type)
      ..writeByte(2)
      ..write(obj.postUserId)
      ..writeByte(3)
      ..write(obj.name)
      ..writeByte(4)
      ..write(obj.group)
      ..writeByte(5)
      ..write(obj.dateTime)
      ..writeByte(6)
      ..write(obj.message)
      ..writeByte(7)
      ..write(obj.activity)
      ..writeByte(8)
      ..write(obj.activityDate)
      ..writeByte(9)
      ..write(obj.distance)
      ..writeByte(10)
      ..write(obj.pace)
      ..writeByte(11)
      ..write(obj.steps)
      ..writeByte(12)
      ..write(obj.postImage)
      ..writeByte(13)
      ..write(obj.duration)
      ..writeByte(14)
      ..write(obj.kudos)
      ..writeByte(15)
      ..write(obj.comments)
      ..writeByte(16)
      ..write(obj.imageUrl)
      ..writeByte(17)
      ..write(obj.avatarUrl)
      ..writeByte(18)
      ..write(obj.likedByUsersUrl)
      ..writeByte(19)
      ..write(obj.isLiked)
      ..writeByte(20)
      ..write(obj.mappingPoint)
      ..writeByte(21)
      ..write(obj.isFollowing);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Post1Adapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}