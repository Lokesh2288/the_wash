import 'package:flutter/material.dart';

class FlagDecoration extends StatelessWidget {
  const FlagDecoration({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [

        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Container(
            height: 6,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xFFFF9933),
                  Colors.white,
                  Color(0xFF138808),
                ],
              ),
            ),
          ),
        ),

        Positioned(
          right: 35,
          top: 20,
          child: Icon(
            Icons.star,
            color: Colors.blue.shade700,
            size: 26,
          ),
        ),
      ],
    );
  }
}