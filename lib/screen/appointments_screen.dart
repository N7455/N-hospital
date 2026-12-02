
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AppointmentsScreen extends StatefulWidget {
  const AppointmentsScreen({super.key});

  @override
  State<AppointmentsScreen> createState() =>
      _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> {
  final CollectionReference<Map<String, dynamic>> appointments =
      FirebaseFirestore.instance.collection('appointments');

  final CollectionReference<Map<String, dynamic>> notifications =
      FirebaseFirestore.instance.collection('notifications');

  final Color background = const Color(0xFF080808);
  final Color cardColor = const Color(0xFF181818);

  final _formKey = GlobalKey<FormState>();

  final patientController = TextEditingController();
  final phoneController = TextEditingController();
  final doctorController = TextEditingController();
  final departmentController = TextEditingController();
  final reasonController = TextEditingController();

  DateTime? selectedDate;
  TimeOfDay? selectedTime;

  @override
  void dispose() {
    patientController.dispose();
    phoneController.dispose();
    doctorController.dispose();
    departmentController.dispose();
    reasonController.dispose();
    super.dispose();
  }

  // SAVE NOTIFICATION
  Future<void> addNotification(
    String title,
    String message,
  ) async {
    try {
      await notifications.add({
        'title': title,
        'message': message,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Notification error: $e');
    }
  }

  // REGISTER APPOINTMENT
  Future<void> registerAppointment() async {
    if (!_formKey.currentState!.validate()) return;

    if (selectedDate == null || selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select appointment date and time'),
        ),
      );
      return;
    }

    final patient = patientController.text.trim();

    try {
      await appointments.add({
        'patientName': patient,
        'phone': phoneController.text.trim(),
        'doctorName': doctorController.text.trim(),
        'department': departmentController.text.trim(),
        'reason': reasonController.text.trim(),
        'date':
            '${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year}',
        'time': selectedTime!.format(context),
        'status': 'Waiting',
        'createdAt': FieldValue.serverTimestamp(),
      });

      await addNotification(
        'New Appointment',
        '$patient appointment is waiting for approval.',
      );

      if (!mounted) return;

      Navigator.pop(context);

      clearForm();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Appointment registered successfully!'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Registration failed: $e')),
      );
    }
  }

  void clearForm() {
    patientController.clear();
    phoneController.clear();
    doctorController.clear();
    departmentController.clear();
    reasonController.clear();

    selectedDate = null;
    selectedTime = null;
  }

  // SELECT DATE
  Future<void> selectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(
        const Duration(days: 365),
      ),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Colors.redAccent,
              surface: Color(0xFF181818),
            ),
          ),
          child: child!,
        );
      },
    );

    if (date != null && mounted) {
      setState(() {
        selectedDate = date;
      });
    }
  }

  // SELECT TIME
  Future<void> selectTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Colors.redAccent,
              surface: Color(0xFF181818),
            ),
          ),
          child: child!,
        );
      },
    );

    if (time != null && mounted) {
      setState(() {
        selectedTime = time;
      });
    }
  }

  // APPOINTMENT STATUS
  Future<void> updateStatus(
    String id,
    Map<String, dynamic> data,
    String status,
  ) async {
    try {
      await appointments.doc(id).update({
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      final patient =
          (data['patientName'] ?? 'Patient').toString();

      await addNotification(
        'Appointment $status',
        '$patient appointment has been $status.',
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Appointment $status successfully'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Status update failed: $e')),
      );
    }
  }

  // DELETE APPOINTMENT
  Future<void> deleteAppointment(
    String id,
    Map<String, dynamic> data,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: cardColor,
          title: const Text(
            'Delete Appointment?',
            style: TextStyle(color: Colors.white),
          ),
          content: const Text(
            'Are you sure you want to delete this appointment?',
            style: TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, true),
              child: const Text(
                'Delete',
                style: TextStyle(color: Colors.redAccent),
              ),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    try {
      await appointments.doc(id).delete();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Appointment deleted successfully'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Delete failed: $e')),
      );
    }
  }

  // REGISTER FORM
  void showRegisterForm() {
    clearForm();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(22),
        ),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 22,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Register Appointment',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 20),

                      buildField(
                        patientController,
                        'Patient Name',
                        Icons.person,
                      ),

                      buildField(
                        phoneController,
                        'Phone Number',
                        Icons.phone,
                        keyboardType: TextInputType.phone,
                      ),

                      buildField(
                        doctorController,
                        'Doctor Name',
                        Icons.medical_services,
                      ),

                      buildField(
                        departmentController,
                        'Department',
                        Icons.local_hospital,
                      ),

                      buildField(
                        reasonController,
                        'Appointment Reason',
                        Icons.description,
                      ),

                      const SizedBox(height: 12),

                      // DATE BUTTON
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            await selectDate();
                            setSheetState(() {});
                          },
                          icon: const Icon(Icons.calendar_month),
                          label: Text(
                            selectedDate == null
                                ? 'Select Appointment Date'
                                : '${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year}',
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.all(15),
                          ),
                        ),
                      ),

                      const SizedBox(height: 10),

                      // TIME BUTTON
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            await selectTime();
                            setSheetState(() {});
                          },
                          icon: const Icon(Icons.access_time),
                          label: Text(
                            selectedTime == null
                                ? 'Select Appointment Time'
                                : selectedTime!.format(context),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.all(15),
                          ),
                        ),
                      ),

                      const SizedBox(height: 18),

                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: registerAppointment,
                          icon: const Icon(Icons.save),
                          label: const Text('Register Appointment'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.redAccent,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.all(15),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  // INPUT FIELD
  Widget buildField(
    TextEditingController controller,
    String label,
    IconData icon, {
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        style: const TextStyle(color: Colors.white),
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return 'Please enter $label';
          }

          return null;
        },
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.white70),
          prefixIcon: Icon(icon, color: Colors.redAccent),
          filled: true,
          fillColor: const Color(0xFF252525),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.white12),
          ),
        ),
      ),
    );
  }

  // STATUS COLOR
  Color getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return Colors.greenAccent;
      case 'rejected':
        return Colors.redAccent;
      case 'waiting':
      case 'pending':
        return Colors.orangeAccent;
      default:
        return Colors.blueAccent;
    }
  }

  // APPOINTMENT CARD
  Widget appointmentCard(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();

    final patient =
        (data['patientName'] ?? 'Not provided').toString();

    final phone =
        (data['phone'] ?? 'Not provided').toString();

    final doctor =
        (data['doctorName'] ?? 'Not assigned').toString();

    final department =
        (data['department'] ?? 'Not provided').toString();

    final date =
        (data['date'] ?? 'Not provided').toString();

    final time =
        (data['time'] ?? 'Not provided').toString();

    final reason =
        (data['reason'] ?? 'Not provided').toString();

    final status =
        (data['status'] ?? 'Waiting').toString();

    final waiting = status.toLowerCase() == 'waiting' ||
        status.toLowerCase() == 'pending';

    return Card(
      color: cardColor,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: const BorderSide(color: Colors.white12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  backgroundColor: Color(0xFF242A40),
                  child: Icon(
                    Icons.person,
                    color: Colors.blueAccent,
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Text(
                    patient,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                PopupMenuButton<String>(
                  color: cardColor,
                  icon: const Icon(
                    Icons.more_vert,
                    color: Colors.white,
                  ),
                  onSelected: (value) {
                    if (value == 'delete') {
                      deleteAppointment(doc.id, data);
                    } else if (value == 'waiting') {
                      updateStatus(doc.id, data, 'Waiting');
                    }
                  },
                  itemBuilder: (context) => [
                    if (!waiting)
                      const PopupMenuItem(
                        value: 'waiting',
                        child: Text(
                          'Move to Waiting',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text(
                        'Delete Appointment',
                        style: TextStyle(color: Colors.redAccent),
                      ),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 15),

            detailRow(Icons.phone, 'Phone', phone),
            detailRow(Icons.medical_services, 'Doctor', doctor),
            detailRow(Icons.local_hospital, 'Department', department),
            detailRow(Icons.calendar_month, 'Date', date),
            detailRow(Icons.access_time, 'Time', time),
            detailRow(Icons.description, 'Reason', reason),

            const SizedBox(height: 12),

            Row(
              children: [
                const Text(
                  'Status: ',
                  style: TextStyle(color: Colors.white70),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: getStatusColor(status).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    status,
                    style: TextStyle(
                      color: getStatusColor(status),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),

            if (waiting) ...[
              const SizedBox(height: 15),

              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => updateStatus(
                        doc.id,
                        data,
                        'Approved',
                      ),
                      icon: const Icon(Icons.check),
                      label: const Text('Approve'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),

                  const SizedBox(width: 10),

                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => updateStatus(
                        doc.id,
                        data,
                        'Rejected',
                      ),
                      icon: const Icon(Icons.close),
                      label: const Text('Reject'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget detailRow(
    IconData icon,
    String label,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        children: [
          Icon(icon, color: Colors.blueAccent, size: 18),
          const SizedBox(width: 10),
          Text(
            '$label: ',
            style: const TextStyle(color: Colors.white70),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget summaryCard(
    String title,
    int count,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 13),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withValues(alpha: 0.4),
        ),
      ),
      child: Column(
        children: [
          Text(
            '$count',
            style: TextStyle(
              color: color,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,

      appBar: AppBar(
        title: const Text('Appointment Management'),
        backgroundColor: background,
        foregroundColor: Colors.white,
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: showRegisterForm,
        backgroundColor: Colors.redAccent,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Register Appointment'),
      ),

      body: StreamBuilder<
          QuerySnapshot<Map<String, dynamic>>>(
        stream: appointments.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Firebase Error:\n${snapshot.error}',
                  style: const TextStyle(color: Colors.redAccent),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: Colors.redAccent,
              ),
            );
          }

          final docs = snapshot.data?.docs ?? [];

          final waitingCount = docs.where((doc) {
            final status = (doc.data()['status'] ?? 'Waiting')
                .toString()
                .toLowerCase();

            return status == 'waiting' || status == 'pending';
          }).length;

          final approvedCount = docs.where((doc) {
            return (doc.data()['status'] ?? '')
                    .toString()
                    .toLowerCase() ==
                'approved';
          }).length;

          final rejectedCount = docs.where((doc) {
            return (doc.data()['status'] ?? '')
                    .toString()
                    .toLowerCase() ==
                'rejected';
          }).length;

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: summaryCard(
                        'Total',
                        docs.length,
                        Colors.blueAccent,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: summaryCard(
                        'Waiting',
                        waitingCount,
                        Colors.orangeAccent,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: summaryCard(
                        'Approved',
                        approvedCount,
                        Colors.greenAccent,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: summaryCard(
                        'Rejected',
                        rejectedCount,
                        Colors.redAccent,
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: docs.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.calendar_month,
                              color: Colors.white38,
                              size: 60,
                            ),
                            SizedBox(height: 12),
                            Text(
                              'No Appointments Found',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 17,
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Tap + to register a new appointment',
                              style: TextStyle(
                                color: Colors.white38,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(
                          14, 5, 14, 90,
                        ),
                        itemCount: docs.length,
                        itemBuilder: (context, index) {
                          return appointmentCard(docs[index]);
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
