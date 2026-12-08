
import 'package:flutter/material.dart';

class AppLimit {
  AppLimit({
    required this.category,
    required this.icon,
    required this.dailyLimitMin,
    required this.usedMin,
  });

  final String category;
  final IconData icon;
  int dailyLimitMin;
  final int usedMin;

  double get fraction => dailyLimitMin == 0
      ? 0.0
      : (usedMin / dailyLimitMin).clamp(0.0, 1.0).toDouble();

  bool get reached => usedMin >= dailyLimitMin;

  bool get nearly => !reached && usedMin >= dailyLimitMin * 0.8;
}
