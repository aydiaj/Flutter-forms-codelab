import 'package:flutter/material.dart';

class ResultPage extends StatelessWidget {
  final String name;
  final String email;
  final String? comment;
  final String phone;

  const ResultPage({
    super.key,
    required this.name,
    required this.email,
    required this.phone,
    this.comment = '',
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('RESULT')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              style: Theme.of(context).textTheme.titleLarge!.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
            Text(
              email,
              style: Theme.of(context).textTheme.titleSmall!.copyWith(
                fontWeight: FontWeight.normal,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 20),
            Text(phone),
            Text(comment ?? ''),
          ],
        ),
      ),
    );
  }
}
