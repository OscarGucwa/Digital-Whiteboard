import 'package:flutter/material.dart';

//interface between arrows and shapes
abstract class Connectable{
  List<Offset> getAnchorPoints();
  Offset getClosestAnchor(Offset mouse);
}