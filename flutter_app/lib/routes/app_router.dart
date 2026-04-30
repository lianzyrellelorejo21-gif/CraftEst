import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/presentation/pages/login_page.dart';
import '../features/admin/presentation/pages/admin_custom_bouquets_page.dart';
import '../features/admin/presentation/pages/admin_customers_page.dart';
import '../features/admin/presentation/pages/admin_overview_page.dart';
import '../features/admin/presentation/pages/admin_inventory_page.dart';
import '../features/admin/presentation/pages/admin_analytics_page.dart';
import '../features/admin/presentation/pages/admin_reports_page.dart';
import '../features/admin/presentation/pages/admin_orders_page.dart';
import '../features/admin/presentation/pages/admin_promotions_page.dart';
import '../features/admin/presentation/pages/admin_settings_page.dart';
import '../features/auth/presentation/pages/register_page.dart';
import '../features/cart/presentation/pages/cart_page.dart';
import '../features/checkout/presentation/pages/checkout_page.dart';
import '../features/orders/presentation/pages/order_detail_page.dart';
import '../features/orders/presentation/pages/order_tracking_page.dart';
import '../features/orders/presentation/pages/orders_page.dart';
import '../features/products/presentation/pages/home_page.dart';
import '../features/products/presentation/pages/product_detail_page.dart';
import '../features/products/presentation/pages/product_list_page.dart';
import '../features/products/presentation/pages/search_page.dart';
import '../features/custom_bouquet/presentation/pages/bouquet_builder_page.dart';
import '../features/custom_bouquet/presentation/pages/flower_selection_page.dart';
import '../features/custom_bouquet/presentation/pages/bouquet_preview_page.dart';
import '../features/custom_bouquet/presentation/pages/saved_bouquets_page.dart';
import '../features/user_profile/presentation/pages/addresses_page.dart';
import '../features/user_profile/presentation/pages/edit_profile_page.dart';
import '../features/user_profile/presentation/pages/profile_page.dart';
import '../features/user_profile/presentation/pages/seller_overview_page.dart';
import '../features/user_profile/presentation/pages/settings_page.dart';
import '../features/auth/presentation/providers/auth_provider.dart';
import '../shared/widgets/custom_bottom_nav.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
final _shellNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'shell');
final _adminShellNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'admin-shell',
);

final appRouterProvider = Provider<GoRouter>((ref) {
  final session = ref.watch(sessionProvider);
  final role = (ref.watch(userRoleProvider) ?? 'customer').toLowerCase();

  bool isCustomerPath(String location) =>
      location == '/' ||
      location.startsWith('/cart') ||
      location.startsWith('/orders') ||
      location.startsWith('/profile');

  bool isAdminPath(String location) => location.startsWith('/admin');
  bool isSellerPath(String location) => location.startsWith('/seller');

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/',
    redirect: (context, state) {
      final loggingIn =
          state.matchedLocation == '/login' ||
          state.matchedLocation == '/register';
      if (!session && !loggingIn) return '/login';
      if (session && loggingIn) {
        if (role == 'admin') return '/admin/overview';
        if (role == 'seller') return '/seller/overview';
        return '/';
      }

      if (session && role == 'admin' && isCustomerPath(state.matchedLocation)) {
        return '/admin/overview';
      }
      if (session &&
          role == 'customer' &&
          isSellerPath(state.matchedLocation)) {
        return '/';
      }
      if (session && role != 'admin' && isAdminPath(state.matchedLocation)) {
        return '/';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          child: const LoginPage(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      ),
      GoRoute(
        path: '/register',
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          child: const RegisterPage(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return ScaffoldWithNavBar(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            navigatorKey: _shellNavigatorKey,
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => const HomePage(),
                routes: [
                  GoRoute(
                    path: 'products',
                    builder: (context, state) => const ProductListPage(),
                  ),
                  GoRoute(
                    path: 'search',
                    builder: (context, state) => const SearchPage(),
                  ),
                  GoRoute(
                    path: 'bouquet-builder',
                    builder: (context, state) => const BouquetBuilderPage(),
                  ),
                  GoRoute(
                    path: 'bouquet/selection',
                    builder: (context, state) => const FlowerSelectionPage(),
                  ),
                  GoRoute(
                    path: 'bouquet/preview',
                    builder: (context, state) => const BouquetPreviewPage(),
                  ),
                  GoRoute(
                    path: 'bouquet/saved',
                    builder: (context, state) => const SavedBouquetsPage(),
                  ),
                  GoRoute(
                    path: 'product/:id',
                    pageBuilder: (context, state) => CustomTransitionPage(
                      key: state.pageKey,
                      child: ProductDetailPage(
                        productId: state.pathParameters['id']!,
                      ),
                      transitionsBuilder:
                          (context, animation, secondaryAnimation, child) {
                            return SlideTransition(
                              position:
                                  Tween<Offset>(
                                    begin: const Offset(1.0, 0.0),
                                    end: Offset.zero,
                                  ).animate(
                                    CurvedAnimation(
                                      parent: animation,
                                      curve: Curves.easeOut,
                                    ),
                                  ),
                              child: child,
                            );
                          },
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/cart',
                builder: (context, state) => const CartPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/orders',
                builder: (context, state) => const OrdersPage(),
                routes: [
                  GoRoute(
                    path: ':id',
                    builder: (context, state) =>
                        OrderDetailPage(orderId: state.pathParameters['id']!),
                    routes: [
                      GoRoute(
                        path: 'tracking',
                        builder: (context, state) => OrderTrackingPage(
                          orderId: state.pathParameters['id']!,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfilePage(),
                routes: [
                  GoRoute(
                    path: 'edit',
                    builder: (context, state) => const EditProfilePage(),
                  ),
                  GoRoute(
                    path: 'addresses',
                    builder: (context, state) => const AddressesPage(),
                  ),
                  GoRoute(
                    path: 'settings',
                    builder: (context, state) => const SettingsPage(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AdminScaffoldWithNavBar(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            navigatorKey: _adminShellNavigatorKey,
            routes: [
              GoRoute(
                path: '/admin/overview',
                builder: (context, state) => const AdminOverviewPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/orders',
                builder: (context, state) => const AdminOrdersPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/inventory',
                builder: (context, state) => const AdminInventoryPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/custom-bouquets',
                builder: (context, state) => const AdminCustomBouquetsPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/analytics',
                builder: (context, state) => const AdminAnalyticsPage(),
              ),
              GoRoute(
                path: '/admin/reports',
                builder: (context, state) => const AdminReportsPage(),
              ),
              GoRoute(
                path: '/admin/promotions',
                builder: (context, state) => const AdminPromotionsPage(),
              ),
              GoRoute(
                path: '/admin/customers',
                builder: (context, state) => const AdminCustomersPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/settings',
                builder: (context, state) => const AdminSettingsPage(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/checkout',
        builder: (context, state) => const CheckoutPage(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/seller/overview',
        builder: (context, state) => const SellerOverviewPage(),
      ),
    ],
  );
});

class ScaffoldWithNavBar extends StatelessWidget {
  const ScaffoldWithNavBar({super.key, required this.navigationShell});
  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: CustomBottomNav(
        currentIndex: navigationShell.currentIndex,
        onTap: (i) {
          if (i == navigationShell.currentIndex) return;
          navigationShell.goBranch(i, initialLocation: false);
        },
      ),
    );
  }
}

class AdminScaffoldWithNavBar extends StatelessWidget {
  const AdminScaffoldWithNavBar({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: navigationShell.currentIndex,
        onTap: (index) {
          if (index == navigationShell.currentIndex) return;
          navigationShell.goBranch(index, initialLocation: false);
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            activeIcon: Icon(Icons.dashboard),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long_outlined),
            activeIcon: Icon(Icons.receipt_long),
            label: 'Orders',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.inventory_2_outlined),
            activeIcon: Icon(Icons.inventory_2),
            label: 'Stock',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.local_florist_outlined),
            activeIcon: Icon(Icons.local_florist),
            label: 'Bouquet',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.query_stats_outlined),
            activeIcon: Icon(Icons.query_stats),
            label: 'Insight',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings_outlined),
            activeIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
