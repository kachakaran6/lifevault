import 'package:go_router/go_router.dart';

import '../features/contacts/contacts_screen.dart';
import '../features/doctors/doctors_screen.dart';
import '../features/documents/documents_screen.dart';
import '../features/emergency/emergency_screen.dart';
import '../features/home/home_screen.dart';
import '../features/hospitals/hospitals_screen.dart';
import '../features/insurance/insurance_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/people/profile_detail_screen.dart';
import '../features/people/profile_form_screen.dart';
import '../features/people/profiles_screen.dart';
import '../features/search/search_screen.dart';
import '../features/settings/backup_screen.dart';
import '../features/settings/our_apps_screen.dart';
import '../features/settings/settings_screen.dart';

/// Declarative application router (ADR-005).
GoRouter createAppRouter({required bool onboardingCompleted}) {
  return GoRouter(
    initialLocation: onboardingCompleted ? '/home' : '/onboarding',
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => OnboardingScreen(
          replay: state.uri.queryParameters['replay'] == 'true',
        ),
      ),
      GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
      GoRoute(
        path: '/profiles',
        builder: (context, state) => const ProfilesScreen(),
      ),
      GoRoute(
        path: '/profiles/new',
        builder: (context, state) => const ProfileFormScreen(),
      ),
      GoRoute(
        path: '/profiles/:id',
        builder: (context, state) =>
            ProfileDetailScreen(profileId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/profiles/:id/edit',
        builder: (context, state) =>
            ProfileFormScreen(existingProfileId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/documents',
        builder: (context, state) => DocumentsScreen(
          initialPersonId: state.uri.queryParameters['personId'],
        ),
      ),
      GoRoute(
        path: '/contacts',
        builder: (context, state) => const ContactsScreen(),
      ),
      GoRoute(
        path: '/doctors',
        builder: (context, state) => const DoctorsScreen(),
      ),
      GoRoute(
        path: '/hospitals',
        builder: (context, state) => const HospitalsScreen(),
      ),
      GoRoute(
        path: '/insurance',
        builder: (context, state) => InsuranceScreen(
          initialPersonId: state.uri.queryParameters['personId'],
        ),
      ),
      GoRoute(
        path: '/emergency',
        builder: (context, state) => const EmergencyScreen(),
      ),
      GoRoute(
        path: '/emergency/:personId',
        builder: (context, state) =>
            EmergencyScreen(personId: state.pathParameters['personId']),
      ),
      GoRoute(
        path: '/search',
        builder: (context, state) => const SearchScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/backup',
        builder: (context, state) => const BackupScreen(),
      ),
      GoRoute(
        path: '/our-apps',
        builder: (context, state) => const OurAppsScreen(),
      ),
    ],
  );
}
