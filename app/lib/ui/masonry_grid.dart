import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// One placed tile inside an [CloudFilesMasonryLayout]. [index] is the original
/// item index in the source list; cells are stored sorted by scroll offset.
class CloudFilesMasonryCell {
  const CloudFilesMasonryCell({
    required this.index,
    required this.crossAxisOffset,
    required this.scrollOffset,
    required this.width,
    required this.height,
  });

  final int index;
  final double crossAxisOffset;
  final double scrollOffset;
  final double width;
  final double height;

  double get bottom => scrollOffset + height;
}

/// Pure geometry for a natural-aspect masonry grid. Tiles keep the column
/// width and take their own height, and each next tile lands in the shortest
/// column so no blank bands appear under shorter tiles.
class CloudFilesMasonryLayout {
  CloudFilesMasonryLayout._(this.cells, this.extent)
      : _prefixMaxBottom = _buildPrefixMaxBottom(cells);

  factory CloudFilesMasonryLayout.compute({
    required int itemCount,
    required int columns,
    required double width,
    required double spacing,
    required double Function(int index) aspectRatioAt,
  }) {
    if (itemCount <= 0 || columns <= 0 || width <= 0) {
      return CloudFilesMasonryLayout._(const <CloudFilesMasonryCell>[], 0);
    }
    final columnWidth = math.max(
      1.0,
      (width - spacing * (columns - 1)) / columns,
    );
    final heights = List<double>.filled(columns, 0);
    final cells = <CloudFilesMasonryCell>[];
    for (var i = 0; i < itemCount; i++) {
      var column = 0;
      for (var candidate = 1; candidate < columns; candidate++) {
        if (heights[candidate] < heights[column] - 0.001) {
          column = candidate;
        }
      }
      final rawAspect = aspectRatioAt(i);
      final aspect = rawAspect.isFinite && rawAspect > 0
          ? rawAspect.clamp(0.5, 2.0).toDouble()
          : 1.0;
      final height = columnWidth / aspect;
      final y = heights[column];
      cells.add(
        CloudFilesMasonryCell(
          index: i,
          crossAxisOffset: column * (columnWidth + spacing),
          scrollOffset: y,
          width: columnWidth,
          height: height,
        ),
      );
      heights[column] = y + height + spacing;
    }
    cells.sort((a, b) {
      final byY = a.scrollOffset.compareTo(b.scrollOffset);
      if (byY != 0) return byY;
      return a.crossAxisOffset.compareTo(b.crossAxisOffset);
    });
    final bottom = cells.fold<double>(
      0,
      (maxBottom, cell) => math.max(maxBottom, cell.bottom),
    );
    return CloudFilesMasonryLayout._(List.unmodifiable(cells), bottom);
  }

  final List<CloudFilesMasonryCell> cells;
  final double extent;
  final List<double> _prefixMaxBottom;

  static List<double> _buildPrefixMaxBottom(List<CloudFilesMasonryCell> cells) {
    var maxBottom = 0.0;
    return [
      for (final cell in cells) maxBottom = math.max(maxBottom, cell.bottom),
    ];
  }
}

/// Sliver grid that lays out tiles with [CloudFilesMasonryLayout] while keeping
/// child construction lazy.
class CloudFilesMasonrySliver extends StatelessWidget {
  const CloudFilesMasonrySliver({
    super.key,
    required this.layout,
    required this.itemBuilder,
  });

  final CloudFilesMasonryLayout layout;
  final Widget Function(BuildContext context, int index) itemBuilder;

  @override
  Widget build(BuildContext context) {
    if (layout.cells.isEmpty) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }
    return SliverGrid(
      gridDelegate: _CloudFilesMasonryDelegate(layout),
      delegate: SliverChildBuilderDelegate(
        (context, sortedIndex) =>
            itemBuilder(context, layout.cells[sortedIndex].index),
        childCount: layout.cells.length,
      ),
    );
  }
}

class _CloudFilesMasonryDelegate extends SliverGridDelegate {
  const _CloudFilesMasonryDelegate(this.layout);

  final CloudFilesMasonryLayout layout;

  @override
  SliverGridLayout getLayout(SliverConstraints constraints) =>
      _CloudFilesMasonryGridLayout(layout);

  @override
  bool shouldRelayout(covariant _CloudFilesMasonryDelegate oldDelegate) =>
      oldDelegate.layout != layout;
}

class _CloudFilesMasonryGridLayout extends SliverGridLayout {
  const _CloudFilesMasonryGridLayout(this.layout);

  final CloudFilesMasonryLayout layout;

  @override
  int getMinChildIndexForScrollOffset(double scrollOffset) {
    final bottoms = layout._prefixMaxBottom;
    var low = 0;
    var high = bottoms.length;
    while (low < high) {
      final mid = (low + high) >> 1;
      if (bottoms[mid] > scrollOffset) {
        high = mid;
      } else {
        low = mid + 1;
      }
    }
    return low;
  }

  @override
  int getMaxChildIndexForScrollOffset(double scrollOffset) {
    final cells = layout.cells;
    var low = 0;
    var high = cells.length;
    while (low < high) {
      final mid = (low + high) >> 1;
      if (cells[mid].scrollOffset <= scrollOffset) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    return low - 1;
  }

  @override
  SliverGridGeometry getGeometryForChildIndex(int index) {
    final cells = layout.cells;
    if (index < 0 || index >= cells.length) {
      return SliverGridGeometry(
        scrollOffset: layout.extent,
        crossAxisOffset: 0,
        mainAxisExtent: 0,
        crossAxisExtent: 0,
      );
    }
    final cell = cells[index];
    return SliverGridGeometry(
      scrollOffset: cell.scrollOffset,
      crossAxisOffset: cell.crossAxisOffset,
      mainAxisExtent: cell.height,
      crossAxisExtent: cell.width,
    );
  }

  @override
  double computeMaxScrollOffset(int childCount) => layout.extent;
}
