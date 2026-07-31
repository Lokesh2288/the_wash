import 'package:flutter/material.dart';
class SupportSectionTitle extends StatelessWidget{
 final String title;
 const SupportSectionTitle({super.key,required this.title});
 @override
 Widget build(BuildContext context)=>Text(title,style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold));
}
