import 'package:go_router/go_router.dart';

import 'pages/admin_page.dart';

final List<RouteBase> adminRoutes = [
  GoRoute(
    path: '/admin',
    builder: (_, __) => const AdminPage(),
  ),
];
