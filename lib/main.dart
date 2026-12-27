import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'data/repo.dart';
import 'domain/rules.dart';
import 'firebase_options.dart';
import 'session.dart';
import 'ui/parcel_ticket.dart';
import 'ui/screens.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform);
  final session = Session(await Repo.open());
  await session.restore();
  final router = GoRouter(
    initialLocation: '/login',
    refreshListenable: session,
    redirect: (_, state) => redirectFor(session.role, state.uri.path),
    routes: [
      GoRoute(path: '/login',
          builder: (context, state) => const AuthScreen(register: false)),
      GoRoute(path: '/register',
          builder: (context, state) => const AuthScreen(register: true)),
      for (final home in ['/home', '/admin'])
        GoRoute(path: home, builder: (context, state) => const ListScreen(), routes: [
          GoRoute(path: 'p/:id',
              builder: (_, s) => DetailScreen(s.pathParameters['id']!)),
        ]),
    ],
  );
  runApp(ChangeNotifierProvider.value(
    value: session,
    child: MaterialApp.router(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: ink, scaffoldBackgroundColor: mist),
      routerConfig: router,
    ),
  ));
}
