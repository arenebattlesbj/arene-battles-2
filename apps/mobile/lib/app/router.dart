import 'package:go_router/go_router.dart';

import '../features/duels/presentation/duels_page.dart';
import '../features/duels/presentation/duel_card.dart';
import '../features/home/presentation/home_page.dart';
import '../features/live/presentation/live_page.dart';
import '../features/seasons/presentation/seasons_page.dart';
import '../features/auth/presentation/launch_screen.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/signup_screen.dart';
import '../features/profile/presentation/profile_page.dart';
import '../features/profile/presentation/creator_profile_page.dart';
import '../features/shop/shop.dart';
import '../features/notifications/presentation/notifications_page.dart';
import '../features/settings/presentation/settings_pages.dart';
import '../features/settings/presentation/security_pages.dart';
import '../features/verdict/presentation/ceremony_page.dart';
import '../features/verdict/presentation/verdict_hour_page.dart';
import '../features/verdict/presentation/decisive_voice_page.dart';
import 'app_shell.dart';

GoRouter createAreneRouter({String initialLocation = '/lancement'}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/lancement',
        builder: (context, state) => const LaunchScreen(),
      ),
      GoRoute(
        path: '/connexion',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/inscription',
        builder: (context, state) => const SignupScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AreneShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/accueil',
                builder: (context, state) => const HomePage(),
              ),
              GoRoute(
                path: '/verdict',
                builder: (context, state) => const VerdictHourPage(),
              ),
              GoRoute(
                path: '/voix-decisive/:duelId',
                builder: (context, state) =>
                    DecisiveVoicePage(duelId: state.pathParameters['duelId']!),
              ),
              GoRoute(
                path: '/notifications',
                builder: (context, state) => const NotificationsPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/saison',
                builder: (context, state) => const SeasonPage(),
              ),
              GoRoute(
                path: '/classement',
                builder: (context, state) => const RankingPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/duels',
                builder: (context, state) => const DuelsPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profil',
                builder: (context, state) => const ProfilePage(),
              ),
              GoRoute(
                path: '/portefeuille',
                builder: (context, state) => const WalletPage(),
              ),
              GoRoute(
                path: '/boutique',
                builder: (context, state) => const ShopPage(),
              ),
              GoRoute(
                path: '/abonnes',
                builder: (context, state) => const FollowersPage(),
              ),
              GoRoute(
                path: '/parametres',
                builder: (context, state) => const SettingsPage(),
              ),
              GoRoute(
                path: '/securite',
                builder: (context, state) => AccountSecurityPage(
                  hasPassword: state.extra is bool
                      ? state.extra! as bool
                      : true,
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/direct/:id',
        builder: (context, state) =>
            LivePage(battleId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/duel/:id',
        builder: (context, state) =>
            DuelPage(duelId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/generique/:saison',
        builder: (context, state) =>
            SeasonCreditsPage(seasonId: state.pathParameters['saison']!),
      ),
      GoRoute(
        path: '/createur/:id',
        builder: (context, state) =>
            CreatorProfilePage(creatorId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/verification-createur',
        builder: (context, state) => CreatorVerificationPage(
          initialStatus: state.extra is CreatorVerificationStatus
              ? state.extra! as CreatorVerificationStatus
              : CreatorVerificationStatus.notRequested,
          refusalReason: state.uri.queryParameters['reason'],
        ),
      ),
      GoRoute(
        path: '/ceremonie/:duelId',
        builder: (context, state) =>
            CeremonyPage(duelId: state.pathParameters['duelId']!),
      ),
    ],
  );
}
