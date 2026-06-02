// Placeholder shown in the scene area when no plan has been loaded.

import 'package:flutter/material.dart';

class EmptyScene extends StatelessWidget {
  const EmptyScene({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.grey.shade50,
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.movie_creation_outlined,
            size: 56,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 8),
          Text(
            'No plan yet',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
          ),
          const SizedBox(height: 4),
          Text(
            'Type a prompt and click Generate',
            style: TextStyle(color: Colors.grey.shade500, fontSize: 11),
          ),
        ],
      ),
    );
  }
}
