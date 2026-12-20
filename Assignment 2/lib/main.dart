// Assignment 2 - Student Card App
// CSC303 Mobile Application Development
// Student: Rahim Ahmad
// Registration No: SP24-BCS-143
// BSCS Semester 6th, Section A
// COMSATS University Vehari Campus

import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Student Card App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.indigo,
      ),
      home: const StudentCardPage(),
    );
  }
}

class StudentCardPage extends StatelessWidget {
  const StudentCardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Student Card'),
        centerTitle: true,
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              Color(0xFFE8EAF6),
              Color(0xFFF5F7FF),
            ],
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: <Widget>[
              const SizedBox(height: 12),

              // ---------------- Student ID Card ----------------
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: <Color>[
                      Color(0xFF1A237E),
                      Color(0xFF3949AB),
                      Color(0xFF00ACC1),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: const <BoxShadow>[
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 16,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: <Widget>[
                      // University name
                      const Text(
                        'COMSATS University',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Vehari Campus',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 15,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.amber,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'STUDENT ID CARD',
                          style: TextStyle(
                            color: Color(0xFF1A237E),
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Student photo from assets/student.jpg.
                      // If the photo cannot be loaded, the initials
                      // avatar (RA) is shown as a fallback.
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white,
                            width: 3,
                          ),
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            'assets/student.jpg',
                            width: 110,
                            height: 110,
                            fit: BoxFit.cover,
                            errorBuilder: (
                              BuildContext context,
                              Object error,
                              StackTrace? stackTrace,
                            ) {
                              return const CircleAvatar(
                                radius: 55,
                                backgroundColor: Colors.white,
                                child: Text(
                                  'RA',
                                  style: TextStyle(
                                    color: Color(0xFF1A237E),
                                    fontSize: 40,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Student name
                      const Text(
                        'Rahim Ahmad',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'SP24-BCS-143',
                        style: TextStyle(
                          color: Colors.amber,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 18),
                      const Divider(color: Colors.white38),
                      const SizedBox(height: 8),

                      // Information rows with icons
                      const _InfoRow(
                        icon: Icons.school,
                        label: 'Department',
                        value: 'Computer Science',
                      ),
                      const _InfoRow(
                        icon: Icons.menu_book,
                        label: 'Program',
                        value: 'BS Computer Science',
                      ),
                      const _InfoRow(
                        icon: Icons.calendar_month,
                        label: 'Semester',
                        value: '6th',
                      ),
                      const _InfoRow(
                        icon: Icons.groups,
                        label: 'Section',
                        value: 'A',
                      ),
                      const _InfoRow(
                        icon: Icons.badge,
                        label: 'Registration No',
                        value: 'SP24-BCS-143',
                      ),
                      const _InfoRow(
                        icon: Icons.email,
                        label: 'Email',
                        value: 'rahim.ahmad@student.comsats.edu.pk',
                      ),
                      const _InfoRow(
                        icon: Icons.location_on,
                        label: 'Campus',
                        value: 'COMSATS University Vehari Campus',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Small note below the card
              const Text(
                'CSC303 - Mobile Application Development\n'
                'Assignment 2: Student Card App',
                style: TextStyle(
                  color: Colors.indigo,
                  fontSize: 14,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}

// One information row: icon + label on the left, value on the right.
class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, color: Colors.amber, size: 22),
          const SizedBox(width: 12),
          SizedBox(
            width: 118,
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
