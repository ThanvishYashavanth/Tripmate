import 'package:flutter/material.dart';
import 'package:tripmate/core/theme/app_colors.dart';
import 'package:tripmate/features/destinations/destination_details_screen.dart';
import 'package:tripmate/features/destinations/destination_list_screen.dart';
import 'package:tripmate/features/dining/dining_screen.dart';
import 'package:tripmate/features/home/home_screen.dart';
import 'package:tripmate/features/auth/login_screen.dart';
import 'package:tripmate/features/auth/register_screen.dart';
import 'package:tripmate/features/expenses/expenses_screen.dart';
import 'package:tripmate/features/notifications/notifications_screen.dart';
import 'package:tripmate/features/dining/restaurant_details_screen.dart';
import 'package:tripmate/features/trips/itinerary_screen.dart';
import 'package:tripmate/features/trips/trip_detail_screen.dart';
import 'package:tripmate/features/profile/profile_screen.dart';
import 'package:tripmate/features/stays/hotel_details_screen.dart';
import 'package:tripmate/features/stays/hotel_list_screen.dart';
import 'package:tripmate/features/trips/create_trip_screen.dart';
import 'package:tripmate/features/trips/my_trips_screen.dart';
import 'package:tripmate/models/destination_model.dart';
import 'package:tripmate/models/hotel_model.dart';
import 'package:tripmate/models/restaurant_model.dart';
import 'package:tripmate/models/trip_model.dart';

import 'route_names.dart';

class AppRouter {
  AppRouter._();

  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case RouteNames.login:
        return MaterialPageRoute<void>(
          builder: (_) => const LoginScreen(),
          settings: settings,
        );

      case RouteNames.register:
        return MaterialPageRoute<void>(
          builder: (_) => const RegisterScreen(),
          settings: settings,
        );

      case RouteNames.destinations:
        return MaterialPageRoute<void>(
          builder: (_) => const DestinationListScreen(),
          settings: settings,
        );

      case RouteNames.home:
        return MaterialPageRoute<void>(
          builder: (_) => const HomeScreen(),
          settings: settings,
        );

      case RouteNames.myTrips:
        return MaterialPageRoute<void>(
          builder: (_) => const MyTripsScreen(),
          settings: settings,
        );

      case RouteNames.createTrip:
        return MaterialPageRoute<bool>(
          builder: (_) => const CreateTripScreen(),
          settings: settings,
        );

      case RouteNames.profile:
        return MaterialPageRoute<void>(
          builder: (_) => const ProfileScreen(),
          settings: settings,
        );

      // Dining screen: displays restaurant listings, search,
      // cuisine filters, and restaurant details.
      case RouteNames.restaurants:
        return MaterialPageRoute<void>(
          builder: (_) => const DiningScreen(),
          settings: settings,
        );

      case RouteNames.destinationDetails:
        final Object? arguments = settings.arguments;

        if (arguments is DestinationModel) {
          return MaterialPageRoute<void>(
            builder: (_) => DestinationDetailsScreen(destination: arguments),
            settings: settings,
          );
        }

        return _unknownRoute(
          settings,
          'Destination details: missing destination data',
        );

      case RouteNames.hotels:
        final Object? arguments = settings.arguments;
        String? destinationId;

        if (arguments is String) {
          destinationId = arguments;
        }

        return MaterialPageRoute<void>(
          builder: (_) => HotelListScreen(initialDestinationId: destinationId),
          settings: settings,
        );

      case RouteNames.hotelDetails:
        final Object? arguments = settings.arguments;

        if (arguments is HotelModel) {
          return MaterialPageRoute<void>(
            builder: (_) => HotelDetailsScreen(hotel: arguments),
            settings: settings,
          );
        }

        return _unknownRoute(settings, 'Hotel details: missing hotel data');

      case RouteNames.notifications:
        return MaterialPageRoute<void>(
          builder: (_) => const NotificationsScreen(),
          settings: settings,
        );

      case RouteNames.tripDetails:
        final arguments = settings.arguments;
        if (arguments is TripModel) {
          return MaterialPageRoute<void>(
            builder: (_) => TripDetailScreen(trip: arguments),
            settings: settings,
          );
        }
        return _unknownRoute(settings, 'Trip details: missing trip data');

      case RouteNames.itinerary:
      case RouteNames.addStop:
        final arguments = settings.arguments;
        if (arguments is TripModel) {
          return MaterialPageRoute<void>(
            builder: (_) => ItineraryScreen(trip: arguments),
            settings: settings,
          );
        }
        return _unknownRoute(settings, 'Itinerary: missing trip data');

      case RouteNames.expenses:
      case RouteNames.addExpense:
        final arguments = settings.arguments;
        if (arguments is TripModel) {
          return MaterialPageRoute<void>(
            builder: (_) => ExpensesScreen(trip: arguments),
            settings: settings,
          );
        }
        return _unknownRoute(settings, 'Expenses: missing trip data');

      case RouteNames.restaurantDetails:
        final arguments = settings.arguments;
        if (arguments is RestaurantModel) {
          return MaterialPageRoute<void>(
            builder: (_) => RestaurantDetailsScreen(restaurant: arguments),
            settings: settings,
          );
        }
        return _unknownRoute(
          settings,
          'Restaurant details: missing restaurant data',
        );

      default:
        return _unknownRoute(settings, settings.name ?? 'Unknown');
    }
  }

  static MaterialPageRoute<void> _unknownRoute(
    RouteSettings settings,
    String routeName,
  ) {
    return MaterialPageRoute<void>(
      builder: (_) => UnknownRouteScreen(routeName: routeName),
      settings: settings,
    );
  }
}

class UnknownRouteScreen extends StatelessWidget {
  const UnknownRouteScreen({required this.routeName, super.key});

  final String routeName;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Page unavailable')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.travel_explore_rounded,
                size: 56,
                color: AppColors.primary,
              ),
              const SizedBox(height: 16),
              const Text(
                'This page is not ready yet.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Text(
                'Requested route: $routeName',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  Navigator.of(
                    context,
                  ).pushNamedAndRemoveUntil(RouteNames.home, (route) => false);
                },
                child: const Text('Go to Home'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
