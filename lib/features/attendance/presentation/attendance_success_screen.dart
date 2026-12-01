import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';

class AttendanceSuccessScreen extends StatelessWidget {
  final String className;
  final int total;

  const AttendanceSuccessScreen({super.key, required this.className, required this.total});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary, shape: BoxShape.circle),
                child: const Icon(Icons.check, color: Colors.white, size: 48),
              ),
              const SizedBox(height: 24),
              Text('Attendance Submitted Successfully', textAlign: TextAlign.center, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary)),
              const SizedBox(height: 10),
              const Text(
                'Attendance has been taken, click the button below to return to the home screen',
                textAlign: TextAlign.center,
                style: TextStyle(color: kGreyColor),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => context.go(Routes.home),
                  child: const Text('Back to Homepage'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
