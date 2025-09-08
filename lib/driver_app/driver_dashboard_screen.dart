import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'driver_ride_request_screen.dart';

class DriverDashboardScreen extends StatefulWidget {
  const DriverDashboardScreen({Key? key}) : super(key: key);

  @override
  void initState() {
    super.initState();
    _setupRideRequestListener();
  }

  @override
  void dispose() {
    _rideRequestSubscription?.cancel();
    _stopSimulatedRequests();
    super.dispose();
  }

  void _setupRideRequestListener() {
    // In a real app, this would be a Firebase or backend stream
    _rideRequestSubscription = Stream.periodic(
      const Duration(seconds: 30),
      (count) {
        if (!_isOnline) return null;
        return _simulateRideRequest();
      },
    ).where((request) => request != null).listen((request) {
      if (request != null && mounted) {
        _showRideRequest(request);
      }
    });
  }

  void _startSimulatedRequests() {
    _stopSimulatedRequests();
    _simulatedRequestTimer = Timer.periodic(
      const Duration(seconds: 30),
      (timer) {
        if (_isOnline && mounted) {
          _showRideRequest(_simulateRideRequest());
        }
      },
    );
  }

  void _stopSimulatedRequests() {
    _simulatedRequestTimer?.cancel();
    _simulatedRequestTimer = null;
  }

  Map<String, dynamic> _simulateRideRequest() {
    final now = DateTime.now();
    final locations = [
      {
        'name': 'Times Square',
        'lat': 40.7580,
        'lng': -73.9855,
      },
      {
        'name': 'Central Park',
        'lat': 40.7829,
        'lng': -73.9654,
      },
      {
        'name': 'Empire State',
        'lat': 40.7484,
        'lng': -73.9857,
      },
    ];

    final from = locations[_random.nextInt(locations.length)];
    var to = locations[_random.nextInt(locations.length)];
    while (to == from) {
      to = locations[_random.nextInt(locations.length)];
    }

    final distance = _random.nextDouble() * 10 + 1; // 1-11 km
    final fare = 5.0 + (distance * 1.5); // Base fare + distance

    return {
      'id': 'req_${now.millisecondsSinceEpoch}',
      'riderName': 'Passenger ${_random.nextInt(1000)}',
      'pickup': from['name'],
      'destination': to['name'],
      'pickupLocation': {
        'latitude': from['lat'] + (_random.nextDouble() * 0.01 - 0.005),
        'longitude': from['lng'] + (_random.nextDouble() * 0.01 - 0.005),
      },
      'destinationLocation': {
        'latitude': to['lat'] + (_random.nextDouble() * 0.01 - 0.005),
        'longitude': to['lng'] + (_random.nextDouble() * 0.01 - 0.005),
      },
      'distance': distance,
      'fare': fare,
      'timestamp': now.toIso8601String(),
    };
  }

  void _showRideRequest(Map<String, dynamic> request) {
    // Check if we're not already showing a request screen
    if (ModalRoute.of(context)?.settings.name != '/ride-request') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => DriverRideRequestScreen(
            rideRequest: request,
            onAccept: () {
              // Handle ride acceptance
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => const RideStartedScreen(
                    rideDetails: null, // You'll need to pass actual ride details
                  ),
                ),
              );
            },
            onReject: () {
              // Handle ride rejection
              Navigator.pop(context);
            },
          ),
        ),
      );
    }
  }

  @override
  _DriverDashboardScreenState createState() => _DriverDashboardScreenState();
}

class _DriverDashboardScreenState extends State<DriverDashboardScreen> {
  bool _isOnline = false;
  final NumberFormat _currencyFormat = NumberFormat.currency(symbol: '\$');
  StreamSubscription? _rideRequestSubscription;
  Timer? _simulatedRequestTimer;
  final Random _random = Random();

  // Placeholder data - replace with actual data from your backend
  final Map<String, dynamic> _driverData = {
    'name': 'John Driver',
    'rating': 4.8,
    'totalEarnings': 1250.75,
    'totalTrips': 47,
    'profileImage': null, // You can add an image URL here
  };

  final List<Map<String, dynamic>> _recentTrips = [
    {
      'date': '2023-09-05',
      'time': '14:30',
      'pickup': '123 Main St',
      'destination': '456 Oak Ave',
      'fare': 15.50,
      'rider': 'Sarah M.',
    },
    {
      'date': '2023-09-04',
      'time': '09:15',
      'pickup': '789 Pine St',
      'destination': '321 Elm St',
      'fare': 22.75,
      'rider': 'Mike T.',
    },
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Driver Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              // TODO: Navigate to settings
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Profile Header
            _buildProfileHeader(theme),
            const SizedBox(height: 24),

            // Online/Offline Toggle
            _buildOnlineToggle(theme),
            const SizedBox(height: 32),

            // Stats Cards
            _buildStatsRow(theme),
            const SizedBox(height: 32),

            // Recent Trips Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Recent Trips',
                  style: textTheme.titleLarge,
                ),
                TextButton(
                  onPressed: () {
                    // TODO: Navigate to full trip history
                  },
                  child: const Text('View All'),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Recent Trips List
            _buildRecentTripsList(theme),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          // TODO: Start accepting rides
          if (!_isOnline) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Please go online to accept rides')),
            );
            return;
          }
          // TODO: Start ride acceptance flow
        },
        icon: const Icon(Icons.directions_car),
        label: const Text('Go Online'),
        backgroundColor: _isOnline ? colorScheme.primary : Colors.grey,
      ),
    );
  }

  Widget _buildProfileHeader(ThemeData theme) {
    return Row(
      children: [
        CircleAvatar(
          radius: 40,
          backgroundColor: theme.primaryColor.withOpacity(0.1),
          backgroundImage: _driverData['profileImage'] != null
              ? NetworkImage(_driverData['profileImage'])
              : null,
          child: _driverData['profileImage'] == null
              ? const Icon(Icons.person, size: 40, color: Colors.grey)
              : null,
        ),
        const SizedBox(width: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Welcome back,',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _driverData['name'],
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.star, color: Colors.amber, size: 20),
                const SizedBox(width: 4),
                Text(
                  _driverData['rating'].toString(),
                  style: theme.textTheme.bodyLarge,
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildOnlineToggle(ThemeData theme) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _isOnline ? Colors.green[50] : Colors.grey[200],
                shape: BoxShape.circle,
              ),
              child: Icon(
                _isOnline ? Icons.check_circle : Icons.offline_bolt,
                color: _isOnline ? Colors.green : Colors.grey,
                size: 32,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _isOnline ? 'You\'re Online' : 'You\'re Offline',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _isOnline
                        ? 'Ready to accept rides'
                        : 'Go online to start receiving ride requests',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            Switch(
              value: _isOnline,
              onChanged: (value) {
                setState(() {
                  _isOnline = value;
                  if (_isOnline) {
                    _startSimulatedRequests();
                  } else {
                    _stopSimulatedRequests();
                  }
                });
                // TODO: Update driver's online status in the backend
              },
              activeColor: theme.primaryColor,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsRow(ThemeData theme) {
    return Row(
      children: [
        // Total Earnings
        Expanded(
          child: _buildStatCard(
            icon: Icons.attach_money_rounded,
            value: _currencyFormat.format(_driverData['totalEarnings']),
            label: 'Total Earnings',
            color: Colors.green,
            theme: theme,
          ),
        ),
        const SizedBox(width: 12),
        // Total Trips
        Expanded(
          child: _buildStatCard(
            icon: Icons.directions_car_rounded,
            value: _driverData['totalTrips'].toString(),
            label: 'Total Trips',
            color: Colors.blue,
            theme: theme,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
    required ThemeData theme,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentTripsList(ThemeData theme) {
    if (_recentTrips.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [
              Icon(
                Icons.receipt_long,
                size: 48,
                color: theme.hintColor,
              ),
              const SizedBox(height: 16),
              Text(
                'No recent trips',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                'Your completed trips will appear here',
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: theme.hintColor),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _recentTrips.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final trip = _recentTrips[index];
        return Card(
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: theme.primaryColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.directions_car,
                color: theme.primaryColor,
              ),
            ),
            title: Text(
              '${trip['pickup']} → ${trip['destination']}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium,
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text(
                  '${trip['date']} • ${trip['time']}',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 4),
                Text(
                  'Rider: ${trip['rider']}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
            trailing: Text(
              _currencyFormat.format(trip['fare']),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.primaryColor,
              ),
            ),
            onTap: () {
              // TODO: Navigate to trip details
            },
          ),
        );
      },
    );
  }
}
