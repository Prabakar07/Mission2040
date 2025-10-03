import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
class AgeFilterButton extends StatelessWidget {
  final String blackText;
  final String colouredText;
  final Color backgroundColor;
  final Color textColor;
  final VoidCallback onPressed;
  const AgeFilterButton({
    Key? key,
    required this.blackText,
    required this.colouredText,
    required this.backgroundColor,
    required this.textColor,
    required this.onPressed,
  }) : super(key: key);
  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        backgroundColor: backgroundColor,
        foregroundColor: textColor,
        padding: const EdgeInsets.symmetric(horizontal: 06, vertical: 0.0),
       minimumSize: const Size(50, 28),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: Colors.blueAccent.withOpacity(0.3)),
        ),
      ),
      child: RichText(
        text: TextSpan(
          children: [
            TextSpan(
              text: blackText,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.normal,
                color:  Colors.black,
              ),
            ),
            const TextSpan(
              text: ' ',
            ),
            TextSpan(
              text: colouredText,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}