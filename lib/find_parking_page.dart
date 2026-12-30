import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FindParkingPage extends StatelessWidget {
  const FindParkingPage({super.key});

  static const Color navy = Color(0xFF12304A);
  static const Color background = Color(0xFFF4F7FB);

  // CLOSE APPLICATION
  Future<void> closeApplication(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Close Application'),
        content: const Text(
          'Are you sure you want to close the application?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Close'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await SystemNavigator.pop();
    }
  }

  // BOOK PARKING
  Future<void> bookParking(
      BuildContext context,
      String documentId,
      Map<String, dynamic> data,
      ) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please login first.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final slotNumber = data['slotNumber'] ?? 'Unknown';

    final price =
        (data['pricePerHour'] as num?)?.toDouble() ?? 1.0;

    // OPEN PARKING TRANSACTION DIALOG
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return ParkingTransactionDialog(
          slotNumber: slotNumber.toString(),
          price: price,
        );
      },
    );

    if (result == null || !context.mounted) return;

    final hours = result['hours'] as int;
    final amount = (result['totalAmount'] as num).toDouble();

    // FINAL CONFIRMATION
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm Booking'),
        content: Text(
          'Parking Space: $slotNumber\n'
              'Duration: $hours hours\n'
              'Total Amount: OMR ${amount.toStringAsFixed(3)}\n\n'
              'Do you want to confirm this booking?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirm != true || !context.mounted) return;

    try {
      final firestore = FirebaseFirestore.instance;

      final spaceRef = firestore
          .collection('parking_spaces')
          .doc(documentId);

      final bookingRef =
      firestore.collection('bookings').doc();

      final paymentRef =
      firestore.collection('payments').doc();

      await firestore.runTransaction((transaction) async {
        final spaceSnapshot = await transaction.get(spaceRef);

        if (!spaceSnapshot.exists) {
          throw Exception('Parking space not found.');
        }

        final currentStatus =
        spaceSnapshot.data()?['status'];

        if (currentStatus != 'available') {
          throw Exception(
            'This parking space is no longer available.',
          );
        }

        // UPDATE PARKING SPACE
        transaction.update(spaceRef, {
          'status': 'occupied',
        });

        // CREATE BOOKING
        transaction.set(bookingRef, {
          'userId': user.uid,
          'slotNumber': slotNumber,
          'pricePerHour': price,
          'durationHours': hours,
          'totalAmount': amount,
          'status': 'active',
          'bookedAt': FieldValue.serverTimestamp(),
        });

        // CREATE DEMO PAYMENT
        transaction.set(paymentRef, {
          'userId': user.uid,
          'bookingId': bookingRef.id,
          'slotNumber': slotNumber,
          'amount': amount,
          'durationHours': hours,
          'status': 'Paid (Demo)',
          'paidAt': FieldValue.serverTimestamp(),
        });
      });

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Booking and payment recorded successfully!',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Booking failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text(
          'Find Parking',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: navy,
        iconTheme: const IconThemeData(
          color: Colors.white,
        ),
        actions: [
          IconButton(
            tooltip: 'Close Application',
            icon: const Icon(Icons.power_settings_new),
            onPressed: () => closeApplication(context),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('parking_spaces')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Something went wrong.'),
            );
          }

          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final spaces = snapshot.data?.docs ?? [];

          if (spaces.isEmpty) {
            return const Center(
              child: Text('No parking spaces available.'),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Available Parking Spaces',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  color: navy,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Choose an available parking space to book.',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 18),

              ...spaces.map((space) {
                final data = space.data();

                final slotNumber =
                    data['slotNumber'] ?? 'Unknown';

                final status =
                    data['status'] ?? 'available';

                final location =
                    data['location'] ?? 'Unknown Location';

                final price =
                    (data['pricePerHour'] as num?)
                        ?.toDouble() ??
                        1.0;

                final isAvailable = status == 'available';

                return Card(
                  elevation: 2,
                  margin: const EdgeInsets.only(bottom: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: isAvailable
                                    ? Colors.green.shade50
                                    : Colors.red.shade50,
                                borderRadius:
                                BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Icons.local_parking,
                                color: isAvailable
                                    ? Colors.green
                                    : Colors.red,
                                size: 28,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    slotNumber.toString(),
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight:
                                      FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    location.toString(),
                                    style: const TextStyle(
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              isAvailable
                                  ? 'Available'
                                  : 'Occupied',
                              style: TextStyle(
                                color: isAvailable
                                    ? Colors.green
                                    : Colors.red,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'OMR ${price.toStringAsFixed(3)} / hour',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: navy,
                              ),
                            ),
                            ElevatedButton(
                              onPressed: isAvailable
                                  ? () {
                                bookParking(
                                  context,
                                  space.id,
                                  data,
                                );
                              }
                                  : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: navy,
                                foregroundColor: Colors.white,
                                disabledBackgroundColor:
                                Colors.grey.shade300,
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                  BorderRadius.circular(8),
                                ),
                              ),
                              child: Text(
                                isAvailable
                                    ? 'Book Now'
                                    : 'Occupied',
                              ),
                            ),
                          ],
                        ),
                      ],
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
}

// PARKING TRANSACTION DIALOG
class ParkingTransactionDialog extends StatefulWidget {
  final String slotNumber;
  final double price;

  const ParkingTransactionDialog({
    super.key,
    required this.slotNumber,
    required this.price,
  });

  @override
  State<ParkingTransactionDialog> createState() =>
      _ParkingTransactionDialogState();
}

class _ParkingTransactionDialogState
    extends State<ParkingTransactionDialog> {
  static const Color navy = Color(0xFF12304A);

  final TextEditingController hoursController =
  TextEditingController();

  final GlobalKey<FormState> formKey =
  GlobalKey<FormState>();

  int? calculatedHours;
  double? totalAmount;

  // CALCULATE TOTAL
  void calculate() {
    if (formKey.currentState!.validate()) {
      final hours = int.parse(
        hoursController.text.trim(),
      );

      setState(() {
        calculatedHours = hours;
        totalAmount = hours * widget.price;
      });
    }
  }

  // RESET FIELDS
  void reset() {
    hoursController.clear();

    setState(() {
      calculatedHours = null;
      totalAmount = null;
    });
  }

  @override
  void dispose() {
    hoursController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(
        'Parking Transaction',
        style: TextStyle(
          color: navy,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: SingleChildScrollView(
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Parking Number: ${widget.slotNumber}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Price Per Hour: OMR '
                    '${widget.price.toStringAsFixed(3)}',
                style: const TextStyle(color: navy),
              ),
              const SizedBox(height: 18),

              // NUMBER OF HOURS
              TextFormField(
                controller: hoursController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Number of Hours',
                  hintText: 'Enter parking hours',
                  prefixIcon: Icon(Icons.access_time),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null ||
                      value.trim().isEmpty) {
                    return 'Please enter number of hours';
                  }

                  final hours = int.tryParse(
                    value.trim(),
                  );

                  if (hours == null || hours <= 0) {
                    return 'Enter a valid number greater than 0';
                  }

                  if (hours > 720) {
                    return 'Maximum allowed is 720 hours';
                  }

                  return null;
                },
                onChanged: (_) {
                  setState(() {
                    calculatedHours = null;
                    totalAmount = null;
                  });
                },
              ),

              const SizedBox(height: 15),

              // CALCULATE AND RESET
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: calculate,
                      icon: const Icon(Icons.calculate),
                      label: const Text('Calculate'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: navy,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: reset,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Reset'),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // TRANSACTION SUMMARY
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Transaction Summary',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: navy,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Number of Hours: ${calculatedHours ?? 0}',
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Price Per Hour: OMR '
                          '${widget.price.toStringAsFixed(3)}',
                    ),
                    const Divider(),
                    Text(
                      'Total Amount: OMR '
                          '${totalAmount?.toStringAsFixed(3) ?? '0.000'}',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: navy,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(context);
          },
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: totalAmount == null
              ? null
              : () {
            Navigator.pop(context, {
              'hours': calculatedHours,
              'totalAmount': totalAmount,
            });
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: navy,
            foregroundColor: Colors.white,
          ),
          child: const Text('Confirm Booking'),
        ),
      ],
    );
  }
}