import 'package:flutter/material.dart';

class LinceAvatar extends StatelessWidget {
  final String? url;
  final double radius;
  final String name;

  const LinceAvatar({super.key, this.url, this.radius = 25, required this.name});

  @override
  Widget build(BuildContext context) {
    final seed = name.isEmpty ? 'Lince' : name;
    final avatarUrl = url ?? 'https://api.dicebear.com/7.x/bottts/png?seed=$seed';

    return CircleAvatar(
      radius: radius,
      backgroundColor: Colors.grey[300],
      backgroundImage: NetworkImage(avatarUrl),
    );
  }
}