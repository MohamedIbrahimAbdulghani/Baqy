import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../utils/arabic_date_helper.dart';
import '../../features/debts/domain/models/debt_item.dart';
import '../../features/debts/presentation/screens/add_debt_screen.dart';
import '../../features/debts/presentation/screens/debt_details_screen.dart';
import '../../features/gamaeya/domain/models/gamaeya_item.dart';
import '../../features/gamaeya/presentation/screens/add_gamaeya_screen.dart';
import '../../features/gamaeya/presentation/screens/gamaeya_details_screen.dart';
import '../../features/gamaeya/presentation/screens/gamaeya_list_screen.dart';
import '../../features/expenses/domain/models/category_details_args.dart';
import '../../features/expenses/domain/models/category_item.dart';
import '../../features/expenses/presentation/screens/add_expense_screen.dart';
import '../../features/expenses/presentation/screens/category_details_screen.dart';
import '../../features/expenses/presentation/screens/category_form_screen.dart';
import '../../features/expenses/presentation/screens/month_details_screen.dart';
import '../../features/goals/domain/models/goal_item.dart';
import '../../features/goals/presentation/screens/add_goal_screen.dart';
import '../../features/goals/presentation/screens/goal_details_screen.dart';
import '../../features/reminders/domain/models/reminder_item.dart';
import '../../features/reminders/presentation/screens/add_reminder_screen.dart';
import '../../features/expected_income/domain/models/expected_income_plan.dart';
import '../../features/expected_income/presentation/screens/add_expected_income_screen.dart';
import '../../features/expected_income/presentation/screens/expected_income_parts_screen.dart';
import '../../features/settings/presentation/screens/about_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../../features/shell/presentation/screens/main_shell_screen.dart';
import '../../features/splash/presentation/screens/splash_screen.dart';
import '../../features/auth/presentation/screens/sign_in_screen.dart';
import '../../features/auth/presentation/widgets/account_status_dialog.dart';
import '../../features/auth/presentation/widgets/key_recovery_dialog.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

/// Global security flag: when true or dialog is showing, router guards will NOT force-redirect to /sign-in,
/// ensuring the user can clearly see and read the popup dialog and its details.
bool isAccountSuspended = false;

/// Set to true during an active account security check to prevent race-condition redirects.
bool isCheckingAccountSecurity = false;

/// Set to true when user intentionally signs out to avoid false-positive security checks.
bool isSigningOut = false;

/// Set to true while user is actively signing in and initializing their database
bool isSigningIn = false;

/// Listenable that notifies GoRouter whenever auth state changes
class AppAuthNotifier extends ChangeNotifier {
  StreamSubscription? _sub;

  AppAuthNotifier() {
    _init();
  }

  void _init() {
    try {
      if (_sub == null && Firebase.apps.isNotEmpty) {
        _sub = FirebaseAuth.instance.authStateChanges().listen((_) {
          notifyListeners();
        });
      }
    } catch (_) {}
  }

  void attachAuthListener() {
    _init();
  }

  void notifyAuthChanged() {
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

final AppAuthNotifier appAuthNotifier = AppAuthNotifier();

/// Optional hook to override auth check in widget / unit tests
bool Function()? authCheckOverride;

/// Strict global verification: checks if an authenticated user session is active
bool isUserAuthenticated() {
  if (authCheckOverride != null) {
    return authCheckOverride!();
  }
  try {
    // Fail closed: if Firebase is not initialized, no user can be authenticated
    if (Firebase.apps.isEmpty) {
      return false;
    }
    final user = FirebaseAuth.instance.currentUser;
    return user != null;
  } catch (_) {
    return false;
  }
}

/// Transition styles for custom smooth page animations
enum PageTransitionStyle {
  slideHorizontal,
  slideUp,
  fade,
}

/// Helper that builds silky smooth, unified page transitions across GoRouter routes
CustomTransitionPage<T> buildSmoothPage<T>({
  required LocalKey key,
  required Widget child,
  PageTransitionStyle style = PageTransitionStyle.slideHorizontal,
}) {
  return CustomTransitionPage<T>(
    key: key,
    child: child,
    transitionDuration: const Duration(milliseconds: 300),
    reverseTransitionDuration: const Duration(milliseconds: 270),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (style == PageTransitionStyle.fade) {
        return FadeTransition(
          opacity: CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          ),
          child: child,
        );
      }

      if (style == PageTransitionStyle.slideUp) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.0, 0.08),
            end: Offset.zero,
          ).animate(curved),
          child: FadeTransition(
            opacity: Tween<double>(begin: 0.0, end: 1.0).animate(curved),
            child: child,
          ),
        );
      }

      // Default: smooth horizontal slide + fade (respecting RTL layout)
      final isRtl = Directionality.of(context) == TextDirection.rtl;
      final double beginX = isRtl ? -0.12 : 0.12;
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );

      return SlideTransition(
        position: Tween<Offset>(
          begin: Offset(beginX, 0.0),
          end: Offset.zero,
        ).animate(curved),
        child: FadeTransition(
          opacity: Tween<double>(begin: 0.0, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

final GoRouter appRouter = GoRouter(
  navigatorKey: rootNavigatorKey,
  initialLocation: '/',
  refreshListenable: appAuthNotifier,
  redirect: (BuildContext context, GoRouterState state) {
    // If the account is suspended/disabled or the status dialog is active or security is being verified,
    // or if the user is in the middle of signing in, DO NOT redirect away automatically!
    if (isAccountSuspended ||
        AccountStatusDialog.isShowing ||
        KeyRecoveryDialog.isShowing ||
        isCheckingAccountSecurity ||
        isSigningIn) {
      return null;
    }

    final authenticated = isUserAuthenticated();
    final location = state.matchedLocation;

    // The splash screen handles initial app boot, branding, and status verification
    if (location == '/') {
      return null;
    }

    final isSignIn = location == '/sign-in';

    // STRICT AUTH GUARD: An unauthenticated user CANNOT access any internal screen!
    if (!authenticated) {
      return isSignIn ? null : '/sign-in';
    }

    // Authenticated users should not revisit sign-in
    if (isSignIn) {
      return '/main';
    }

    return null;
  },
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: '/sign-in',
      pageBuilder: (context, state) => buildSmoothPage(
        key: state.pageKey,
        style: PageTransitionStyle.fade,
        child: const SignInScreen(),
      ),
    ),
    GoRoute(
      path: '/settings',
      pageBuilder: (context, state) => buildSmoothPage(
        key: state.pageKey,
        style: PageTransitionStyle.slideHorizontal,
        child: const SettingsScreen(),
      ),
    ),
    GoRoute(
      path: '/main',
      pageBuilder: (context, state) => buildSmoothPage(
        key: state.pageKey,
        style: PageTransitionStyle.fade,
        child: const MainShellScreen(),
      ),
    ),
    GoRoute(
      path: '/month-details',
      pageBuilder: (context, state) {
        final extra = state.extra;
        String? yearMonth;
        if (extra is String) {
          if (extra.contains('-')) {
            yearMonth = extra;
          } else {
            yearMonth = ArabicDateHelper.tryParseDisplayToYearMonth(extra);
          }
        }
        return buildSmoothPage(
          key: state.pageKey,
          style: PageTransitionStyle.slideHorizontal,
          child: MonthDetailsScreen(initialYearMonth: yearMonth),
        );
      },
    ),
    GoRoute(
      path: '/category-details',
      pageBuilder: (context, state) {
        final args = state.extra as CategoryDetailsArgs;
        return buildSmoothPage(
          key: state.pageKey,
          style: PageTransitionStyle.slideHorizontal,
          child: CategoryDetailsScreen(args: args),
        );
      },
    ),
    GoRoute(
      path: '/add-expense',
      pageBuilder: (context, state) => buildSmoothPage(
        key: state.pageKey,
        style: PageTransitionStyle.slideUp,
        child: const AddExpenseScreen(),
      ),
    ),
    GoRoute(
      path: '/category-form',
      pageBuilder: (context, state) {
        final category = state.extra as CategoryItem?;
        return buildSmoothPage(
          key: state.pageKey,
          style: PageTransitionStyle.slideUp,
          child: CategoryFormScreen(categoryToEdit: category),
        );
      },
    ),
    GoRoute(
      path: '/add-goal',
      pageBuilder: (context, state) {
        final goalToEdit = state.extra as GoalItem?;
        return buildSmoothPage(
          key: state.pageKey,
          style: PageTransitionStyle.slideUp,
          child: AddGoalScreen(goalToEdit: goalToEdit),
        );
      },
    ),
    GoRoute(
      path: '/goal-details',
      pageBuilder: (context, state) {
        final goalId = state.extra as int;
        return buildSmoothPage(
          key: state.pageKey,
          style: PageTransitionStyle.slideHorizontal,
          child: GoalDetailsScreen(goalId: goalId),
        );
      },
    ),
    GoRoute(
      path: '/add-reminder',
      pageBuilder: (context, state) {
        final reminderToEdit = state.extra as ReminderItem?;
        return buildSmoothPage(
          key: state.pageKey,
          style: PageTransitionStyle.slideUp,
          child: AddReminderScreen(reminderToEdit: reminderToEdit),
        );
      },
    ),
    GoRoute(
      path: '/add-expected-income',
      pageBuilder: (context, state) {
        final planToEdit = state.extra as ExpectedIncomePlan?;
        return buildSmoothPage(
          key: state.pageKey,
          style: PageTransitionStyle.slideUp,
          child: AddExpectedIncomeScreen(planToEdit: planToEdit),
        );
      },
    ),
    GoRoute(
      path: '/expected-income-parts',
      pageBuilder: (context, state) {
        final args = state.extra as ExpectedIncomePartsArgs;
        return buildSmoothPage(
          key: state.pageKey,
          style: PageTransitionStyle.slideHorizontal,
          child: ExpectedIncomePartsScreen(args: args),
        );
      },
    ),
    GoRoute(
      path: '/add-debt',
      pageBuilder: (context, state) {
        final extra = state.extra;
        Widget screen;
        if (extra is DebtItem) {
          screen = AddDebtScreen(debtToEdit: extra);
        } else if (extra is String) {
          screen = AddDebtScreen(initialDirection: extra);
        } else {
          screen = const AddDebtScreen();
        }
        return buildSmoothPage(
          key: state.pageKey,
          style: PageTransitionStyle.slideUp,
          child: screen,
        );
      },
    ),
    GoRoute(
      path: '/debt-details',
      pageBuilder: (context, state) {
        final debtId = state.extra as int;
        return buildSmoothPage(
          key: state.pageKey,
          style: PageTransitionStyle.slideHorizontal,
          child: DebtDetailsScreen(debtId: debtId),
        );
      },
    ),
    GoRoute(
      path: '/gamaeyas',
      pageBuilder: (context, state) => buildSmoothPage(
        key: state.pageKey,
        style: PageTransitionStyle.slideHorizontal,
        child: const GamaeyaListScreen(),
      ),
    ),
    GoRoute(
      path: '/add-gamaeya',
      pageBuilder: (context, state) {
        final gamaeyaToEdit = state.extra as GamaeyaItem?;
        return buildSmoothPage(
          key: state.pageKey,
          style: PageTransitionStyle.slideUp,
          child: AddGamaeyaScreen(gamaeyaToEdit: gamaeyaToEdit),
        );
      },
    ),
    GoRoute(
      path: '/gamaeya-details',
      pageBuilder: (context, state) {
        final gamaeyaId = state.extra as int;
        return buildSmoothPage(
          key: state.pageKey,
          style: PageTransitionStyle.slideHorizontal,
          child: GamaeyaDetailsScreen(gamaeyaId: gamaeyaId),
        );
      },
    ),
    GoRoute(
      path: '/about',
      pageBuilder: (context, state) => buildSmoothPage(
        key: state.pageKey,
        style: PageTransitionStyle.slideHorizontal,
        child: const AboutScreen(),
      ),
    ),
  ],
);
