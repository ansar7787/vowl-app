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
      flightShuttleBuilder: (
        flightContext,
        animation,
        flightDirection,
        fromHeroContext,
        toHeroContext,
      ) {
        final destination = flightDirection == HeroFlightDirection.push
            ? toHeroContext.widget
            : fromHeroContext.widget;
        return FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.center,
          child: SizedBox(
            width: MediaQuery.sizeOf(flightContext).width.clamp(240.0, 340.0),
            child: destination,
          ),
        );
      },
      child: Material(
        color: Colors.transparent,
        child: VowlBrandHeader(subtitle: title),
      ),
    );
  }
}
