import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:shared_ui/shared_ui.dart';

void main() {
  test('AppLimit calculates usage correctly', () {
    final limit = AppLimit(
      category: 'Games',
      icon: Icons.games,
      dailyLimitMin: 120,
      usedMin: 60,
    );

    expect(limit.fraction, 0.5);
    expect(limit.reached, false);
    expect(limit.nearly, false);
  });

  test('AppLimit detects when the limit is reached', () {
    final limit = AppLimit(
      category: 'Games',
      icon: Icons.games,
      dailyLimitMin: 120,
      usedMin: 120,
    );

    expect(limit.reached, true);
    expect(limit.fraction, 1.0);
  });
}
