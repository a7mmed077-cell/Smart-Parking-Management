import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MyBookingsPage extends StatelessWidget {
  const MyBookingsPage({super.key});

  static const Color navy = Color(0xFF12304A);
  static const Color background = Color(0xFFF4F7FB);

  Future<void> cancelBooking(
      BuildContext context,
      String bookingId,
      String slotNumber,
      ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel Booking'),
        content: Text(
          'Are you sure you want to cancel $slotNumber?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('No'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Yes, Cancel'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final firestore = FirebaseFirestore.instance;

      final spaceQuery = await firestore
          .collection('parking_spaces')
          .where('slotNumber', isEqualTo: slotNumber)
          .limit(1)
          .get();

      if (spaceQuery.docs.isEmpty) {
        throw Exception('Parking space not found.');
      }

      final bookingRef =
      firestore.collection('bookings').doc(bookingId);

      final spaceRef = spaceQuery.docs.first.reference;

      await firestore.runTransaction((transaction) async {
        final bookingSnapshot = await transaction.get(bookingRef);
        final spaceSnapshot = await transaction.get(spaceRef);

        if (!bookingSnapshot.exists || !spaceSnapshot.exists) {
          throw Exception('Booking or parking space not found.');
        }

        final bookingData = bookingSnapshot.data()!;
        final spaceData = spaceSnapshot.data()!;

        if (bookingData['status'] != 'active') {
          throw Exception('This booking is not active.');
        }

        if (spaceData['status'] != 'occupied') {
          throw Exception('Parking space is not occupied.');
        }

        transaction.update(bookingRef, {
          'status': 'cancelled',
          'cancelledAt': FieldValue.serverTimestamp(),
        });

        transaction.update(spaceRef, {
          'status': 'available',
        });
      });

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Booking cancelled successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Cancellation failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Please login first.')),
      );
    }

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text('My Bookings'),
        backgroundColor: navy,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('bookings')
            .where('userId', isEqualTo: user.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Error loading bookings.'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final bookings = snapshot.data?.docs ?? [];

          int activeCount = 0;
          double totalAmount = 0;

          for (final booking in bookings) {
            final data = booking.data();

            if (data['status'] == 'active') {
              activeCount++;

              final price = data['pricePerHour'];

              if (price is num) {
                totalAmount += price.toDouble();
              }
            }
          }

          if (bookings.isEmpty) {
            return const Center(
              child: Text('You have no bookings yet.'),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Expanded(
                    child: summaryCard(
                      'Total Bookings',
                      bookings.length.toString(),
                      Icons.book_online,
                      Colors.blue,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: summaryCard(
                      'Active Bookings',
                      activeCount.toString(),
                      Icons.check_circle,
                      Colors.green,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              summaryCard(
                'Total Hourly Rates',
                'OMR ${totalAmount.toStringAsFixed(2)} / hour',
                Icons.account_balance_wallet,
                Colors.orange,
              ),

              const SizedBox(height: 25),

              const Text(
                'Booking History',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: navy,
                ),
              ),

              const SizedBox(height: 15),

              ...bookings.map((booking) {
                final data = booking.data();

                final slotNumber =
                    data['slotNumber'] ?? 'Unknown';

                final price = data['pricePerHour'] is num
                    ? (data['pricePerHour'] as num).toDouble()
                    : 0.0;

                final status = data['status'] ?? 'Unknown';
                final isActive = status == 'active';

                String bookingDate = 'Date unavailable';

                final bookedAt = data['bookedAt'];

                if (bookedAt is Timestamp) {
                  final date = bookedAt.toDate().toLocal();

                  bookingDate =
                  '${date.year}-'
                      '${date.month.toString().padLeft(2, '0')}-'
                      '${date.day.toString().padLeft(2, '0')} '
                      '${date.hour.toString().padLeft(2, '0')}:'
                      '${date.minute.toString().padLeft(2, '0')}';
                }

                return Card(
                  color: Colors.white,
                  margin: const EdgeInsets.only(bottom: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),

                    leading: CircleAvatar(
                      backgroundColor: isActive
                          ? Colors.green.shade100
                          : Colors.grey.shade200,
                      child: Icon(
                        Icons.local_parking,
                        color: isActive ? Colors.green : Colors.grey,
                      ),
                    ),

                    title: Text(
                      slotNumber.toString(),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: navy,
                      ),
                    ),

                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Ground Floor'),
                          Text(
                            'OMR ${price.toStringAsFixed(2)} / hour',
                          ),
                          Text('Booked: $bookingDate'),
                          if (isActive)
                            TextButton.icon(
                              onPressed: () {
                                cancelBooking(
                                  context,
                                  booking.id,
                                  slotNumber.toString(),
                                );
                              },
                              icon: const Icon(
                                Icons.cancel_outlined,
                                color: Colors.red,
                                size: 18,
                              ),
                              label: const Text(
                                'Cancel Booking',
                                style: TextStyle(color: Colors.red),
                              ),
                            ),
                        ],
                      ),
                    ),

                    trailing: Text(
                      isActive ? 'Active' : status.toString(),
                      style: TextStyle(
                        color: isActive ? Colors.green : Colors.red,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }

  Widget summaryCard(
      String title,
      String value,
      IconData icon,
      Color color,
      ) {
    return Container(
      padding: const EdgeInsets.all(16),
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
            value,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: navy,
            ),
          ),
          const SizedBox(height: 5),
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
}