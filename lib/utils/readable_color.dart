import 'dart:ui';

/// [color], moved toward [toward] only as far as it takes to read at
/// [ratio]:1 or better on [background], as WCAG measures contrast; 4.5:1
/// is what body text needs.
Color readableOn(
  Color color,
  Color background, {
  required Color toward,
  double ratio = 4.5,
}) {
  const steps = 20;
  for (var step = 0; step <= steps; step++) {
    final candidate = Color.lerp(color, toward, step / steps) ?? color;
    if (contrastRatio(candidate, background) >= ratio) {
      return candidate;
    }
  }

  return toward;
}

/// The contrast between [first] and [second], from 1:1 to 21:1.
double contrastRatio(Color first, Color second) {
  final firstLuminance = first.computeLuminance();
  final secondLuminance = second.computeLuminance();
  final lighter = switch (firstLuminance > secondLuminance) {
    true => firstLuminance,
    false => secondLuminance,
  };
  final darker = switch (firstLuminance > secondLuminance) {
    true => secondLuminance,
    false => firstLuminance,
  };
  return (lighter + 0.05) / (darker + 0.05);
}
