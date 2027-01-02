import 'package:flutter/material.dart';

/// Protects screens from extreme narrow viewports (e.g., when browser DevTools
/// shrinks the viewport below 300px) by scaling down a virtual 300px layout.
/// Automatically short-circuits when already nested inside an ancestor [ResponsiveBounds].
class ResponsiveBounds extends StatelessWidget {
  const ResponsiveBounds({
    super.key,
    required this.child,
    this.minWidth = 300,
  });

  final Widget child;
  final double minWidth;

  @override
  Widget build(BuildContext context) {
    final ancestor =
        context.dependOnInheritedWidgetOfExactType<_ResponsiveBoundsScope>();
    if (ancestor != null && ancestor.minWidth >= minWidth) {
      return child;
    }
    return _ResponsiveBoundsScope(
      minWidth: minWidth,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth > 0 && constraints.maxWidth < minWidth) {
            final scale = minWidth / constraints.maxWidth;
            final virtualHeight =
                constraints.maxHeight.isFinite && constraints.maxHeight > 0
                    ? constraints.maxHeight * scale
                    : 800.0;
            final mq = MediaQuery.maybeOf(context);
            final Widget scaledChild = mq != null
                ? MediaQuery(
                    data: mq.copyWith(
                      size: Size(minWidth, virtualHeight),
                      padding: mq.padding * scale,
                      viewPadding: mq.viewPadding * scale,
                      viewInsets: mq.viewInsets * scale,
                    ),
                    child: child,
                  )
                : child;
            return FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: minWidth,
                height: virtualHeight,
                child: scaledChild,
              ),
            );
          }
          return child;
        },
      ),
    );
  }
}

class _ResponsiveBoundsScope extends InheritedWidget {
  const _ResponsiveBoundsScope({
    required this.minWidth,
    required super.child,
  });

  final double minWidth;

  @override
  bool updateShouldNotify(covariant _ResponsiveBoundsScope oldWidget) =>
      oldWidget.minWidth != minWidth;
}
