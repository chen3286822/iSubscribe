import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Centers page content on ultra-wide PC screens so single-column forms,
/// settings, and multi-column Bento grids stay visually balanced.
class ResponsivePageBody extends StatelessWidget {
  const ResponsivePageBody({
    super.key,
    required this.child,
    this.maxWidth = 1360,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// Automatically adapts between 1 column (mobile) and 2-3 equal-width columns
/// (tablet/PC) while preserving intrinsic card height and padding incomplete rows.
class ResponsiveCardGrid extends StatelessWidget {
  const ResponsiveCardGrid({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.minCardWidth = 360,
    this.maxColumns = 3,
    this.spacing = 12,
    this.runSpacing = 12,
    this.padding = EdgeInsets.zero,
    this.scrollable = false,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final double minCardWidth;
  final int maxColumns;
  final double spacing;
  final double runSpacing;
  final EdgeInsetsGeometry padding;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final resolvedPadding = padding.resolve(Directionality.of(context));
        final availableWidth = math.max(
          0.0,
          constraints.maxWidth - resolvedPadding.left - resolvedPadding.right,
        );
        final columns = availableWidth <= 0
            ? 1
            : ((availableWidth + spacing) / (minCardWidth + spacing))
                .floor()
                .clamp(1, maxColumns);

        if (columns == 1) {
          if (scrollable) {
            return ListView.separated(
              padding: padding,
              itemCount: itemCount,
              separatorBuilder: (_, _) => SizedBox(height: runSpacing),
              itemBuilder: itemBuilder,
            );
          }
          return Padding(
            padding: padding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < itemCount; i++) ...[
                  if (i > 0) SizedBox(height: runSpacing),
                  itemBuilder(context, i),
                ],
              ],
            ),
          );
        }

        final rowCount = (itemCount / columns).ceil();
        Widget buildRow(BuildContext ctx, int rowIndex) {
          final start = rowIndex * columns;
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var col = 0; col < columns; col++) ...[
                  if (col > 0) SizedBox(width: spacing),
                  if (start + col < itemCount)
                    Expanded(child: itemBuilder(ctx, start + col))
                  else
                    const Expanded(child: SizedBox.shrink()),
                ],
              ],
            ),
          );
        }

        if (scrollable) {
          return ListView.separated(
            padding: padding,
            itemCount: rowCount,
            separatorBuilder: (_, _) => SizedBox(height: runSpacing),
            itemBuilder: buildRow,
          );
        }

        return Padding(
          padding: padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var r = 0; r < rowCount; r++) ...[
                if (r > 0) SizedBox(height: runSpacing),
                buildRow(context, r),
              ],
            ],
          ),
        );
      },
    );
  }
}
