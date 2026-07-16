import 'package:flutter/material.dart';

class CircleDecoration extends StatelessWidget {
  const CircleDecoration({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [

        Positioned(
          left: -40,
          top: -20,
          child: Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(.05),
            ),
          ),
        ),

        Positioned(
          right: -30,
          bottom: -30,
          child: Container(
            width: 180,
            height: 180,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(.06),
            ),
          ),
        ),
      ],
    );
  }
}