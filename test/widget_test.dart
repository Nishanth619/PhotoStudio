import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:photo_workflow_app/app.dart';

void main() {
  test('router can be created without navigator key assertion failures', () {
    final rootNavigatorKey = GlobalKey<NavigatorState>();
    final shellNavigatorKey = GlobalKey<NavigatorState>();

    expect(
      () => GoRouter(
        navigatorKey: rootNavigatorKey,
        routes: buildAppRoutes(
          rootNavigatorKey: rootNavigatorKey,
          shellNavigatorKey: shellNavigatorKey,
        ),
      ),
      returnsNormally,
    );
  });
}
