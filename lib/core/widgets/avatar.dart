import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'package:habit_tracker_app/core/context_extensions.dart';

class Avatar extends StatelessWidget {
  const Avatar(this.size, {super.key, required this.photo});
  final double size;
  final Uint8List? photo;
  @override
  Widget build(BuildContext context) {
    if (photo == null && context.model.online) {
      return CircleAvatar(
        radius: size / 2,
        backgroundColor: const Color(0xffe8e5ff),
        foregroundColor: const Color(0xff403693),
        child: Icon(Icons.person_rounded, size: size * .65),
      );
    }
    return ClipOval(
      child: Image(
        image: photo == null
            ? const ResizeImage(
                AssetImage('assets/images/avatar.jpg'),
                width: 240,
              )
            : MemoryImage(photo!),
        height: size,
        width: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Icon(Icons.person, size: size),
      ),
    );
  }
}
