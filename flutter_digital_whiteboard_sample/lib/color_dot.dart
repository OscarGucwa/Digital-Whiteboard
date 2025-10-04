import 'package:flutter/material.dart';

class ColorDot extends StatelessWidget{
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const ColorDot({
    super.key,
    required this.color, 
    required this.selected, 
    required this.onTap
  });


  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? Colors.black87 : Colors.black26,
              width: selected ? 1.5 : 1,
            ),
          ),
        ),
      ),
    );
  }
}