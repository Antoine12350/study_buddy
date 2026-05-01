import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../pages/admin_dashboard_shell.dart';
import '../../pages/edit_profile_page.dart';
import '../../pages/forgot_password_page.dart';
import '../../pages/login_page.dart';
import '../../pages/main_shell_page.dart';
import '../../pages/onboarding_page.dart';
import '../../pages/planner_page.dart';
import '../../pages/profile_setup_page.dart';
import '../../pages/register_page.dart';
import '../../pages/splash_page.dart';
import '../../pages/timer_page.dart';
import '../../services/app_auth_service.dart';
import '../../services/file_service.dart';
import '../../services/notes_service.dart';
import '../../services/room_service.dart';
import '../../services/task_service.dart';
import '../../services/focus_session_service.dart';
import '../../services/user_profile_service.dart';
import 'app_routes.dart';

String? _lastSignedInEmail;

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.splashPath,
  refreshListenable: Listenable.merge(<Listenable>[
    AppAuthService.instance,
    UserProfileService.instance,
    TaskService.instance,
    FocusSessionService.instance,
    NotesService.instance,
  ]),
  redirect: (BuildContext context, GoRouterState state) async {
    final signedIn = AppAuthService.instance.isSignedIn;
    final currentEmail = AppAuthService.instance.currentUserEmail;

    // Reset services if user has changed or logged out
    if (!signedIn) {
      if (_lastSignedInEmail != null) {
        RoomService.instance.resetForUserChange();
        FileService.instance.resetForUserChange();
        _lastSignedInEmail = null;
      }
    } else if (currentEmail != _lastSignedInEmail) {
      // User has signed in or changed account
      RoomService.instance.resetForUserChange();
      FileService.instance.resetForUserChange();
      _lastSignedInEmail = currentEmail;
    }

    if (signedIn && currentEmail != null) {
      await UserProfileService.instance.ensureProfileLoaded(currentEmail);
      await TaskService.instance.ensureTasksLoaded(currentEmail);
      await FocusSessionService.instance.ensureSessionsLoaded(currentEmail);
      await NotesService.instance.ensureLibraryLoaded(currentEmail);
    }

    final hasProfile =
        currentEmail != null &&
        UserProfileService.instance.hasProfile(currentEmail);
    final atLogin = state.matchedLocation == AppRoutes.loginPath;
    final atRegister = state.matchedLocation == AppRoutes.registerPath;
    final atSplash = state.matchedLocation == AppRoutes.splashPath;
    final atOnboarding = state.matchedLocation == AppRoutes.onboardingPath;
    final atForgotPassword =
        state.matchedLocation == AppRoutes.forgotPasswordPath;
    final atProfileSetup = state.matchedLocation == AppRoutes.profileSetupPath;
    final atEditProfile = state.matchedLocation == AppRoutes.editProfilePath;
    final atPlanner = state.matchedLocation == AppRoutes.plannerPath;
    final atTimer = state.matchedLocation == AppRoutes.timerPath;
    final atAdminDashboard =
        state.matchedLocation == AppRoutes.adminDashboardPath;
    final isAdmin = AppAuthService.instance.isAdmin;
    final atAuthScreen =
        atLogin || atRegister || atOnboarding || atSplash || atForgotPassword;
    final atDashboard = state.matchedLocation == AppRoutes.dashboardPath;

    if (!signedIn &&
        (atDashboard ||
            atProfileSetup ||
            atEditProfile ||
            atPlanner ||
            atTimer ||
            atAdminDashboard)) {
      return AppRoutes.loginPath;
    }

    // Prevent non-admin users from accessing admin dashboard
    if (signedIn && atAdminDashboard && !isAdmin) {
      return AppRoutes.dashboardPath;
    }

    // Redirect admin users to admin dashboard after login
    if (signedIn && isAdmin && !atAuthScreen && hasProfile && atDashboard) {
      return AppRoutes.adminDashboardPath;
    }

    if (signedIn && !atAuthScreen && !hasProfile && !atProfileSetup) {
      return AppRoutes.profileSetupPath;
    }

    if (signedIn && !atAuthScreen && hasProfile && atProfileSetup) {
      return AppRoutes.dashboardPath;
    }

    return null;
  },
  routes: <RouteBase>[
    GoRoute(
      name: AppRoutes.splashName,
      path: AppRoutes.splashPath,
      builder: (BuildContext context, GoRouterState state) {
        return const SplashPage();
      },
    ),
    GoRoute(
      name: AppRoutes.onboardingName,
      path: AppRoutes.onboardingPath,
      builder: (BuildContext context, GoRouterState state) {
        return const OnboardingPage();
      },
    ),
    GoRoute(
      name: AppRoutes.loginName,
      path: AppRoutes.loginPath,
      builder: (BuildContext context, GoRouterState state) {
        return const LoginPage();
      },
    ),
    GoRoute(
      name: AppRoutes.registerName,
      path: AppRoutes.registerPath,
      builder: (BuildContext context, GoRouterState state) {
        return const RegisterPage();
      },
    ),
    GoRoute(
      name: AppRoutes.forgotPasswordName,
      path: AppRoutes.forgotPasswordPath,
      builder: (BuildContext context, GoRouterState state) {
        return const ForgotPasswordPage();
      },
    ),
    GoRoute(
      name: AppRoutes.profileSetupName,
      path: AppRoutes.profileSetupPath,
      builder: (BuildContext context, GoRouterState state) {
        final initialName = state.uri.queryParameters['name'];
        return ProfileSetupPage(initialName: initialName);
      },
    ),
    GoRoute(
      name: AppRoutes.editProfileName,
      path: AppRoutes.editProfilePath,
      builder: (BuildContext context, GoRouterState state) {
        final email = AppAuthService.instance.currentUserEmail;
        final profile = email != null
            ? UserProfileService.instance.getProfile(email)
            : null;

        return EditProfilePage(
          initialName: profile?.name,
          initialSchool: profile?.school,
          initialSubjects: profile?.subjects,
        );
      },
    ),
    GoRoute(
      name: AppRoutes.plannerName,
      path: AppRoutes.plannerPath,
      builder: (BuildContext context, GoRouterState state) {
        return const PlannerPage();
      },
    ),
    GoRoute(
      name: AppRoutes.timerName,
      path: AppRoutes.timerPath,
      builder: (BuildContext context, GoRouterState state) {
        return const TimerPage();
      },
    ),
    GoRoute(
      name: AppRoutes.dashboardName,
      path: AppRoutes.dashboardPath,
      builder: (BuildContext context, GoRouterState state) {
        final signedInEmail = AppAuthService.instance.currentUserEmail;
        final email = state.uri.queryParameters['email'] ?? signedInEmail ?? '';

        if (email.isEmpty) {
          return const LoginPage();
        }

        final resolvedEmail =
            (signedInEmail != null && signedInEmail.isNotEmpty)
            ? signedInEmail
            : email;

        return MainShellPage(userEmail: resolvedEmail);
      },
    ),
    GoRoute(
      name: AppRoutes.adminDashboardName,
      path: AppRoutes.adminDashboardPath,
      builder: (BuildContext context, GoRouterState state) {
        final signedInEmail = AppAuthService.instance.currentUserEmail;

        if (signedInEmail == null || !AppAuthService.instance.isAdmin) {
          return const LoginPage();
        }

        return AdminDashboardShell(userEmail: signedInEmail);
      },
    ),
  ],
);
