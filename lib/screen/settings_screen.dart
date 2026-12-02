import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF080808),
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: const Color(0xFF080808),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _sectionTitle('Hospital Settings'),
          _settingTile(
            Icons.local_hospital,
            'Hospital Name',
            'N Hospital',
          ),
          _settingTile(
            Icons.palette_outlined,
            'App Theme',
            'Dark Theme',
          ),
          _settingTile(
            Icons.info_outline,
            'App Version',
            '1.0.0',
          ),
          const SizedBox(height: 25),

          _sectionTitle('Account Settings'),
          _settingTile(
            Icons.email_outlined,
            'Login Email',
            FirebaseAuth.instance.currentUser?.email ??
                'Not available',
          ),
          _settingTile(
            Icons.security_outlined,
            'Authentication',
            'Firebase Authentication',
          ),
          const SizedBox(height: 25),

          _sectionTitle('About'),
          _settingTile(
            Icons.medical_services_outlined,
            'Application',
            'Hospital Management System',
          ),
          _settingTile(
            Icons.school_outlined,
            'Project',
            'MCA Project',
          ),

          const SizedBox(height: 30),

          const Center(
            child: Text(
              'N Hospital Management System',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Center(
            child: Text(
              'Designed for Hospital Management',
              style: TextStyle(
                color: Colors.blue,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: const TextStyle(
          color: Colors.blue,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _settingTile(
    IconData icon,
    String title,
    String subtitle,
  ) {
    return Card(
      color: const Color(0xFF151515),
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Icon(icon, color: Colors.redAccent),
        title: Text(
          title,
          style: const TextStyle(color: Colors.white),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(color: Colors.grey),
        ),
      ),
    );
  }
}