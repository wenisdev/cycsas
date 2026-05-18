import 'package:flutter/material.dart';

PreferredSizeWidget buildLogoAppBar({
  required String title,
  List<Widget>? actions,
}) {
  return AppBar(
    title: Text(title),
    leading: Padding(
      padding: const EdgeInsets.all(8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Image.asset(
          'lib/images/logo.jpg',
          fit: BoxFit.cover,
        ),
      ),
    ),
    actions: actions,
  );
}
