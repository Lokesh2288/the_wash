import 'package:flutter/material.dart';

class ConfettiDecoration extends StatelessWidget {
  const ConfettiDecoration({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [

        Positioned(
          left: 25,
          top: 30,
          child: Icon(
            Icons.circle,
            size: 8,
            color: Colors.yellowAccent,
          ),
        ),

        Positioned(
          right: 60,
          top: 20,
          child: Icon(
            Icons.star,
            size: 12,
            color: Colors.white70,
          ),
        ),

        Positioned(
          left: 80,
          bottom: 40,
          child: Icon(
            Icons.diamond,
            size: 10,
            color: Colors.pinkAccent,
          ),
        ),
      ],
    );
  }
}