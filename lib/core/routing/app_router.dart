import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/activities/presentation/activity_list_screen.dart';
import '../../features/activities/presentation/manual_run_entry_screen.dart';
import '../../features/activities/presentation/strava_connect_screen.dart';
import '../../features/home/presentation/home_shell.dart';
import '../../features/home/presentation/today_screen.dart';
import '../../features/nutrition/presentation/add_food_screen.dart';
import '../../features/nutrition/presentation/barcode_scan_screen.dart';
import '../../features/nutrition/presentation/diary_screen.dart';
import '../../features/progress/presentation/body_metric_entry_screen.dart';
import '../../features/progress/presentation/progress_screen.dart';
import '../../features/workouts/presentation/active_session_screen.dart';
import '../../features/workouts/presentation/exercise_library_screen.dart';
import '../../features/workouts/presentation/plan_editor_screen.dart';
import '../../features/workouts/presentation/session_history_screen.dart';
import '../../features/workouts/presentation/workouts_home_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/today',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            HomeShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/today',
                builder: (context, state) => const TodayScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/nutrition',
                builder: (context, state) => const DiaryScreen(),
                routes: [
                  GoRoute(
                    path: 'scan',
                    builder: (context, state) => BarcodeScanScreen(
                      dayKey: state.uri.queryParameters['day'],
                    ),
                  ),
                  GoRoute(
                    path: 'add',
                    builder: (context, state) => AddFoodScreen(
                      barcode: state.uri.queryParameters['barcode'],
                      dayKey: state.uri.queryParameters['day'],
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/workouts',
                builder: (context, state) => const WorkoutsHomeScreen(),
                routes: [
                  GoRoute(
                    path: 'exercises',
                    builder: (context, state) => const ExerciseLibraryScreen(),
                  ),
                  GoRoute(
                    path: 'history',
                    builder: (context, state) => const SessionHistoryScreen(),
                  ),
                  GoRoute(
                    path: 'plan/:id',
                    builder: (context, state) =>
                        PlanEditorScreen(planId: state.pathParameters['id']!),
                  ),
                  GoRoute(
                    path: 'session/:id',
                    builder: (context, state) => ActiveSessionScreen(
                      sessionId: state.pathParameters['id']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/activities',
                builder: (context, state) => const ActivityListScreen(),
                routes: [
                  GoRoute(
                    path: 'add',
                    builder: (context, state) => const ManualRunEntryScreen(),
                  ),
                  GoRoute(
                    path: 'strava',
                    builder: (context, state) => const StravaConnectScreen(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/progress',
                builder: (context, state) => const ProgressScreen(),
                routes: [
                  GoRoute(
                    path: 'add',
                    builder: (context, state) => const BodyMetricEntryScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
