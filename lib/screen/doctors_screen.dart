import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class DoctorsScreen extends StatefulWidget {
  const DoctorsScreen({super.key});

  @override
  State<DoctorsScreen> createState() => _DoctorsScreenState();
}

class _DoctorsScreenState extends State<DoctorsScreen> {
  final nameController = TextEditingController();
  final specializationController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();

  String department = 'Cardiology';

  final CollectionReference doctors =
      FirebaseFirestore.instance.collection('doctors');

  Future<void> addDoctor() async {
    if (nameController.text.trim().isEmpty ||
        specializationController.text.trim().isEmpty ||
        emailController.text.trim().isEmpty ||
        phoneController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Fill all fields')),
      );
      return;
    }

    try {
      await doctors.add({
        'name': nameController.text.trim(),
        'specialization': specializationController.text.trim(),
        'email': emailController.text.trim(),
        'phone': phoneController.text.trim(),
        'department': department,
        'createdAt': FieldValue.serverTimestamp(),
      });

      nameController.clear();
      specializationController.clear();
      emailController.clear();
      phoneController.clear();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Doctor added successfully')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  Future<void> deleteDoctor(String id) async {
    await doctors.doc(id).delete();
  }

  @override
  void dispose() {
    nameController.dispose();
    specializationController.dispose();
    emailController.dispose();
    phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF080808),
      appBar: AppBar(
        title: const Text('Doctors'),
        backgroundColor: const Color(0xFF080808),
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            field('Doctor Name', nameController),
            field('Specialization', specializationController),
            field('Email', emailController),
            field('Phone', phoneController),

            DropdownButtonFormField<String>(
              initialValue: department,
              dropdownColor: const Color(0xFF222222),
              style: const TextStyle(color: Colors.white),
              decoration: decoration('Department'),
              items: [
                'Cardiology',
                'Neurology',
                'Orthopedics',
                'General Medicine',
                'Pediatrics',
                'Emergency',
                'Dermatology',
                'Other'
              ].map((d) {
                return DropdownMenuItem(
                  value: d,
                  child: Text(d),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    department = value;
                  });
                }
              },
            ),

            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: addDoctor,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.all(16),
              ),
              child: const Text('Add Doctor'),
            ),

            const SizedBox(height: 25),

            const Text(
              'Doctor Records',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            StreamBuilder<QuerySnapshot>(
              stream: doctors.orderBy(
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
                    'No doctors added',
                    style: TextStyle(color: Colors.white70),
                  );
                }

                return Column(
                  children: data.map((doc) {
                    final doctor =
                        doc.data() as Map<String, dynamic>;

                    return Card(
                      color: const Color(0xFF181818),
                      child: ListTile(
                        title: Text(
                          doctor['name'] ?? '',
                          style: const TextStyle(color: Colors.white),
                        ),
                        subtitle: Text(
                          '${doctor['specialization']} | ${doctor['department']} | ${doctor['phone']}',
                          style: const TextStyle(
                            color: Colors.white70,
                          ),
                        ),
                        trailing: IconButton(
                          icon: const Icon(
                            Icons.delete,
                            color: Colors.redAccent,
                          ),
                          onPressed: () => deleteDoctor(doc.id),
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget field(String label, TextEditingController controller) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: TextField(
        controller: controller,
        style: const TextStyle(color: Colors.white),
        decoration: decoration(label),
      )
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