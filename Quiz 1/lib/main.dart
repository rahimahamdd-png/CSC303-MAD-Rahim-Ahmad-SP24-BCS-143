// Quiz 1 - Basic Flutter UI Widgets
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
      title: 'Student Registration Form',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: const RegistrationFormPage(),
    );
  }
}

class RegistrationFormPage extends StatefulWidget {
  const RegistrationFormPage({super.key});

  @override
  State<RegistrationFormPage> createState() => _RegistrationFormPageState();
}

class _RegistrationFormPageState extends State<RegistrationFormPage> {
  // Controllers for the two TextFields (pre-filled with student details).
  final TextEditingController _nameController =
      TextEditingController(text: 'Rahim Ahmad');
  final TextEditingController _regController =
      TextEditingController(text: 'SP24-BCS-143');

  // Radio button value: only one gender can be selected at a time.
  String _gender = 'Male';

  // Checkbox values: both hobbies can be selected together.
  bool _reading = true;
  bool _sports = false;

  // Option List (ChoiceChips): only one study mode can be selected.
  String _studyMode = 'On Campus';
  final List<String> _studyModes = <String>[
    'On Campus',
    'Online',
    'Hybrid',
  ];

  // Selection List (ListTiles with a check mark): multiple courses
  // can be selected at the same time.
  final List<String> _courses = <String>[
    'Mobile Application Development',
    'Database Systems',
    'Artificial Intelligence',
  ];
  final Set<String> _selectedCourses = <String>{
    'Mobile Application Development',
  };

  // Dropdown value.
  String _department = 'CS';
  final List<String> _departments = <String>['CS', 'IT', 'SE', 'AI'];

  @override
  void dispose() {
    _nameController.dispose();
    _regController.dispose();
    super.dispose();
  }

  // Simple button action: shows a small message at the bottom.
  void _simpleButtonPressed() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Simple button pressed!'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  // Submit button action: shows all entered values in a dialog.
  void _submitForm() {
    final String hobbies = <String>[
      if (_reading) 'Reading',
      if (_sports) 'Sports',
    ].join(', ');

    final String courses = _selectedCourses.isEmpty
        ? 'None selected'
        : _selectedCourses.join('\n');

    showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Registration Details'),
          content: SingleChildScrollView(
            child: Text(
              'Student Name: ${_nameController.text}\n'
              'Registration No: ${_regController.text}\n'
              'Gender: $_gender\n'
              'Hobbies: ${hobbies.isEmpty ? 'None selected' : hobbies}\n'
              'Study Mode: $_studyMode\n'
              'Selected Courses:\n$courses\n'
              'Department: $_department',
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quiz 1 - Basic UI Widgets'),
      ),
      // Center + Column, wrapped in a scroll view so the form
      // does not overflow on small screens.
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              // Heading
              const Center(
                child: Text(
                  'Student Registration Form',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // TextField: student name
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Student Name',
                  hintText: 'Enter your name',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),

              // TextField: registration number
              TextField(
                controller: _regController,
                decoration: const InputDecoration(
                  labelText: 'Registration Number',
                  hintText: 'Enter registration number',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),

              // Radio buttons: gender (only one selection)
              const Text(
                'Gender',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              RadioGroup<String>(
                groupValue: _gender,
                onChanged: (String? value) {
                  setState(() {
                    _gender = value!;
                  });
                },
                child: const Column(
                  children: <Widget>[
                    RadioListTile<String>(
                      title: Text('Male'),
                      value: 'Male',
                    ),
                    RadioListTile<String>(
                      title: Text('Female'),
                      value: 'Female',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              // Checkboxes: hobbies (multiple selections allowed)
              const Text(
                'Hobbies',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              CheckboxListTile(
                title: const Text('Reading'),
                value: _reading,
                onChanged: (bool? value) {
                  setState(() {
                    _reading = value ?? false;
                  });
                },
              ),
              CheckboxListTile(
                title: const Text('Sports'),
                value: _sports,
                onChanged: (bool? value) {
                  setState(() {
                    _sports = value ?? false;
                  });
                },
              ),
              const SizedBox(height: 12),

              // Option List: ChoiceChips (only one selection)
              const Text(
                'Study Mode (Option List)',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: _studyModes.map((String mode) {
                  return ChoiceChip(
                    label: Text(mode),
                    selected: _studyMode == mode,
                    onSelected: (bool selected) {
                      setState(() {
                        _studyMode = mode;
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              // Selection List: selectable ListTiles
              // (multiple selections allowed)
              const Text(
                'Select Courses (Selection List)',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              ..._courses.map((String course) {
                final bool isSelected = _selectedCourses.contains(course);
                return ListTile(
                  title: Text(course),
                  trailing: isSelected
                      ? const Icon(Icons.check_circle, color: Colors.green)
                      : const Icon(Icons.circle_outlined),
                  selected: isSelected,
                  onTap: () {
                    setState(() {
                      if (isSelected) {
                        _selectedCourses.remove(course);
                      } else {
                        _selectedCourses.add(course);
                      }
                    });
                  },
                );
              }),
              const SizedBox(height: 12),

              // Dropdown: department
              const Text(
                'Department',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _department,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                ),
                items: _departments.map((String dept) {
                  return DropdownMenuItem<String>(
                    value: dept,
                    child: Text(dept),
                  );
                }).toList(),
                onChanged: (String? value) {
                  setState(() {
                    _department = value!;
                  });
                },
              ),
              const SizedBox(height: 24),

              // Simple button
              Center(
                child: ElevatedButton(
                  onPressed: _simpleButtonPressed,
                  child: const Text('Click Me'),
                ),
              ),
              const SizedBox(height: 12),

              // Submit button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _submitForm,
                  child: const Text('Submit'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
