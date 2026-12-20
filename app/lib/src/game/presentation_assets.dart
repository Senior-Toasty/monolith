import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';

class LightDefinition {
  const LightDefinition({
    required this.texture,
    required this.x,
    required this.y,
    required this.rotation,
    required this.scaleX,
    required this.scaleY,
    required this.textureScale,
    required this.energy,
    required this.color,
  });

  final ui.Image texture;
  final double x;
  final double y;
  final double rotation;
  final double scaleX;
  final double scaleY;
  final double textureScale;
  final double energy;
  final ui.Color color;
}

class ParticleDefinition {
  const ParticleDefinition({
    required this.amount,
    required this.lifetime,
    required this.x,
    required this.y,
    required this.boxX,
    required this.boxY,
    required this.directionX,
    required this.directionY,
    required this.speed,
    required this.gradient,
  });

  final int amount;
  final double lifetime;
  final double x;
  final double y;
  final double boxX;
  final double boxY;
  final double directionX;
  final double directionY;
  final double speed;
  final List<ui.Color> gradient;
}

class BackgroundDefinition {
  const BackgroundDefinition({
    required this.x,
    required this.y,
    required this.scaleX,
    required this.scaleY,
    required this.width,
    required this.height,
  });

  final double x;
  final double y;
  final double scaleX;
  final double scaleY;
  final double width;
  final double height;
}

class SectionPresentation {
  const SectionPresentation({required this.lights, required this.particles});

  final List<LightDefinition> lights;
  final ParticleDefinition? particles;
}

class PresentationAssets {
  const PresentationAssets({
    required this.skyLight,
    required this.slashLight,
    required this.background,
    required this.sections,
  });

  final LightDefinition? skyLight;
  final LightDefinition? slashLight;
  final BackgroundDefinition background;
  final Map<String, SectionPresentation> sections;

  SectionPresentation? forSection(String name) => sections[name];

  static Future<PresentationAssets> load({AssetBundle? bundle}) async {
    final assets = bundle ?? rootBundle;
    final json = jsonDecode(
      await assets.loadString('assets/game/presentation.json'),
    ) as Map<String, dynamic>;
    final images = <String, ui.Image>{};

    Future<ui.Image> image(String path) async {
      return images[path] ??= await _loadImage(assets, path);
    }

    Future<LightDefinition?> light(Map<String, dynamic>? value) async {
      if (value == null) {
        return null;
      }
      final color = value['color'] as List;
      return LightDefinition(
        texture: await image(value['texture'] as String),
        x: (value['x'] as num).toDouble(),
        y: (value['y'] as num).toDouble(),
        rotation: (value['rotation'] as num).toDouble(),
        scaleX: (value['scaleX'] as num).toDouble(),
        scaleY: (value['scaleY'] as num).toDouble(),
        textureScale: (value['textureScale'] as num).toDouble(),
        energy: (value['energy'] as num).toDouble(),
        color: ui.Color.fromARGB(
          ((color[3] as num).toDouble() * 255).round(),
          ((color[0] as num).toDouble() * 255).round(),
          ((color[1] as num).toDouble() * 255).round(),
          ((color[2] as num).toDouble() * 255).round(),
        ),
      );
    }

    Future<ParticleDefinition?> particles(Map<String, dynamic>? value) async {
      if (value == null) {
        return null;
      }
      return ParticleDefinition(
        amount: value['amount'] as int,
        lifetime: (value['lifetime'] as num).toDouble(),
        x: (value['x'] as num).toDouble(),
        y: (value['y'] as num).toDouble(),
        boxX: (value['boxX'] as num).toDouble(),
        boxY: (value['boxY'] as num).toDouble(),
        directionX: (value['directionX'] as num).toDouble(),
        directionY: (value['directionY'] as num).toDouble(),
        speed: (value['speed'] as num).toDouble(),
        gradient: [
          for (final stop in value['gradient'] as List)
            ui.Color.fromARGB(
              (((stop as List)[3] as num).toDouble() * 255).round(),
              ((stop[0] as num).toDouble() * 255).round(),
              ((stop[1] as num).toDouble() * 255).round(),
              ((stop[2] as num).toDouble() * 255).round(),
            ),
        ],
      );
    }

    final sections = <String, SectionPresentation>{};
    for (final entry in (json['sections'] as Map<String, dynamic>).entries) {
      final value = entry.value as Map<String, dynamic>;
      sections[entry.key] = SectionPresentation(
        lights: [
          for (final item in value['lights'] as List)
            (await light(item as Map<String, dynamic>))!,
        ],
        particles: await particles(value['particles'] as Map<String, dynamic>?),
      );
    }

    final background = json['background'] as Map<String, dynamic>;
    return PresentationAssets(
      skyLight: await light(json['skyLight'] as Map<String, dynamic>?),
      slashLight: await light(json['slashLight'] as Map<String, dynamic>?),
      background: BackgroundDefinition(
        x: (background['x'] as num).toDouble(),
        y: (background['y'] as num).toDouble(),
        scaleX: (background['scaleX'] as num).toDouble(),
        scaleY: (background['scaleY'] as num).toDouble(),
        width: (background['width'] as num).toDouble(),
        height: (background['height'] as num).toDouble(),
      ),
      sections: sections,
    );
  }

  static Future<ui.Image> _loadImage(AssetBundle bundle, String path) async {
    final data = await bundle.load(path);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    codec.dispose();
    return frame.image;
  }
}
