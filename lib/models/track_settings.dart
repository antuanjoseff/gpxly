import 'package:flutter/material.dart';

class TrackSettings {
  final Color color;
  final double width;
  final double maxSpeedThresholdKmh;

  // 👈 Modificat: ara agafa el verd fosc d'AppColors per defecte
  const TrackSettings({
    required this.color,
    this.width = 4,
    this.maxSpeedThresholdKmh = 10,
  });

  TrackSettings copyWith({
    Color? color,
    double? width,
    double? maxSpeedThresholdKmh,
  }) {
    return TrackSettings(
      color: color ?? this.color,
      width: width ?? this.width,
      maxSpeedThresholdKmh: maxSpeedThresholdKmh ?? this.maxSpeedThresholdKmh,
    );
  }
}
