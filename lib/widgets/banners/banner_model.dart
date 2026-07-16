import 'package:flutter/material.dart';

class BannerModel {
  final String title, subtitle, offer, template;
  final String? code, startColor, endColor, icon;

  BannerModel({
    required this.title,
    required this.subtitle,
    required this.offer,
    required this.template,
    this.code,
    this.startColor,
    this.endColor,
    this.icon,
  });

  factory BannerModel.fromMap(Map<String,dynamic> map){
    return BannerModel(
      title: map['title'] ?? '',
      subtitle: map['subtitle'] ?? '',
      offer: map['offer'] ?? '',
      template: map['template'] ?? map['bg_type'] ?? 'modern',
      code: map['code'],
      startColor: map['start_color'],
      endColor: map['end_color'],
      icon: map['icon'],
    );
  }

  static Color parseColor(String? hex){
    if(hex==null||hex.isEmpty) return Colors.orange;
    final value=hex.replaceFirst('#','');
    return Color(int.parse('FF$value', radix:16));
  }
}
