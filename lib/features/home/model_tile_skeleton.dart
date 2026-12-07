import 'package:flutter/material.dart';

/// A placeholder tile for a model that has not been read yet.
///
/// The catalogue is refreshed when the app opens, and a blank screen during
/// that read says nothing about how many rows are coming. A few grey tiles
/// say "the list is here, it is loading".
///
/// The placeholder does not animate on purpose: an animation that stops the
/// instant the data arrives is fine, but one that is still running when the
/// provider never resolves would look like a frozen screen. A still tile is
/// honest in both directions.
class ModelTileSkeleton extends StatelessWidget {
  const ModelTileSkeleton({super.key});

  /// How many placeholders fill a phone screen before scrolling.
  static const int visibleCount = 6;

  @override
  Widget build(BuildContext context) {
    return const Card(
      margin: EdgeInsets.symmetric(vertical: 4),
      child: Padding(
        padding: EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Bar(widthFactor: 0.62),
                  SizedBox(height: 8),
                  _Bar(widthFactor: 0.34, height: 12),
                  SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _Bar(width: 64, height: 18),
                      _Bar(width: 52, height: 18),
                      _Bar(width: 72, height: 18),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(width: 12),
            _Bar(width: 28, height: 28),
          ],
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    this.widthFactor = 1,
    this.height = 22,
    this.width,
  });

  /// The share of the available width this bar takes.
  final double widthFactor;

  /// The bar height in logical pixels.
  final double height;

  /// A fixed width, when the bar is not sized by its parent.
  final double? width;

  @override
  Widget build(BuildContext context) {
    final bar = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(6),
      ),
    );
    if (width != null) return bar;
    return FractionallySizedBox(
      alignment: AlignmentDirectional.centerStart,
      widthFactor: widthFactor.clamp(0.0, 1.0),
      child: bar,
    );
  }
}
