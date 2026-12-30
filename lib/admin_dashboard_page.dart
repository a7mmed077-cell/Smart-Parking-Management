import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class AdminDashboardPage extends StatelessWidget {
  const AdminDashboardPage({super.key});

  static const Color navy = Color(0xFF12304A);
  static const Color background = Color(0xFFF4F7FB);

  static const String adminUid =
      'Yrxzc0a3MMNFv6fhptHgzRlY1G53';

  void showMessage(
      BuildContext context,
      String message, {
        bool isError = false,
      }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  // ADD PARKING SPACE
  Future<void> addParkingSpace(BuildContext context) async {
    final formKey = GlobalKey<FormState>();
    final slotController = TextEditingController();
    final locationController = TextEditingController();
    final priceController = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Add Parking Space'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: slotController,
                decoration: const InputDecoration(
                  labelText: 'Parking Number',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                value == null || value.trim().isEmpty
                    ? 'Enter parking number'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: locationController,
                decoration: const InputDecoration(
                  labelText: 'Location',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                value == null || value.trim().isEmpty
                    ? 'Enter location'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: priceController,
                keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Price Per Hour (OMR)',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final price = double.tryParse(value ?? '');
                  if (price == null || price <= 0) {
                    return 'Enter a valid price';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, true);
              }
            },
            child: const Text('Add Space'),
          ),
        ],
      ),
    );

    if (result == true) {
      try {
        final slotNumber =
        slotController.text.trim().toUpperCase();

        final existing = await FirebaseFirestore.instance
            .collection('parking_spaces')
            .where('slotNumber', isEqualTo: slotNumber)
            .get();

        if (existing.docs.isNotEmpty) {
          throw Exception('Parking number already exists.');
        }

        await FirebaseFirestore.instance
            .collection('parking_spaces')
            .add({
          'slotNumber': slotNumber,
          'status': 'available',
          'location': locationController.text.trim(),
          'pricePerHour': double.parse(priceController.text.trim()),
        });

        if (context.mounted) {
          showMessage(context, 'Parking space added successfully!');
        }
      } catch (e) {
        if (context.mounted) {
          showMessage(context, 'Error: $e', isError: true);
        }
      }
    }

    slotController.dispose();
    locationController.dispose();
    priceController.dispose();
  }

  // CHANGE PARKING STATUS
  Future<void> changeSpaceStatus(
      BuildContext context,
      DocumentSnapshot<Map<String, dynamic>> space,
      ) async {
    final data = space.data()!;
    final slotNumber = data['slotNumber'] ?? '';
    final currentStatus = data['status'] ?? 'available';

    final bookings = await FirebaseFirestore.instance
        .collection('bookings')
        .where('slotNumber', isEqualTo: slotNumber)
        .get();

    final hasActiveBooking = bookings.docs.any(
          (doc) => doc.data()['status'] == 'active',
    );

    if (hasActiveBooking) {
      showMessage(
        context,
        'This parking space has an active booking.',
        isError: true,
      );
      return;
    }

    final newStatus =
    currentStatus == 'available' ? 'occupied' : 'available';

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Change Parking Status'),
        content: Text('Change $slotNumber to $newStatus?'),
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

    if (confirm != true) return;

    try {
      await space.reference.update({'status': newStatus});

      if (context.mounted) {
        showMessage(context, 'Parking status updated successfully!');
      }
    } catch (e) {
      if (context.mounted) {
        showMessage(context, 'Error: $e', isError: true);
      }
    }
  }

  // EDIT PARKING SPACE DETAILS
  Future<void> editParkingSpace(
      BuildContext context,
      DocumentSnapshot<Map<String, dynamic>> space,
      ) async {
    final data = space.data()!;
    final oldSlotNumber = data['slotNumber'] ?? '';

    final slotController =
    TextEditingController(text: oldSlotNumber);
    final locationController =
    TextEditingController(text: data['location'] ?? '');
    final priceController = TextEditingController(
      text: (data['pricePerHour'] ?? 1).toString(),
    );

    final formKey = GlobalKey<FormState>();

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit Parking Space'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: slotController,
                decoration: const InputDecoration(
                  labelText: 'Parking Number',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                value == null || value.trim().isEmpty
                    ? 'Enter parking number'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: locationController,
                decoration: const InputDecoration(
                  labelText: 'Location',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                value == null || value.trim().isEmpty
                    ? 'Enter location'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: priceController,
                keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Price Per Hour (OMR)',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final price = double.tryParse(value ?? '');
                  if (price == null || price <= 0) {
                    return 'Enter a valid price';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, true);
              }
            },
            child: const Text('Save Changes'),
          ),
        ],
      ),
    );

    if (result == true) {
      try {
        final newSlotNumber =
        slotController.text.trim().toUpperCase();

        if (newSlotNumber != oldSlotNumber) {
          final oldBookings = await FirebaseFirestore.instance
              .collection('bookings')
              .where('slotNumber', isEqualTo: oldSlotNumber)
              .get();

          if (oldBookings.docs.isNotEmpty) {
            throw Exception(
              'Cannot change number because booking history exists.',
            );
          }
        }

        final existing = await FirebaseFirestore.instance
            .collection('parking_spaces')
            .where('slotNumber', isEqualTo: newSlotNumber)
            .get();

        if (existing.docs.any((doc) => doc.id != space.id)) {
          throw Exception('Parking number already exists.');
        }

        await space.reference.update({
          'slotNumber': newSlotNumber,
          'location': locationController.text.trim(),
          'pricePerHour': double.parse(priceController.text.trim()),
        });

        if (context.mounted) {
          showMessage(context, 'Parking space updated successfully!');
        }
      } catch (e) {
        if (context.mounted) {
          showMessage(context, 'Error: $e', isError: true);
        }
      }
    }

    slotController.dispose();
    locationController.dispose();
    priceController.dispose();
  }

  // DELETE PARKING SPACE
  Future<void> deleteParkingSpace(
      BuildContext context,
      DocumentSnapshot<Map<String, dynamic>> space,
      ) async {
    final slotNumber = space.data()?['slotNumber'] ?? '';

    final bookings = await FirebaseFirestore.instance
        .collection('bookings')
        .where('slotNumber', isEqualTo: slotNumber)
        .get();

    final hasActiveBooking = bookings.docs.any(
          (doc) => doc.data()['status'] == 'active',
    );

    if (hasActiveBooking) {
      showMessage(
        context,
        'Cannot delete a space with an active booking.',
        isError: true,
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Parking Space'),
        content: Text('Are you sure you want to delete $slotNumber?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await space.reference.delete();

      if (context.mounted) {
        showMessage(context, 'Parking space deleted successfully!');
      }
    } catch (e) {
      if (context.mounted) {
        showMessage(context, 'Error: $e', isError: true);
      }
    }
  }

  // FORMAT DATE
  String formatDate(dynamic value) {
    DateTime? date;

    if (value is Timestamp) {
      date = value.toDate().toLocal();
    } else if (value is DateTime) {
      date = value.toLocal();
    }

    if (date == null) return 'Not available';

    return '${date.year}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')} '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  // BOOKING DETAILS
  Future<void> showBookingDetails(
      BuildContext context,
      QueryDocumentSnapshot<Map<String, dynamic>> booking,
      ) async {
    final data = booking.data();
    final status = data['status'] ?? 'Unknown';
    final isActive = status.toString().toLowerCase() == 'active';
    final amount = data['pricePerHour'] ?? data['amount'] ?? 0;

    await showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: const Row(
          children: [
            Icon(Icons.receipt_long, color: navy),
            SizedBox(width: 10),
            Text(
              'Booking Details',
              style: TextStyle(color: navy),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              detailRow('Booking ID', booking.id, Icons.receipt),
              detailRow(
                'Parking Number',
                '${data['slotNumber'] ?? 'Unknown'}',
                Icons.local_parking,
              ),
              detailRow(
                'User ID',
                '${data['userId'] ?? 'Unknown'}',
                Icons.person,
              ),
              detailRow(
                'Booking Date',
                formatDate(data['bookedAt']),
                Icons.calendar_today,
              ),
              detailRow(
                'Price Per Hour',
                'OMR $amount',
                Icons.payments,
              ),
              const Divider(),
              Row(
                children: [
                  const Icon(Icons.info_outline, size: 20),
                  const SizedBox(width: 8),
                  const Text(
                    'Booking Status:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  Text(
                    status.toString().toUpperCase(),
                    style: TextStyle(
                      color: isActive ? Colors.green : Colors.red,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget detailRow(String title, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.blueGrey, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.blueGrey,
                  ),
                ),
                const SizedBox(height: 3),
                SelectableText(
                  value,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: navy,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // EXPORT REPORT PDF
  Future<void> exportReportPdf(
      BuildContext context,
      List<QueryDocumentSnapshot<Map<String, dynamic>>> spaces,
      List<QueryDocumentSnapshot<Map<String, dynamic>>> bookings,
      ) async {
    try {
      final paymentSnapshot = await FirebaseFirestore.instance
          .collection('payments')
          .get();

      final payments = paymentSnapshot.docs;

      final available = spaces.where(
            (doc) => doc.data()['status'] == 'available',
      ).length;

      final occupied = spaces.where(
            (doc) => doc.data()['status'] == 'occupied',
      ).length;

      final activeBookings = bookings.where(
            (doc) => doc.data()['status'] == 'active',
      ).length;

      final cancelledBookings = bookings.where(
            (doc) => doc.data()['status'] == 'cancelled',
      ).length;

      final paidPayments = payments.where((payment) {
        final status =
        payment.data()['status']?.toString().toLowerCase();
        return status == 'paid' || status == 'paid (demo)';
      }).toList();

      double totalRevenue = 0;

      for (final payment in paidPayments) {
        final amount = payment.data()['amount'];
        if (amount is num) {
          totalRevenue += amount.toDouble();
        }
      }

      final pdf = pw.Document();

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(30),
          build: (pdfContext) => [
            pw.Center(
              child: pw.Text(
                'SMART PARKING MANAGEMENT SYSTEM',
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
            pw.SizedBox(height: 8),
            pw.Center(
              child: pw.Text(
                'ADMINISTRATION REPORT',
                style: pw.TextStyle(
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
            pw.SizedBox(height: 8),
            pw.Center(
              child: pw.Text(
                'Generated: ${DateTime.now().toString().substring(0, 16)}',
              ),
            ),
            pw.SizedBox(height: 25),

            pw.Text(
              '1. Parking Spaces Overview',
              style: pw.TextStyle(
                fontSize: 15,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 10),
            pw.TableHelper.fromTextArray(
              headers: ['Description', 'Total'],
              data: [
                ['Total Spaces', '${spaces.length}'],
                ['Available Spaces', '$available'],
                ['Occupied Spaces', '$occupied'],
              ],
            ),

            pw.SizedBox(height: 25),
            pw.Text(
              '2. Booking Statistics',
              style: pw.TextStyle(
                fontSize: 15,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 10),
            pw.TableHelper.fromTextArray(
              headers: ['Description', 'Total'],
              data: [
                ['Total Bookings', '${bookings.length}'],
                ['Active Bookings', '$activeBookings'],
                ['Cancelled Bookings', '$cancelledBookings'],
              ],
            ),

            pw.SizedBox(height: 25),
            pw.Text(
              '3. Payment Summary',
              style: pw.TextStyle(
                fontSize: 15,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 10),
            pw.TableHelper.fromTextArray(
              headers: ['Description', 'Value'],
              data: [
                ['Total Payments', '${payments.length}'],
                ['Successful Payments', '${paidPayments.length}'],
                [
                  'Total Revenue',
                  'OMR ${totalRevenue.toStringAsFixed(3)}',
                ],
              ],
            ),

            pw.SizedBox(height: 25),
            pw.Text(
              '4. Parking Spaces Details',
              style: pw.TextStyle(
                fontSize: 15,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 10),
            pw.TableHelper.fromTextArray(
              headers: ['Parking', 'Location', 'Price', 'Status'],
              data: spaces.map((space) {
                final data = space.data();
                return [
                  '${data['slotNumber'] ?? 'Unknown'}',
                  '${data['location'] ?? 'Unknown'}',
                  'OMR ${data['pricePerHour'] ?? 0}',
                  '${data['status'] ?? 'Unknown'}',
                ];
              }).toList(),
            ),

            pw.SizedBox(height: 25),
            pw.Text(
              '5. Booking Details',
              style: pw.TextStyle(
                fontSize: 15,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 10),
            pw.TableHelper.fromTextArray(
              headers: ['Parking', 'User ID', 'Date', 'Status'],
              data: bookings.map((booking) {
                final data = booking.data();
                final bookedAt = data['bookedAt'];

                String date = 'N/A';

                if (bookedAt is Timestamp) {
                  date = bookedAt
                      .toDate()
                      .toLocal()
                      .toString()
                      .substring(0, 16);
                }

                return [
                  '${data['slotNumber'] ?? 'Unknown'}',
                  '${data['userId'] ?? 'Unknown'}',
                  date,
                  '${data['status'] ?? 'Unknown'}',
                ];
              }).toList(),
            ),

            pw.SizedBox(height: 25),
            pw.Center(
              child: pw.Text(
                'End of Report',
                style: pw.TextStyle(
                  fontSize: 11,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      );

      await Printing.layoutPdf(
        onLayout: (format) async => pdf.save(),
        name: 'Smart_Parking_Admin_Report.pdf',
      );
    } catch (e) {
      if (!context.mounted) return;

      showMessage(
        context,
        'Error generating PDF: $e',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null || user.uid != adminUid) {
      return const Scaffold(
        body: Center(child: Text('Access Denied')),
      );
    }

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        backgroundColor: navy,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('parking_spaces')
            .snapshots(),
        builder: (context, parkingSnapshot) {
          if (parkingSnapshot.hasError) {
            return const Center(
              child: Text('Error loading parking spaces.'),
            );
          }

          if (!parkingSnapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final spaces = parkingSnapshot.data!.docs;

          final available = spaces.where(
                (doc) => doc.data()['status'] == 'available',
          ).length;

          final occupied = spaces.where(
                (doc) => doc.data()['status'] == 'occupied',
          ).length;

          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('bookings')
                .snapshots(),
            builder: (context, bookingSnapshot) {
              if (bookingSnapshot.hasError) {
                return const Center(
                  child: Text('Error loading bookings.'),
                );
              }

              if (!bookingSnapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              final bookings = bookingSnapshot.data!.docs;

              final activeBookings = bookings.where(
                    (doc) => doc.data()['status'] == 'active',
              ).length;

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const Text(
                    'System Overview',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),

                  const SizedBox(height: 15),

                  Row(
                    children: [
                      Expanded(
                        child: summaryCard(
                          'Total Spaces',
                          '${spaces.length}',
                          Icons.local_parking,
                          Colors.blue,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: summaryCard(
                          'Available',
                          '$available',
                          Icons.check_circle,
                          Colors.green,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  Row(
                    children: [
                      Expanded(
                        child: summaryCard(
                          'Occupied',
                          '$occupied',
                          Icons.directions_car,
                          Colors.orange,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: summaryCard(
                          'Active Bookings',
                          '$activeBookings',
                          Icons.book_online,
                          Colors.purple,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 25),

                  BookingStatisticsSection(
                    bookings: bookings,
                  ),

                  const SizedBox(height: 15),

                  // EXPORT PDF BUTTON
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        exportReportPdf(
                          context,
                          spaces,
                          bookings,
                        );
                      },
                      icon: const Icon(Icons.picture_as_pdf),
                      label: const Text('Export Report PDF'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: navy,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 25),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'Parking Spaces Management',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                            color: navy,
                          ),
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: () => addParkingSpace(context),
                        icon: const Icon(Icons.add),
                        label: const Text('Add Space'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: navy,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  ...spaces.map((space) {
                    final data = space.data();
                    final slotNumber = data['slotNumber'] ?? 'Unknown';
                    final status = data['status'] ?? 'Unknown';
                    final isAvailable = status == 'available';

                    return Card(
                      color: Colors.white,
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: isAvailable
                              ? Colors.green.shade100
                              : Colors.orange.shade100,
                          child: Icon(
                            Icons.local_parking,
                            color: isAvailable
                                ? Colors.green
                                : Colors.orange,
                          ),
                        ),
                        title: Text(
                          '$slotNumber',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: navy,
                          ),
                        ),
                        subtitle: Text(
                          '${data['location'] ?? 'Unknown'}\n'
                              'OMR ${data['pricePerHour'] ?? 0}/hour',
                        ),
                        isThreeLine: true,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              status.toString().toUpperCase(),
                              style: TextStyle(
                                color: isAvailable
                                    ? Colors.green
                                    : Colors.orange,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            IconButton(
                              tooltip: 'Change Status',
                              icon: const Icon(
                                Icons.edit,
                                color: navy,
                                size: 20,
                              ),
                              onPressed: () =>
                                  changeSpaceStatus(context, space),
                            ),
                            IconButton(
                              tooltip: 'Edit Details',
                              icon: const Icon(
                                Icons.edit_note,
                                color: Colors.blue,
                                size: 20,
                              ),
                              onPressed: () =>
                                  editParkingSpace(context, space),
                            ),
                            IconButton(
                              tooltip: 'Delete Space',
                              icon: const Icon(
                                Icons.delete,
                                color: Colors.red,
                                size: 20,
                              ),
                              onPressed: () =>
                                  deleteParkingSpace(context, space),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),

                  const SizedBox(height: 25),

                  BookingListSection(
                    bookings: bookings,
                    onBookingTap: (booking) {
                      showBookingDetails(context, booking);
                    },
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  // SUMMARY CARD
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
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              fontSize: 25,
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
}

// BOOKING STATISTICS & REPORTS
class BookingStatisticsSection extends StatelessWidget {
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> bookings;

  const BookingStatisticsSection({
    super.key,
    required this.bookings,
  });

  @override
  Widget build(BuildContext context) {
    final totalBookings = bookings.length;

    final activeBookings = bookings.where(
          (doc) => doc.data()['status'] == 'active',
    ).length;

    final cancelledBookings = bookings.where(
          (doc) => doc.data()['status'] == 'cancelled',
    ).length;

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('payments')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text('Error loading payment statistics.');
        }

        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final payments = snapshot.data!.docs;
        final totalPayments = payments.length;

        double totalRevenue = 0;

        for (final payment in payments) {
          final data = payment.data();
          final status = data['status']?.toString().toLowerCase();

          if (status == 'paid' || status == 'paid (demo)') {
            final amount = data['amount'];
            if (amount is num) {
              totalRevenue += amount.toDouble();
            }
          }
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Booking Statistics & Reports',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AdminDashboardPage.navy,
              ),
            ),
            const SizedBox(height: 15),
            Row(
              children: [
                Expanded(
                  child: statisticsCard(
                    'Total Bookings',
                    '$totalBookings',
                    Icons.book_online,
                    Colors.blue,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: statisticsCard(
                    'Active Bookings',
                    '$activeBookings',
                    Icons.check_circle,
                    Colors.green,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: statisticsCard(
                    'Cancelled Bookings',
                    '$cancelledBookings',
                    Icons.cancel,
                    Colors.red,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: statisticsCard(
                    'Total Payments',
                    '$totalPayments',
                    Icons.payment,
                    Colors.purple,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            statisticsCard(
              'Total Revenue',
              'OMR ${totalRevenue.toStringAsFixed(3)}',
              Icons.account_balance_wallet,
              Colors.teal,
            ),
          ],
        );
      },
    );
  }

  Widget statisticsCard(
      String title,
      String value,
      IconData icon,
      Color color,
      ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AdminDashboardPage.navy,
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

// ALL BOOKINGS WITH FILTERS
class BookingListSection extends StatefulWidget {
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> bookings;

  final Function(
      QueryDocumentSnapshot<Map<String, dynamic>>,
      ) onBookingTap;

  const BookingListSection({
    super.key,
    required this.bookings,
    required this.onBookingTap,
  });

  @override
  State<BookingListSection> createState() =>
      _BookingListSectionState();
}

class _BookingListSectionState extends State<BookingListSection> {
  String bookingFilter = 'All';

  String formatDate(dynamic value) {
    if (value is! Timestamp) return 'Not available';

    final date = value.toDate().toLocal();

    return '${date.year}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')} '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final sortedBookings = [...widget.bookings];

    sortedBookings.sort((a, b) {
      final aDate = a.data()['bookedAt'];
      final bDate = b.data()['bookedAt'];

      final aTime = aDate is Timestamp
          ? aDate.millisecondsSinceEpoch
          : 0;

      final bTime = bDate is Timestamp
          ? bDate.millisecondsSinceEpoch
          : 0;

      return bTime.compareTo(aTime);
    });

    final filteredBookings = sortedBookings.where((booking) {
      final status = (booking.data()['status'] ?? '')
          .toString()
          .toLowerCase();

      if (bookingFilter == 'Active') {
        return status == 'active';
      }

      if (bookingFilter == 'Cancelled') {
        return status == 'cancelled';
      }

      return true;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'All Bookings',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AdminDashboardPage.navy,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: ['All', 'Active', 'Cancelled'].map((filter) {
            return ChoiceChip(
              label: Text(filter),
              selected: bookingFilter == filter,
              onSelected: (_) {
                setState(() {
                  bookingFilter = filter;
                });
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        if (filteredBookings.isEmpty)
          Padding(
            padding: const EdgeInsets.all(18),
            child: Center(
              child: Text('No $bookingFilter bookings found.'),
            ),
          ),
        ...filteredBookings.map((booking) {
          final data = booking.data();
          final status = data['status'] ?? 'Unknown';
          final isActive =
              status.toString().toLowerCase() == 'active';
          final amount =
              data['pricePerHour'] ?? data['amount'] ?? 0;

          return Card(
            color: Colors.white,
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              contentPadding: const EdgeInsets.all(12),
              leading: Icon(
                Icons.receipt_long,
                color: isActive ? Colors.green : Colors.grey,
              ),
              title: Text(
                '${data['slotNumber'] ?? 'Unknown'}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AdminDashboardPage.navy,
                ),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Booking ID: ${booking.id}'),
                    Text('User ID: ${data['userId'] ?? 'Unknown'}'),
                    Text('Date: ${formatDate(data['bookedAt'])}'),
                    Text('Price per hour: OMR $amount'),
                    const SizedBox(height: 3),
                    Text(
                      'Status: ${status.toString().toUpperCase()}',
                      style: TextStyle(
                        color: isActive ? Colors.green : Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              onTap: () => widget.onBookingTap(booking),
              trailing: const Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: Colors.blueGrey,
              ),
            ),
          );
        }),
      ],
    );
  }
}