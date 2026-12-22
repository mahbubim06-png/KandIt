import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guards the Clean Architecture dependency rules by reading the import
/// statements of every Dart file in lib/.
///
///  * domain        -> pure Dart only: other domain code and core/error/failure.dart
///  * data          -> domain of any feature; never presentation, never another
///                     feature's data
///  * presentation  -> domain, plus other features' providers/ and widgets/;
///                     never data, Firebase packages or lib/app
///  * core, shared  -> never features/ or app/
void main() {
  test('the scan finds the project sources', () {
    expect(_files, isNotEmpty);
  });

  test('feature code lives inside data/, domain/ or presentation/', () {
    final misplaced = _files.where((file) {
      if (!file.startsWith('lib/features/')) return false;
      final place = _placeOf(file);
      return place == null || !_layers.contains(place.layer);
    }).toList();
    expect(misplaced, isEmpty, reason: misplaced.join('\n'));
  });

  test('domain layer is pure Dart', () {
    final violations = _check(
      (file) => _placeOf(file)?.layer == 'domain',
      (file, resolved) {
        if (_allowedDartLibs.contains(resolved)) return true;
        if (resolved == 'lib/core/error/failure.dart') return true;
        return _placeOf(resolved)?.layer == 'domain';
      },
    );
    expect(violations, isEmpty, reason: violations.join('\n'));
  });

  test('presentation layer depends only on domain abstractions', () {
    final violations = _check(
      (file) => _placeOf(file)?.layer == 'presentation',
      (file, resolved) {
        if (_firebasePackages.any((p) => resolved.startsWith(p))) return false;
        if (resolved == 'lib/core/providers/firebase_providers.dart') {
          return false;
        }
        if (resolved.startsWith('lib/app/')) return false;
        final target = _placeOf(resolved);
        if (target == null) return true;
        if (target.layer == 'data') return false;
        if (target.layer == 'presentation') {
          final ownFeature = _placeOf(file)!.feature;
          return target.feature == ownFeature ||
              target.rest.startsWith('providers/') ||
              target.rest.startsWith('widgets/');
        }
        return true; // domain
      },
    );
    expect(violations, isEmpty, reason: violations.join('\n'));
  });

  test('data layer implements domain and never reaches into the UI', () {
    final violations = _check(
      (file) => _placeOf(file)?.layer == 'data',
      (file, resolved) {
        if (resolved.startsWith('lib/app/')) return false;
        final target = _placeOf(resolved);
        if (target == null) return true;
        if (target.layer == 'presentation') return false;
        if (target.layer == 'data') {
          return target.feature == _placeOf(file)!.feature;
        }
        return true; // domain
      },
    );
    expect(violations, isEmpty, reason: violations.join('\n'));
  });

  test('core and shared never import features or app', () {
    final violations = _check(
      (file) => file.startsWith('lib/core/') || file.startsWith('lib/shared/'),
      (file, resolved) =>
          !resolved.startsWith('lib/features/') &&
          !resolved.startsWith('lib/app/'),
    );
    expect(violations, isEmpty, reason: violations.join('\n'));
  });
}

const _layers = {'data', 'domain', 'presentation'};

const _allowedDartLibs = {
  'dart:async',
  'dart:collection',
  'dart:convert',
  'dart:math',
  'dart:typed_data',
};

const _firebasePackages = [
  'package:cloud_firestore/',
  'package:firebase_auth/',
  'package:firebase_storage/',
  'package:firebase_core/',
];

final List<String> _files = _dartFiles();

List<String> _dartFiles() {
  return Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .map((f) => f.path.replaceAll('\\', '/'))
      .where((p) => p.endsWith('.dart'))
      .toList()
    ..sort();
}

final RegExp _importPattern = RegExp(
  r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''',
  multiLine: true,
);

List<String> _importsOf(String file) {
  final source = File(file).readAsStringSync();
  return _importPattern
      .allMatches(source)
      .map((m) => m.group(1)!)
      .toList();
}

/// Turns an import URI into a project path (lib/...) or leaves external
/// libraries (dart:..., package:...) as they are.
String _resolve(String from, String uri) {
  if (uri.startsWith('package:kandit/')) {
    return 'lib/${uri.substring('package:kandit/'.length)}';
  }
  if (uri.startsWith('dart:') || uri.startsWith('package:')) return uri;

  final parts = from.split('/')..removeLast();
  for (final segment in uri.split('/')) {
    if (segment == '..') {
      parts.removeLast();
    } else if (segment != '.') {
      parts.add(segment);
    }
  }
  return parts.join('/');
}

class _Place {
  const _Place(this.feature, this.layer, this.rest);

  final String feature;
  final String layer;
  final String rest;
}

final RegExp _featurePath = RegExp(r'^lib/features/([^/]+)/([^/]+)/(.*)$');

_Place? _placeOf(String path) {
  final match = _featurePath.firstMatch(path);
  if (match == null) return null;
  return _Place(match.group(1)!, match.group(2)!, match.group(3)!);
}

List<String> _check(
  bool Function(String file) appliesTo,
  bool Function(String file, String resolved) isAllowed,
) {
  final violations = <String>[];
  for (final file in _files) {
    if (!appliesTo(file)) continue;
    for (final uri in _importsOf(file)) {
      if (!isAllowed(file, _resolve(file, uri))) {
        violations.add('$file imports $uri');
      }
    }
  }
  return violations;
}