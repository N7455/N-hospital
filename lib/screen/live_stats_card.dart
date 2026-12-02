
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class LiveStatisticsScreen extends StatelessWidget {
  const LiveStatisticsScreen({super.key});

  static const Color backgroundColor = Color(0xFF080808);
  static const Color cardColor = Color(0xFF181818);

  // LIVE COLLECTION COUNT
  Stream<int> countStream(String collection) {
    return FirebaseFirestore.instance
        .collection(collection)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  // APPOINTMENT STATUS COUNT
  Stream<int> appointmentStatusStream(String status) {
    return FirebaseFirestore.instance
        .collection('appointments')
        .where('status', isEqualTo: status)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  // STATISTICS CARD
  Widget statCard({
    required String title,
    required String collection,
    required IconData icon,
    required Color color,
  }) {
    return StreamBuilder<int>(
      stream: countStream(collection),
      builder: (context, snapshot) {
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: color.withValues(alpha: 0.35),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 30),
              const SizedBox(height: 12),
              Text(
                snapshot.hasError
                    ? 'Error'
                    : snapshot.connectionState == ConnectionState.waiting
                        ? '...'
                        : '${snapshot.data ?? 0}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // APPOINTMENT STATUS CARD
  Widget statusCard({
    required String title,
    required String status,
    required Color color,
    required IconData icon,
  }) {
    return StreamBuilder<int>(
      stream: appointmentStatusStream(status),
      builder: (context, snapshot) {
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: color.withValues(alpha: 0.3),
            ),
          ),
          child: Row(
            children: [
              Icon(icon, color: color, size: 27),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 5),
              Text(
                snapshot.hasError
                    ? '!'
                    : '${snapshot.data ?? 0}',
                style: TextStyle(
                  color: color,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // RECENT APPOINTMENTS
  Widget recentAppointments() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('appointments')
          .limit(5)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text(
            'Unable to load appointments',
            style: TextStyle(color: Colors.redAccent),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(
              color: Colors.redAccent,
            ),
          );
        }

        final appointments = snapshot.data?.docs ?? [];

        if (appointments.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'No appointments available',
                style: TextStyle(color: Colors.white70),
              ),
            ),
          );
        }

        return Column(
          children: appointments.map((doc) {
            final data = doc.data();

            final patient =
                data['patientName'] ?? data['patient'] ?? 'Patient';

            final status = data['status'] ?? 'Waiting';
            final date = data['date'] ?? '';
            final time = data['time'] ?? '';

            final statusText = status.toString();

            final statusColor = statusText.toLowerCase() == 'approved'
                ? Colors.greenAccent
                : statusText.toLowerCase() == 'rejected'
                    ? Colors.redAccent
                    : Colors.orangeAccent;

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: Color(0xFF242A40),
                    child: Icon(
                      Icons.calendar_month,
                      color: Colors.blueAccent,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          patient.toString(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '$date  $time',
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        statusText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,

      appBar: AppBar(
        automaticallyImplyLeading: true,
        title: const Text('Live Statistics'),
        backgroundColor: backgroundColor,
        foregroundColor: Colors.white,
      ),

      body: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;

          final horizontalPadding = width < 400
              ? 12.0
              : width < 800
                  ? 20.0
                  : 30.0;

          final columns = width < 400
              ? 2
              : width < 700
                  ? 2
                  : width < 1100
                      ? 3
                      : 4;

          final contentWidth = width > 1200 ? 1200.0 : width;

          return Center(
            child: SizedBox(
              width: contentWidth,
              child: SingleChildScrollView(
                padding: EdgeInsets.all(horizontalPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Hospital Overview',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 6),

                    const Text(
                      'Real-time hospital data',
                      style: TextStyle(color: Colors.white70),
                    ),

                    const SizedBox(height: 22),

                    // RESPONSIVE STATISTICS GRID
                    GridView.count(
                      crossAxisCount: columns,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: width < 400
                          ? 1.12
                          : width < 700
                              ? 1.35
                              : 1.5,
                      children: [
                        statCard(
                          title: 'Total Patients',
                          collection: 'patients',
                          icon: Icons.people,
                          color: Colors.blueAccent,
                        ),
                        statCard(
                          title: 'Total Doctors',
                          collection: 'doctors',
                          icon: Icons.medical_services,
                          color: Colors.redAccent,
                        ),
                        statCard(
                          title: 'Appointments',
                          collection: 'appointments',
                          icon: Icons.calendar_month,
                          color: Colors.tealAccent,
                        ),
                        statCard(
                          title: 'Total Staff',
                          collection: 'staff',
                          icon: Icons.groups,
                          color: Colors.orangeAccent,
                        ),
                      ],
                    ),

                    const SizedBox(height: 28),

                    const Text(
                      'Appointment Status',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 14),

                    // RESPONSIVE STATUS GRID
                    GridView.count(
                      crossAxisCount: width < 600 ? 1 : 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: width < 400 ? 4.2 : 4.8,
                      children: [
                        statusCard(
                          title: 'Waiting',
                          status: 'Waiting',
                          color: Colors.orangeAccent,
                          icon: Icons.hourglass_empty,
                        ),
                        statusCard(
                          title: 'Pending (Old Records)',
                          status: 'Pending',
                          color: Colors.amberAccent,
                          icon: Icons.pending_actions,
                        ),
                        statusCard(
                          title: 'Approved',
                          status: 'Approved',
                          color: Colors.greenAccent,
                          icon: Icons.check_circle_outline,
                        ),
                        statusCard(
                          title: 'Rejected',
                          status: 'Rejected',
                          color: Colors.redAccent,
                          icon: Icons.cancel_outlined,
                        ),
                      ],
                    ),

                    const SizedBox(height: 28),

                    const Text(
                      'Recent Appointments',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 14),

                    recentAppointments(),

                    const SizedBox(height: 25),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
