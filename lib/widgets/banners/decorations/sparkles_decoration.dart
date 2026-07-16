import 'package:flutter/material.dart';

class SparklesDecoration extends StatelessWidget {
  const SparklesDecoration({super.key});

  Widget sparkle(double left,double top,double size,double opacity){
    return Positioned(
      left:left,
      top:top,
      child:Opacity(
        opacity:opacity,
        child:Icon(Icons.auto_awesome,color:Colors.white,size:size),
      ),
    );
  }

  @override
  Widget build(BuildContext context){
    return Stack(
      children:[
        sparkle(24,18,18,.8),
        sparkle(120,42,12,.55),
        sparkle(65,110,10,.45),
        Positioned(
          right:36,
          top:24,
          child:Opacity(
            opacity:.75,
            child:Icon(Icons.star_rounded,color:Colors.amberAccent,size:18),
          ),
        ),
        Positioned(
          right:95,
          bottom:48,
          child:Opacity(
            opacity:.55,
            child:Icon(Icons.auto_awesome,color:Colors.white,size:14),
          ),
        ),
        Positioned(
          left:-20,
          bottom:-20,
          child:Container(
            width:120,
            height:120,
            decoration:BoxDecoration(
              shape:BoxShape.circle,
              color:Colors.white.withOpacity(.04),
            ),
          ),
        ),
      ],
    );
  }
}
