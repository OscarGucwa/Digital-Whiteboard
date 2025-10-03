const Map<String, dynamic> testLine1 = <String, dynamic>{
  'type': 'StraightLine',
  'startPoint': <String, dynamic>{
    'dx': 68.94337550070736,
    'dy': 62.05980083656557
  },
  'endPoint': <String, dynamic>{
    'dx': 277.1373386828114,
    'dy': 277.32029957032194
  },
  'paint': <String, dynamic>{
    'blendMode': 3,
    'color': 4294198070,
    'filterQuality': 3,
    'invertColors': false,
    'isAntiAlias': false,
    'strokeCap': 1,
    'strokeJoin': 1,
    'strokeWidth': 4.0,
    'style': 1
  }
};

const Map<String, dynamic> testLine2 = <String, dynamic>{
  'type': 'StraightLine',
  'startPoint': <String, dynamic>{
    'dx': 106.35164817830423,
    'dy': 255.9575653134524
  },
  'endPoint': <String, dynamic>{
    'dx': 292.76034659254094,
    'dy': 92.125586665872
  },
  'paint': <String, dynamic>{
    'blendMode': 3,
    'color': 4294198070,
    'filterQuality': 3,
    'invertColors': false,
    'isAntiAlias': false,
    'strokeCap': 1,
    'strokeJoin': 1,
    'strokeWidth': 4.0,
    'style': 1
  }
};

const List<Map<String, dynamic>> tData = [
  {
    'type': 'SimpleLine',
    'points': [
      {'dx': 50.0, 'dy': 50.0},
      {'dx': 150.0, 'dy': 150.0},
    ],
    'paint': {
      'color': 0xFF000000,
      'strokeWidth': 4.0,
      'style': 1,
    },
  },
  {
    'type': 'Eraser',
    'points': [
      {'dx': 200.0, 'dy': 200.0},
      {'dx': 250.0, 'dy': 250.0},
    ],
    'paint': {
      'color': 0xFFFFFFFF,
      'strokeWidth': 20.0,
      'style': 1,
    },
  },
];
