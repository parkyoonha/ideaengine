import 'package:flutter/material.dart';

Color colorForResultId(String resultId) {
  final hue = (resultId.hashCode % 360).abs().toDouble();
  return HSLColor.fromAHSL(1.0, hue, 0.55, 0.72).toColor();
}

String formatResultTime(DateTime t) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(t.hour)}:${two(t.minute)}';
}
