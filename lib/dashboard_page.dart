import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'find_parking_page.dart';
import 'my_bookings_page.dart';
import 'payment_history_page.dart';
import 'admin_dashboard_page.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  static const Color navy = Color(0xFF12304A);
  static const Color background = Color(0xFFF4F7FB);

  static const String adminUid =
      'Yrxzc0a3MMNFv6fhptHgzRlY1G53';

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final isAdmin = user?.uid == adminUid;

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: navy,
        foregroundColor: Colors.white,
        title: const Text('Smart Parking'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();

              if (context.mounted) {
                Navigator.of(context).popUntil(
                      (route) => route.isFirst,
                );
              }
            },
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Welcome, ${user?.displayName ?? 'User'}!',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: navy,
                ),
              ),

              const SizedBox(height: 8),

              const Text(
                'Manage your parking experience easily.',
                style: TextStyle(color: Colors.blueGrey),
              ),

              const SizedBox(height: 25),

              const Text(
                'Parking Overview',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: navy,
                ),
              ),

              const SizedBox(height: 15),

              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('parking_spaces')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Text(
                      'Error loading parking data.',
                      style: TextStyle(color: Colors.red),
                    );
                  }

                  if (snapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  final spaces = snapshot.data?.docs ?? [];

                  final availableCount = spaces.where((doc) {
                    return doc.data()['status'] == 'available';
                  }).length;

                  final occupiedCount = spaces.where((doc) {
                    return doc.data()['status'] == 'occupied';
                  }).length;

                  return Row(
                    children: [
                      Expanded(
                        child: overviewCard(
                          'Available Spaces',
                          availableCount.toString(),
                          Icons.local_parking,
                          Colors.green,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: overviewCard(
                          'Occupied Spaces',
                          occupiedCount.toString(),
                          Icons.directions_car,
                          Colors.orange,
                        ),
                      ),
                    ],
                  );
                },
              ),

              const SizedBox(height: 25),

              const Text(
                'Parking Services',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: navy,
                ),
              ),

              const SizedBox(height: 15),

              serviceCard(
                context,
                'Find Parking',
                'Find available parking spaces.',
                Icons.search,
              ),

              serviceCard(
                context,
                'My Bookings',
                'View your parking reservations.',
                Icons.book_online,
              ),

              serviceCard(
                context,
                'Payment History',
                'View your previous transactions.',
                Icons.payment,
              ),

              if (isAdmin) ...[
                const SizedBox(height: 25),

                const Text(
                  'Administration',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: navy,
                  ),
                ),

                const SizedBox(height: 15),

                serviceCard(
                  context,
                  'Admin Dashboard',
                  'Manage parking spaces and all bookings.',
                  Icons.admin_panel_settings,
                ),
              ],

              const SizedBox(height: 25),

              const Center(
                child: Text(
                  'SMART PARKING MANAGEMENT SYSTEM',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.blueGrey,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget overviewCard(
      String title,
      String number,
      IconData icon,
      Color color,
      ) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 30),
          const SizedBox(height: 15),
          Text(
            number,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: navy,
            ),
          ),
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.blueGrey,
            ),
          ),
        ],
      ),
    );
  }

  Widget serviceCard(
      BuildContext context,
      String title,
      String subtitle,
      IconData icon,
      ) {
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFDCEAF5),
          child: Icon(icon, color: navy),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: navy,
          ),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          size: 16,
        ),
        onTap: () {
          if (title == 'Find Parking') {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const FindParkingPage(),
              ),
            );
          } else if (title == 'My Bookings') {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const MyBookingsPage(),
              ),
            );
          } else if (title == 'Payment History') {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const PaymentHistoryPage(),
              ),
            );
          } else if (title == 'Admin Dashboard') {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const AdminDashboardPage(),
              ),
            );
          }
        },
      ),
    );
  }
}