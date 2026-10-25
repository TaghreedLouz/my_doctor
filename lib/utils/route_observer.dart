import 'package:flutter/widgets.dart';

/// Shared observer used by screens that run polling while actually visible.
final RouteObserver<PageRoute<dynamic>> doriRouteObserver =
    RouteObserver<PageRoute<dynamic>>();
