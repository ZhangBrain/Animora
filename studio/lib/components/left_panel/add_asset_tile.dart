// The "+" tile at the bottom of the asset list. Tapping it triggers
// the parent's onAdd (which usually calls AssetsController.add).

import 'package:flutter/material.dart';

class AddAssetTile extends StatelessWidget {
  final VoidCallback onTap;

  const AddAssetTile({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        height: 44,
        decoration: BoxDecoration(
          color: Colors.indigo.shade50,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: Colors.indigo.shade200),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add, size: 18, color: Colors.indigo.shade700),
            const SizedBox(width: 6),
            Text(
              'Add asset',
              style: TextStyle(
                color: Colors.indigo.shade700,
                fontWeight: FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
