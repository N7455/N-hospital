import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class BillingScreen extends StatefulWidget {
  const BillingScreen({super.key});

  @override
  State<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends State<BillingScreen> {
  final patientController = TextEditingController();
  final amountController = TextEditingController();
  final descriptionController = TextEditingController();

  String paymentMethod = 'Cash';
  String paymentStatus = 'Unpaid';

  final CollectionReference bills =
      FirebaseFirestore.instance.collection('billing');

  Future<void> addBill() async {
    if (patientController.text.trim().isEmpty ||
        amountController.text.trim().isEmpty ||
        descriptionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all fields')),
      );
      return;
    }

    if (double.tryParse(amountController.text.trim()) == null ||
        double.parse(amountController.text.trim()) <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid amount')),
      );
      return;
    }

    try {
      await bills.add({
        'patient': patientController.text.trim(),
        'amount': double.parse(amountController.text.trim()),
        'description': descriptionController.text.trim(),
        'paymentMethod': paymentMethod,
        'status': paymentStatus,
        'createdAt': FieldValue.serverTimestamp(),
      });

      patientController.clear();
      amountController.clear();
      descriptionController.clear();

      setState(() {
        paymentMethod = 'Cash';
        paymentStatus = 'Unpaid';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bill added successfully')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  Future<void> updateStatus(String id, String status) async {
    await bills.doc(id).update({'status': status});
  }

  Future<void> deleteBill(String id) async {
    await bills.doc(id).delete();
  }

  Future<void> confirmDelete(String id) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF181818),
        title: const Text(
          'Delete Bill',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'Are you sure you want to delete this bill?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );

    if (result == true) {
      await deleteBill(id);
    }
  }

  @override
  void dispose() {
    patientController.dispose();
    amountController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF080808),
      appBar: AppBar(
        title: const Text('Billing Management'),
        backgroundColor: const Color(0xFF080808),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Create New Bill',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 20),

          field('Patient Name', patientController),
          field('Amount', amountController,
              keyboardType: TextInputType.number),
          field('Description', descriptionController),

          const SizedBox(height: 10),

          DropdownButtonFormField<String>(
            initialValue: paymentMethod,
            dropdownColor: const Color(0xFF222222),
            style: const TextStyle(color: Colors.white),
            decoration: decoration('Payment Method'),
            items: ['Cash', 'UPI', 'Card', 'Other'].map((m) {
              return DropdownMenuItem(
                value: m,
                child: Text(m),
              );
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() => paymentMethod = value);
              }
            },
          ),

          const SizedBox(height: 15),

          DropdownButtonFormField<String>(
            initialValue: paymentStatus,
            dropdownColor: const Color(0xFF222222),
            style: const TextStyle(color: Colors.white),
            decoration: decoration('Payment Status'),
            items: ['Unpaid', 'Paid'].map((s) {
              return DropdownMenuItem(
                value: s,
                child: Text(s),
              );
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() => paymentStatus = value);
              }
            },
          ),

          const SizedBox(height: 20),

          ElevatedButton.icon(
            onPressed: addBill,
            icon: const Icon(Icons.receipt_long),
            label: const Text('Add Bill'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.all(16),
            ),
          ),

          const SizedBox(height: 30),

          const Text(
            'Billing Records',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 15),

          StreamBuilder<QuerySnapshot>(
            stream: bills.orderBy(
              'createdAt',
              descending: true,
            ).snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Text(
                  'Error: ${snapshot.error}',
                  style: const TextStyle(color: Colors.red),
                );
              }

              if (snapshot.connectionState ==
                  ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              final data = snapshot.data!.docs;

              if (data.isEmpty) {
                return const Text(
                  'No billing records found',
                  style: TextStyle(color: Colors.white70),
                );
              }

              return Column(
                children: data.map((doc) {
                  final bill = doc.data() as Map<String, dynamic>;
                  final status = bill['status'] ?? 'Unpaid';

                  return Card(
                    color: const Color(0xFF181818),
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.receipt,
                                color: Colors.blueAccent,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  bill['patient'] ?? '',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                  ),
                                ),
                              ),
                              IconButton(
                                onPressed: () =>
                                    confirmDelete(doc.id),
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.redAccent,
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 8),

                          Text(
                            'Amount: ₹${bill['amount']}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                            ),
                          ),

                          Text(
                            'Description: ${bill['description']}',
                            style: const TextStyle(
                              color: Colors.white70,
                            ),
                          ),

                          Text(
                            'Method: ${bill['paymentMethod']}',
                            style: const TextStyle(
                              color: Colors.white70,
                            ),
                          ),

                          const SizedBox(height: 12),

                          DropdownButtonFormField<String>(
                            initialValue: status,
                            dropdownColor: const Color(0xFF222222),
                            style: const TextStyle(color: Colors.white),
                            decoration: decoration('Status'),
                            items: ['Paid', 'Unpaid'].map((s) {
                              return DropdownMenuItem(
                                value: s,
                                child: Text(s),
                              );
                            }).toList(),
                            onChanged: (value) {
                              if (value != null) {
                                updateStatus(doc.id, value);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget field(
    String label,
    TextEditingController controller, {
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        style: const TextStyle(color: Colors.white),
        decoration: decoration(label),
      ),
    );
  }

  InputDecoration decoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.white70),
      filled: true,
      fillColor: const Color(0xFF181818),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      enabledBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Colors.white24),
        borderRadius: BorderRadius.circular(12),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Colors.redAccent),
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }
}