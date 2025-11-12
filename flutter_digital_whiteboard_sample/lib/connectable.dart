import 'package:flutter/material.dart';

//interface between arrows and shapes
abstract class Connectable {
  List<Offset> getAnchorPoints();
  Offset closestAnchor(Offset p) {
    final a = getAnchorPoints();
    a.sort((x, y) => (x - p).distance.compareTo((y - p).distance));
    return a.first;
  }
}

//registry for connectable 
class Connectables {
  static final Connectables I = Connectables._();
  Connectables._();

  final Map<String, Connectable> _byId = {};
  void register(String id, Connectable c) => _byId[id] = c;
  void unregister(String id) => _byId.remove(id);
  Connectable? get(String id) => _byId[id];

  // Find the nearest anchor to `probe`. Optionally exclude a shape (e.g., the one you're dragging from).
  AnchorHit? nearestAnchor(Offset probe, {String? excludeId}) {
    AnchorHit? best;
    _byId.forEach((id, c) {
      if (excludeId != null && id == excludeId) return;
      for (final a in c.getAnchorPoints()) {
        final d = (a - probe).distance;
        if (best == null || d < best!.distance) {
          best = AnchorHit(id: id, anchor: a, distance: d);
        }
      }
    });
    return best;
  }
}

class AnchorHit {
  final String id;
  final Offset anchor;
  final double distance;
  AnchorHit({required this.id, required this.anchor, required this.distance});
}