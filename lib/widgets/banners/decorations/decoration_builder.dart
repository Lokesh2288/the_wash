import 'package:flutter/material.dart';

import 'wave_decoration.dart';
import 'circles_decoration.dart';
import 'confetti_decoration.dart';
import 'flag_decoration.dart';
import 'sparkles_decoration.dart';

class DecorationBuilder {
  static Widget build(String? decoration) {
    switch ((decoration ?? "wave").toLowerCase()) {
      case "circles":
        return const CircleDecoration();

      case "confetti":
        return const ConfettiDecoration();

      case "flag":
        return const FlagDecoration();

      case "sparkles":
        return const SparklesDecoration();

      case "wave":
      default:
        return const WaveDecoration();
    }
  }
}