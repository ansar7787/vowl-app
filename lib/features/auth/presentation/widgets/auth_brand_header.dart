import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_brand_badge.dart';

/// Shared Auth brand header wrapping [VowlBrandHeader] inside a smooth [Hero]
/// transition across Login, Sign Up, and Forgot Password.
class AuthBrandHeader extends StatelessWidget {
  /// Concise screen prompt shown below the `[ 🦉 ] Vowl` lockup.
  final String title;

  const AuthBrandHeader({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Hero(
      tag: 'auth_title',
      child: Material(
        color: Colors.transparent,
        child: VowlBrandHeader(subtitle: title),
      ),
    );
  }
}
