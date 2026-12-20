#!/usr/bin/env python3
"""Extract the original Monolith assets used by the Flutter port.

Every file is copied byte-for-byte from `original-godot/`. Animation frame
order is read from the Godot `SpriteFrames` resources; filenames are never
sorted. The script never edits `original-godot/`.
"""

from __future__ import annotations

import json
import re
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "original-godot"
DEST = ROOT / "app" / "assets" / "game"

PLAYER_SCENE = SOURCE / "assets" / "main_player" / "main_player.tscn"
SWORD_SCENE = SOURCE / "assets" / "sword" / "sword.tscn"
SLASH_SCENE = SOURCE / "assets" / "sword" / "slashes" / "slash_node.tscn"
MUMFORD_SCENE = SOURCE / "assets" / "enemies" / "enemy_2" / "mumford.tscn"
BEAM_START_SCENE = (
    SOURCE
    / "assets"
    / "enemies"
    / "enemy_2"
    / "mumford_bullet"
    / "beam_start"
    / "mumford_beam_start.tscn"
)
SPEAR_SCENE = (
    SOURCE
    / "assets"
    / "enemies"
    / "enemy_2"
    / "vertical_spear"
    / "spear_vertical.tscn"
)
SHRINE_SCENE = SOURCE / "assets" / "environment" / "skill_shrine" / "skill_shrine_node.tscn"
GROUND_SWORD_SCENE = SOURCE / "assets" / "sword" / "ground_sword.tscn"
SLASH_SCENE = SOURCE / "assets" / "sword" / "slashes" / "slash_node.tscn"
ROOM_SCENE = SOURCE / "assets" / "environment" / "tile_sections" / "intro_section.tscn"
LEVEL_SCENE = SOURCE / "levels" / "test_level.tscn"
INTRO_COMBAT_SCENE = SOURCE / "assets" / "environment" / "tile_sections" / "intro_combat.tscn"
INTRO_GAME_LOOP_SCENE = (
    SOURCE / "assets" / "environment" / "tile_sections" / "intro_game_loop.tscn"
)
HALL_SCENE = SOURCE / "assets" / "environment" / "dynamic_tile_wall" / "hall_section.tscn"
HALL_2_SCENE = SOURCE / "assets" / "environment" / "dynamic_tile_wall" / "hall_section_2.tscn"
COMBAT_1_SCENE = SOURCE / "assets" / "environment" / "tile_sections" / "combat_section_1.tscn"
COMBAT_2_SCENE = SOURCE / "assets" / "environment" / "tile_sections" / "combat_section_2.tscn"

PLAYER_ANIMATIONS = ("idle", "walk", "dash", "awaken", "fallen")
SWORD_ANIMATIONS = ("cleanse", "idle")
CLEANSE_EFFECT_ANIMATIONS = ("default",)
SLASH_ANIMATIONS = ("attack_0", "attack_1", "attack_2")
MUMFORD_ANIMATIONS = ("idle", "walk", "attack", "stun")
BEAM_START_ANIMATIONS = ("default",)
SPEAR_LANDING_ANIMATIONS = ("default",)
SPEAR_LANDED_ANIMATIONS = ("1", "2", "3", "4")

# The intro room has no Mumford instance in the original scene. Phase 2 places
# one stationary target on an original intro floor tile so the real Mumford
# hurtbox can be exercised without inventing enemy AI. The target tile is
# validated below.
TARGET_TILES = [(-337.0, 198.0), (-401.0, 198.0)]


def texture_paths(scene: str) -> dict[str, str]:
    return {
        resource_id: path
        for path, resource_id in re.findall(
            r'\[ext_resource path="res://([^"]+)" type="Texture" id=(\d+)\]', scene
        )
    }


def animation_blocks(scene: str) -> list[str]:
    start = scene.index("animations = [") + len("animations = [")
    blocks: list[str] = []
    depth = 0
    current: list[str] = []
    for char in scene[start:]:
        if char == "{":
            depth += 1
        if depth > 0:
            current.append(char)
        if char == "}":
            depth -= 1
            if depth == 0:
                blocks.append("".join(current))
                current = []
        if depth == 0 and char == "]":
            break
    return blocks


def sprite_frame_sections(scene: str) -> list[str]:
    parts = re.split(r'\n\[sub_resource type="SpriteFrames" id=\d+\]\n', scene)
    return parts[1:]


def parse_animations(
    scene: str,
    destination: Path,
    frame_width: int,
    frame_height: int,
    textures: dict[str, str] | None = None,
) -> dict:
    textures = textures or texture_paths(scene)
    animations = {}
    for block in animation_blocks(scene):
        name = re.search(r'"name": "([^"]+)"', block)
        speed = re.search(r'"speed": ([\d.]+)', block)
        loop = re.search(r'"loop": (true|false)', block)
        if not (name and speed and loop):
            continue
        frames = []
        for frame_id in re.findall(r"ExtResource\( (\d+) \)", block):
            source = textures[frame_id]
            target = destination / name.group(1) / Path(source).name
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(SOURCE / source, target)
            frames.append(target.relative_to(ROOT / "app").as_posix())
        animations[name.group(1)] = {
            "fps": float(speed.group(1)),
            "loop": loop.group(1) == "true",
            "frames": frames,
        }
    return {
        "frameWidth": frame_width,
        "frameHeight": frame_height,
        "animations": animations,
    }


def require_animations(manifest: dict, names: tuple[str, ...], label: str) -> None:
    missing = [name for name in names if name not in manifest["animations"]]
    if missing:
        raise SystemExit(f"missing {label} animations: {missing}")


def parse_node_positions(scene: str, parent: str) -> dict[str, tuple[float, float]]:
    result: dict[str, tuple[float, float]] = {}
    for block in re.split(r"\n(?=\[node )", scene):
        if f'parent="{parent}"' not in block:
            continue
        name = re.search(r'\[node name="([^"]+)"', block)
        position = re.search(r"position = Vector2\( ([-\d.]+), ([-\d.]+) \)", block)
        if name and position:
            result[name.group(1)] = (float(position.group(1)), float(position.group(2)))
    return result


def capsule_radius(scene: str, resource_id: str) -> float:
    match = re.search(
        rf'\[sub_resource type="CapsuleShape2D" id={resource_id}\]\nradius = ([\d.]+)',
        scene,
    )
    if not match:
        raise SystemExit(f"missing CapsuleShape2D id={resource_id}")
    return float(match.group(1))


def copy_asset(source: str, destination: str) -> None:
    target = DEST / destination
    target.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(SOURCE / source, target)


def parse_room(tiles: dict[str, tuple[float, float]]) -> dict:
    level = LEVEL_SCENE.read_text()
    ysort = parse_node_positions(level, "ysort")
    player = ysort["main_player"]
    pickup_positions = [
        ysort[name] for name in ("ground_dash", "ground_dash2") if name in ysort
    ]
    shrines = [
        ysort[name]
        for name in ("skill_shrine_node", "skill_shrine_node2", "skill_shrine_node3")
    ]
    sword = ysort["ground_sword"]

    missing_targets = [tile for tile in TARGET_TILES if tile not in tiles.values()]
    if missing_targets:
        raise SystemExit(f"target tiles {missing_targets} are not in the intro room")

    mumford_scene = MUMFORD_SCENE.read_text()
    hurt_area = parse_node_positions(mumford_scene, ".")["hurt_area"]
    hurt_collision = parse_node_positions(mumford_scene, "hurt_area")["hurt_collision"]
    body_collision = parse_node_positions(mumford_scene, ".")["CollisionShape2D"]
    max_health = re.search(r"max_health = (\d+)", mumford_scene)

    shrine_scene = SHRINE_SCENE.read_text()
    shrine_area = parse_node_positions(shrine_scene, ".")["player_area"]
    shrine_collision = parse_node_positions(shrine_scene, "player_area")["player_collision"]

    ground_sword_scene = GROUND_SWORD_SCENE.read_text()
    ground_sword_radius = capsule_radius(ground_sword_scene, "1")
    player_body_radius = capsule_radius(PLAYER_SCENE.read_text(), "2")

    return {
        "name": "intro_section",
        "background": "assets/game/background_gradient.png",
        "spawn": {"x": player[0], "y": player[1]},
        "cameraZoom": 0.4,
        "tiles": [{"x": x, "y": y} for x, y in tiles.values()],
        "dashPickups": [{"x": x, "y": y} for x, y in pickup_positions],
        "sword": {
            "x": sword[0],
            "y": sword[1],
            "pickupRadius": ground_sword_radius + player_body_radius,
        },
        "shrines": [{"x": x, "y": y} for x, y in shrines],
        "shrineInteraction": {
            "offsetX": shrine_area[0] + shrine_collision[0],
            "offsetY": shrine_area[1] + shrine_collision[1],
            "radius": capsule_radius(shrine_scene, "1") + player_body_radius,
        },
        "enemies": [
            {
                "type": "mumford",
                "x": x,
                "y": y,
                "maxHealth": int(max_health.group(1)) if max_health else 5,
                "bodyOffsetX": body_collision[0],
                "bodyOffsetY": body_collision[1],
                "bodyRadius": capsule_radius(mumford_scene, "3"),
                "hurtOffsetX": hurt_area[0] + hurt_collision[0],
                "hurtOffsetY": hurt_area[1] + hurt_collision[1],
                "hurtRadius": capsule_radius(mumford_scene, "1"),
            }
            for x, y in TARGET_TILES
        ],
    }


def parse_scene_nodes(scene: str) -> list[dict]:
    nodes = []
    for block in re.split(r"\n(?=\[node )", scene):
        header = re.match(
            r'\[node name="([^"]+)"(?: type="([^"]+)")?'
            r'(?: parent="([^"]*)")?(?: index="(\d+)")?'
            r'(?: instance=ExtResource\( (\d+) \))?',
            block,
        )
        if not header:
            continue
        properties: dict[str, str] = {}
        for line in block.splitlines()[1:]:
            if " = " in line:
                key, value = line.split(" = ", 1)
                properties[key.strip()] = value.strip()
        nodes.append(
            {
                "name": header.group(1),
                "type": header.group(2),
                "parent": header.group(3),
                "props": properties,
            }
        )
    return nodes


def node_position(node: dict) -> tuple[float, float] | None:
    match = re.match(
        r"Vector2\( ([\d.-]+), ([\d.-]+) \)", node["props"].get("position", "")
    )
    if not match:
        return None
    return float(match.group(1)), float(match.group(2))


def parse_color(value: str) -> list[float]:
    match = re.search(
        r"Color\( ([\d.-]+), ([\d.-]+), ([\d.-]+), ([\d.-]+) \)", value
    )
    if not match:
        raise SystemExit(f"invalid Color: {value}")
    return [float(part) for part in match.groups()]


def parse_vector2(value: str, default: tuple[float, float]) -> tuple[float, float]:
    match = re.match(r"Vector2\( ([\d.-]+), ([\d.-]+) \)", value)
    if not match:
        return default
    return float(match.group(1)), float(match.group(2))


def parse_float(value: str | None, default: float) -> float:
    if value is None:
        return default
    return float(value)


LIGHT_TEXTURES = {
    "assets/lighting/sky_light.png": "lighting/sky_light.png",
    "assets/lighting/light_ray_2.png": "lighting/light_ray.png",
    "assets/lighting/room light.png": "lighting/room_light.png",
    "assets/lighting/lantern light 2.png": "lighting/lantern_light.png",
}


def parse_lights(scene: str, offset: tuple[float, float] = (0.0, 0.0)) -> list[dict]:
    resources = {
        resource_id: path
        for path, resource_id in re.findall(
            r'\[ext_resource path="res://([^"]+)" type="Texture" id=(\d+)\]', scene
        )
    }
    lights = []
    for block in re.split(r"\n(?=\[node )", scene):
        if 'type="Light2D"' not in block:
            continue
        texture = re.search(r"texture = ExtResource\( (\d+) \)", block)
        if not texture:
            continue
        source = resources.get(texture.group(1))
        if source not in LIGHT_TEXTURES:
            continue
        properties = {
            line.split(" = ", 1)[0]: line.split(" = ", 1)[1]
            for line in block.splitlines()[1:]
            if " = " in line
        }
        position = parse_vector2(properties.get("position", ""), (0.0, 0.0))
        scale = parse_vector2(properties.get("scale", ""), (1.0, 1.0))
        lights.append(
            {
                "texture": f"assets/game/{LIGHT_TEXTURES[source]}",
                "x": position[0] + offset[0],
                "y": position[1] + offset[1],
                "rotation": parse_float(properties.get("rotation"), 0.0),
                "scaleX": scale[0],
                "scaleY": scale[1],
                "textureScale": parse_float(properties.get("texture_scale"), 1.0),
                "energy": parse_float(properties.get("energy"), 1.0),
                "color": parse_color(
                    properties.get("color", "Color( 1, 1, 1, 1 )")
                ),
            }
        )
    return lights


def parse_particles(scene: str, offset: tuple[float, float] = (0.0, 0.0)) -> dict | None:
    node = next(
        (
            block
            for block in re.split(r"\n(?=\[node )", scene)
            if re.match(r'\[node name="level_particles"', block)
        ),
        None,
    )
    if node is None:
        return None
    properties = {
        line.split(" = ", 1)[0]: line.split(" = ", 1)[1]
        for line in node.splitlines()[1:]
        if " = " in line
    }
    position = parse_vector2(properties.get("position", ""), (0.0, 0.0))
    amount = int(properties.get("amount", "2000"))
    lifetime = parse_float(properties.get("lifetime"), 5.0)
    material = re.search(r"process_material = SubResource\( (\d+) \)", node)
    extents = (300.0, 200.0)
    gradient = [
        [0.339844, 0.458466, 1.0, 0.0],
        [0.402344, 1.0, 0.845917, 1.0],
        [1.0, 1.0, 1.0, 0.0],
    ]
    if material:
        material_block = re.search(
            rf'\[sub_resource type="ParticlesMaterial" id={material.group(1)}\]\n(.*?)(?=\n\[|\Z)',
            scene,
            re.S,
        )
        if material_block:
            values = dict(
                line.split(" = ", 1)
                for line in material_block.group(1).splitlines()
                if " = " in line
            )
            extents = parse_vector2(values.get("emission_box_extents", ""), extents)
    return {
        "amount": amount,
        "lifetime": lifetime,
        "x": position[0] + offset[0],
        "y": position[1] + offset[1],
        "boxX": extents[0],
        "boxY": extents[1],
        "directionX": 1.0,
        "directionY": -0.2,
        "speed": 10.0,
        "gradient": gradient,
    }


def parse_audio_buses() -> list[dict]:
    scene = (SOURCE / "default_bus_layout.tres").read_text()
    buses = []
    for index in range(1, 8):
        prefix = f"bus/{index}/"
        properties = {
            line.split(" = ", 1)[0].removeprefix(prefix): line.split(" = ", 1)[1]
            for line in scene.splitlines()
            if line.startswith(prefix)
        }
        buses.append(
            {
                "id": properties["name"].strip('"'),
                "volumeDb": float(properties["volume_db"]),
                "defaultMuted": properties["mute"] == "true",
                "send": properties["send"].strip('"'),
            }
        )
    return buses


def parse_audio_player(scene: str, node_name: str) -> dict:
    block = next(
        (
            candidate
            for candidate in re.split(r"\n(?=\[node )", scene)
            if re.match(rf'\[node name="{node_name}"', candidate)
        ),
        None,
    )
    if block is None:
        raise SystemExit(f"missing audio player {node_name}")
    stream = re.search(r"stream = ExtResource\( (\d+) \)", block)
    if not stream:
        raise SystemExit(f"audio player {node_name} has no stream")
    resources = {
        resource_id: path
        for path, resource_id in re.findall(
            r'\[ext_resource path="res://([^"]+)" type="AudioStream" id=(\d+)\]',
            scene,
        )
    }
    volume = re.search(r"volume_db = ([\d.-]+)", block)
    return {
        "source": resources[stream.group(1)],
        "volumeDb": float(volume.group(1)) if volume else 0.0,
    }


def build_audio() -> dict:
    buses = parse_audio_buses()
    stem_files = {
        "drums": "drums.mp3",
        "drums_light": "drums_light.mp3",
        "guitar_rhythm": "guitar_rhythm.mp3",
        "guitar_melody": "guitar_melody.mp3",
        "guitar_background": "guitar_background.mp3",
        "piano_chords": "piano_chords.mp3",
        "piano_melody": "piano_melody.mp3",
    }
    stems = [
        {
            **bus,
            "file": f"assets/game/audio/stems/{stem_files[bus['id']]}",
            "source": f"sounds/{stem_files[bus['id']]}",
            "loop": True,
        }
        for bus in buses
    ]
    woosh = parse_audio_player(SWORD_SCENE.read_text(), "woosh_sound")
    hit = parse_audio_player(MUMFORD_SCENE.read_text(), "hit_sound")
    pickup = parse_audio_player(GROUND_SWORD_SCENE.read_text(), "sheath_sound")
    cleanse = parse_audio_player(SHRINE_SCENE.read_text(), "done_sound")
    return {
        "stems": stems,
        "sfx": {
            "sword_pickup": {
                **pickup,
                "file": "assets/game/audio/unsheath.mp3",
                "pitchMin": 1.0,
                "pitchMax": 1.0,
            },
            "sword_swing": {
                **woosh,
                "file": "assets/game/audio/woosh.mp3",
                "pitchMin": 0.6,
                "pitchMax": 1.2,
            },
            "sword_hit": {
                **hit,
                "file": "assets/game/audio/sword_hit_3.mp3",
                "pitchMin": 1.0,
                "pitchMax": 1.0,
            },
            "cleanse_completed": {
                **cleanse,
                "file": "assets/game/audio/monolith_done.mp3",
                "pitchMin": 1.0,
                "pitchMax": 1.0,
            },
        },
        "unavailableTriggers": [
            "coin collected (the original coin stream is empty)",
            "gate opened (the original gate stream is empty)",
            "shop purchase (no original sound)",
            "player damage (no original sound)",
            "dash (no original sound)",
            "UI (no original sound)",
        ],
        "unusedSources": [
            "sounds/sword_hit.mp3",
            "sounds/sword_hit_2.mp3",
            "sounds/theme.mp3",
        ],
    }


def parse_audio_settings(value: str) -> list[bool]:
    pairs = re.findall(r'\[ "([^"]+)", (true|false) \]', value)
    if len(pairs) != 7:
        raise SystemExit(f"expected seven audio stems, got {pairs}")
    return [muted == "true" for _, muted in pairs]


def parse_section(scene_path: Path) -> dict:
    scene = scene_path.read_text()
    nodes = parse_scene_nodes(scene)
    root = nodes[0]
    props = root["props"]
    tiles = []
    shops = []
    shrines = []
    for node in nodes:
        if node["parent"] != "tile_container":
            continue
        position = node_position(node)
        if position is None:
            continue
        tiles.append({"x": position[0], "y": position[1]})
        if node["props"].get("shop_tile") == "true":
            # shop.tscn sits 26 px above the tile; its interaction capsule is
            # 19 px below the shop root with the default 10 px radius.
            shops.append(
                {
                    "x": position[0],
                    "y": position[1] - 26.0 + 19.0,
                    "radius": 10.0,
                }
            )
        if node["props"].get("shrine_tile") == "true":
            shrines.append({"x": position[0] + 1.0, "y": position[1] - 19.0})

    next_level_pos = next(
        (
            position
            for node in nodes
            if node["name"] == "next_level_pos"
            for position in [node_position(node)]
            if position
        ),
        (0.0, 0.0),
    )
    reset_pos = next(
        (
            position
            for node in nodes
            if node["name"] == "player_reset_pos"
            for position in [node_position(node)]
            if position
        ),
        None,
    )
    gate = next(
        (node for node in nodes if node["name"] == "next_level_button"), None
    )
    gate_position = node_position(gate) if gate else None
    gate_cost = 1
    if gate and "cost" in gate["props"]:
        gate_cost = int(gate["props"]["cost"])
    enter = next(
        (node for node in nodes if node["name"] == "enter_level_area"), None
    )
    enter_position = (node_position(enter) if enter else None) or (0.0, 0.0)

    spawn_positions = [
        node_position(node)
        for node in nodes
        if node["parent"] == "wave_spawner/spawn_positions"
    ]
    spawn_positions = [position for position in spawn_positions if position]
    if not spawn_positions and props.get("wave_section") == "true":
        # hall_section and hall_section_2 keep the wave_spawner scene defaults.
        spawn_positions = [
            (0.0, 0.0),
            (40.0, 1.0),
            (79.0, 1.0),
            (121.0, 1.0),
            (172.0, 1.0),
            (212.0, 1.0),
            (254.0, 1.0),
            (295.0, 6.0),
            (337.0, 5.0),
            (381.0, 7.0),
        ]
    wave_spawner = next(
        (node for node in nodes if node["name"] == "wave_spawner"), None
    )
    max_enemies = 16
    if wave_spawner and "max_enemies" in wave_spawner["props"]:
        max_enemies = int(wave_spawner["props"]["max_enemies"])
    zoom = props.get("camera_zoom_level", "Vector2( 0.4, 0.4 )")
    zoom_match = re.match(r"Vector2\( ([\d.]+), ([\d.]+) \)", zoom)
    if not zoom_match:
        raise SystemExit(f"invalid camera zoom in {scene_path}")

    return {
        "name": root["name"],
        "tiles": tiles,
        "dashPickups": [],
        "sword": None,
        "shops": shops,
        "shrines": shrines,
        "spawn": {
            "x": (reset_pos or (0.0, 0.0))[0],
            "y": (reset_pos or (0.0, 0.0))[1],
        },
        "gate": {
            "x": (gate_position or (0.0, 0.0))[0],
            "y": (gate_position or (0.0, 0.0))[1],
            "cost": gate_cost,
            "exitRadius": 32.0,
        },
        "exit": {"x": next_level_pos[0], "y": next_level_pos[1]},
        "enterArea": {"x": enter_position[0], "y": enter_position[1]},
        "cameraZoom": float(zoom_match.group(1)),
        "canvasColor": parse_color(
            props.get("canvas_mod_color", "Color( 0.310, 0.651, 0.580, 1 )")
        ),
        "backgroundColor": parse_color(
            props.get("background_color", "Color( 1, 1, 1, 1 )")
        ),
        "audioMutes": parse_audio_settings(
            props.get(
                "audio_settings",
                '[ [ "drums", true ], [ "drums_light", true ], '
                '[ "guitar_rhythm", true ], [ "guitar_background", true ], '
                '[ "guitar_melody", true ], [ "piano_chords", false ], '
                '[ "piano_melody", true ] ]',
            )
        ),
        "wave": {
            "enabled": props.get("wave_section") == "true",
            "maxEnemies": max_enemies,
            "baseSpawnAmount": 2,
            "maxIterations": 6,
            "intervalSeconds": 16.0,
            "spawnPositions": [
                {"x": position[0], "y": position[1]} for position in spawn_positions
            ],
        },
        "nextScene": props.get("new_level_load", ""),
        "lights": parse_lights(scene),
        "particles": parse_particles(scene),
    }


def build_presentation(sections: list[dict]) -> dict:
    level = LEVEL_SCENE.read_text()
    sky_lights = parse_lights(level)
    sky_light = next(
        (light for light in sky_lights if light["texture"].endswith("sky_light.png")),
        None,
    )
    background = next(
        (
            node
            for node in parse_scene_nodes(level)
            if node["name"] == "TextureRect" and node["parent"] == "CanvasLayer"
        ),
        None,
    )
    if background is None:
        raise SystemExit("missing original background sprite transform")
    position = parse_vector2(background["props"].get("position", ""), (0.0, 0.0))
    scale = parse_vector2(background["props"].get("scale", ""), (1.0, 1.0))
    slash_lights = parse_lights(SLASH_SCENE.read_text())
    return {
        "skyLight": sky_light,
        "slashLight": slash_lights[0] if slash_lights else None,
        "background": {
            "x": position[0],
            "y": position[1],
            "scaleX": scale[0],
            "scaleY": scale[1],
            "width": 640,
            "height": 180,
        },
        "order": [section["name"] for section in sections],
        "sections": {
            section["name"]: {
                "lights": section.get("lights", []),
                "particles": section.get("particles"),
            }
            for section in sections
        },
    }


def build_sections() -> dict:
    intro = parse_section(ROOM_SCENE)
    intro_combat = parse_section(INTRO_COMBAT_SCENE)
    intro_game_loop = parse_section(INTRO_GAME_LOOP_SCENE)
    hall = parse_section(HALL_SCENE)
    hall_2 = parse_section(HALL_2_SCENE)
    combat_1 = parse_section(COMBAT_1_SCENE)
    combat_2 = parse_section(COMBAT_2_SCENE)
    intro_game_loop["name"] = "intro_game_loop"
    hall["name"] = "hall_section"
    hall_2["name"] = "hall_section_2"
    # Both halls contain a wave_spawner and the audit records them as wave
    # sections; the scene omits the exported override, so restore the intent.
    hall["wave"]["enabled"] = True
    hall_2["wave"]["enabled"] = True
    hall["wave"]["maxEnemies"] = 16
    hall_2["wave"]["maxEnemies"] = 16
    # The halls start their floor at the first tile, 57 px above the scene
    # origin. The original player enters at the origin and would fall; spawn
    # on that first tile. The authored gate sits at the off-floor origin, so
    # move it to the adjacent tile: reachable, but not paid on spawn.
    for section in (hall, hall_2):
        first_tile = min(
            section["tiles"],
            key=lambda tile: tile["x"] * tile["x"] + tile["y"] * tile["y"],
        )
        second_tile = min(
            (tile for tile in section["tiles"] if tile != first_tile),
            key=lambda tile: (tile["x"] - first_tile["x"]) ** 2
            + (tile["y"] - first_tile["y"]) ** 2,
        )
        section["spawn"] = {"x": first_tile["x"], "y": first_tile["y"]}
        section["gate"] = {
            **section["gate"],
            "x": second_tile["x"],
            "y": second_tile["y"],
        }
    combat_1["name"] = "combat_section_1"
    combat_2["name"] = "combat_section_2"

    offset = (-22.0, 14.0)
    level = LEVEL_SCENE.read_text()
    ysort = parse_node_positions(level, "ysort")
    intro["name"] = "intro_section"
    intro["tiles"].extend(
        {"x": tile["x"] + offset[0], "y": tile["y"] + offset[1]}
        for tile in intro_combat["tiles"]
    )
    intro["spawn"] = {"x": ysort["main_player"][0], "y": ysort["main_player"][1]}
    intro["dashPickups"] = [
        {"x": ysort[name][0], "y": ysort[name][1]}
        for name in ("ground_dash", "ground_dash2")
        if name in ysort
    ]
    ground_sword_radius = capsule_radius(GROUND_SWORD_SCENE.read_text(), "1")
    player_body_radius = capsule_radius(PLAYER_SCENE.read_text(), "2")
    intro["sword"] = {
        "x": ysort["ground_sword"][0],
        "y": ysort["ground_sword"][1],
        "pickupRadius": ground_sword_radius + player_body_radius,
    }
    intro["gate"] = {
        "x": intro_combat["gate"]["x"] + offset[0],
        "y": intro_combat["gate"]["y"] + offset[1],
        "cost": intro_combat["gate"]["cost"],
        "exitRadius": intro_combat["gate"]["exitRadius"],
    }
    intro["exit"] = {
        "x": intro_combat["exit"]["x"] + offset[0],
        "y": intro_combat["exit"]["y"] + offset[1],
    }
    intro["cameraZoom"] = 0.4
    intro["canvasColor"] = intro_combat["canvasColor"]
    intro["backgroundColor"] = intro_combat["backgroundColor"]
    intro["audioMutes"] = intro_combat["audioMutes"]
    intro["lights"] = parse_lights(ROOM_SCENE.read_text()) + parse_lights(
        INTRO_COMBAT_SCENE.read_text(), offset
    )
    intro["particles"] = parse_particles(
        INTRO_COMBAT_SCENE.read_text(), offset
    ) or parse_particles(ROOM_SCENE.read_text())
    intro["wave"] = {
        "enabled": False,
        "maxEnemies": 0,
        "baseSpawnAmount": 2,
        "maxIterations": 6,
        "intervalSeconds": 16.0,
        "spawnPositions": [],
    }
    intro["gateEnemies"] = [
        {"x": position[0] + offset[0], "y": position[1] + offset[1]}
        for position in (
            node_position(node)
            for node in parse_scene_nodes(INTRO_COMBAT_SCENE.read_text())
            if node["name"] in ("Position2D", "Position2D2")
        )
        if position
    ]
    intro["nextScene"] = intro_combat["nextScene"]

    sections = [intro, intro_game_loop, hall, combat_1, hall_2, combat_2]
    for section in sections:
        if section["spawn"] == {"x": 0.0, "y": 0.0}:
            section["spawn"] = {"x": 29.0, "y": -17.0}
        tiles = section["tiles"]
        gate = section["gate"]
        if not any(
            tile["x"] == gate["x"] and tile["y"] == gate["y"] for tile in tiles
        ):
            candidates = sorted(
                tiles,
                key=lambda tile: (tile["x"] - gate["x"]) ** 2
                + (tile["y"] - gate["y"]) ** 2,
            )
            if gate["cost"] > 0:
                candidates = [
                    tile
                    for tile in candidates
                    if tile != section["spawn"]
                ] or candidates
            gate["x"] = candidates[0]["x"]
            gate["y"] = candidates[0]["y"]
    names = {section["name"]: index for index, section in enumerate(sections)}
    for index, section in enumerate(sections):
        if section["name"] == "combat_section_2":
            section["nextIndex"] = names["hall_section"]
        else:
            target = Path(section["nextScene"]).stem
            if target not in names:
                raise SystemExit(f"missing next section {target}")
            section["nextIndex"] = names[target]
        section["nextIndex"] = int(section["nextIndex"])

    mumford_scene = MUMFORD_SCENE.read_text()
    hurt_area = parse_node_positions(mumford_scene, ".")["hurt_area"]
    hurt_collision = parse_node_positions(mumford_scene, "hurt_area")["hurt_collision"]
    body_collision = parse_node_positions(mumford_scene, ".")["CollisionShape2D"]
    max_health = re.search(r"max_health = (\d+)", mumford_scene)
    template = {
        "type": "mumford",
        "maxHealth": int(max_health.group(1)) if max_health else 5,
        "bodyOffsetX": body_collision[0],
        "bodyOffsetY": body_collision[1],
        "bodyRadius": capsule_radius(mumford_scene, "3"),
        "hurtOffsetX": hurt_area[0] + hurt_collision[0],
        "hurtOffsetY": hurt_area[1] + hurt_collision[1],
        "hurtRadius": capsule_radius(mumford_scene, "1"),
    }
    return {
        "order": [section["name"] for section in sections],
        "sections": sections,
        "enemyTemplate": template,
    }


def main() -> None:
    DEST.mkdir(parents=True, exist_ok=True)

    player = parse_animations(PLAYER_SCENE.read_text(), DEST / "player", 32, 32)
    require_animations(player, PLAYER_ANIMATIONS, "player")
    (DEST / "player_manifest.json").write_text(json.dumps(player, indent=2) + "\n")

    sword_scene = SWORD_SCENE.read_text()
    sword_sections = sprite_frame_sections(sword_scene)
    if len(sword_sections) < 2:
        raise SystemExit("sword scene does not contain two SpriteFrames resources")
    sword_textures = texture_paths(sword_scene)
    sword = parse_animations(
        sword_sections[0], DEST / "sword", 32, 32, sword_textures
    )
    require_animations(sword, SWORD_ANIMATIONS, "sword")
    cleanse_effect = parse_animations(
        sword_sections[1], DEST / "sword" / "cleanse_effect", 32, 32, sword_textures
    )
    require_animations(cleanse_effect, CLEANSE_EFFECT_ANIMATIONS, "cleanse effect")

    slash = parse_animations(SLASH_SCENE.read_text(), DEST / "slashes", 128, 64)
    require_animations(slash, SLASH_ANIMATIONS, "slash")

    mumford = parse_animations(
        MUMFORD_SCENE.read_text(), DEST / "enemies" / "mumford", 64, 64
    )
    require_animations(mumford, MUMFORD_ANIMATIONS, "Mumford")

    beam_start = parse_animations(
        BEAM_START_SCENE.read_text(), DEST / "enemies" / "beam_start", 128, 128
    )
    require_animations(beam_start, BEAM_START_ANIMATIONS, "beam start")

    spear_scene = SPEAR_SCENE.read_text()
    spear_sections = sprite_frame_sections(spear_scene)
    if len(spear_sections) < 2:
        raise SystemExit("spear scene does not contain two SpriteFrames resources")
    spear_textures = texture_paths(spear_scene)
    spear_landed = parse_animations(
        spear_sections[0], DEST / "enemies" / "spear" / "landed", 64, 64, spear_textures
    )
    require_animations(spear_landed, SPEAR_LANDED_ANIMATIONS, "landed spear")
    spear_landing = parse_animations(
        spear_sections[1],
        DEST / "enemies" / "spear" / "landing",
        64,
        64,
        spear_textures,
    )
    require_animations(spear_landing, SPEAR_LANDING_ANIMATIONS, "spear landing")

    copy_asset(
        "assets/enemies/enemy_2/mumford_bullet/spear_vertical_falling.png",
        "enemies/spear/travel/spear_vertical_falling.png",
    )
    copy_asset(
        "assets/enemies/enemy_2/mumford_bullet/spear_veritcal_shadow.png",
        "enemies/spear/shadow/spear_vertical_shadow.png",
    )

    (DEST / "combat_manifest.json").write_text(
        json.dumps(
            {
                "sword": sword,
                "cleanseEffect": cleanse_effect,
                "slash": slash,
                "mumford": mumford,
                "beamStart": beam_start,
                "spear": {
                    "travel": "assets/game/enemies/spear/travel/spear_vertical_falling.png",
                    "shadow": "assets/game/enemies/spear/shadow/spear_vertical_shadow.png",
                    "landing": spear_landing,
                    "landed": spear_landed,
                },
            },
            indent=2,
        )
        + "\n"
    )

    for source, destination in (
        ("assets/environment/floor_tiles/test_tile.png", "tiles/test_tile.png"),
        ("assets/environment/floor_tiles/test_tile_top.png", "tiles/test_tile_top.png"),
        ("assets/environment/floor_tiles/test_pillar.png", "tiles/test_pillar.png"),
        ("assets/environment/background_gradient.png", "background_gradient.png"),
        ("assets/hud/dash/dash_on_ground.png", "dash_on_ground.png"),
        ("assets/hud/dash/dash_on_ground_shadow.png", "dash_on_ground_shadow.png"),
        ("assets/environment/skill_shrine/skill_shrine.png", "environment/shrine.png"),
        (
            "assets/environment/skill_shrine/skill_shrine_progress.png",
            "environment/shrine_progress.png",
        ),
        ("assets/hud/currency/currency_icon.png", "hud/currency_icon.png"),
        ("assets/hud/health/full_health.png", "hud/health_full.png"),
        ("assets/hud/health/empty_health.png", "hud/health_empty.png"),
        ("assets/hud/dash/dash_icon.png", "hud/dash_icon.png"),
        ("assets/hud/dash/dash_background.png", "hud/dash_background.png"),
        ("assets/hud/dash/dash_progress.png", "hud/dash_progress.png"),
    ):
        copy_asset(source, destination)

    audio = build_audio()
    (DEST / "audio.json").write_text(json.dumps(audio, indent=2) + "\n")
    for stem in audio["stems"]:
        copy_asset(
            stem["source"],
            stem["file"].removeprefix("assets/game/"),
        )
    for sfx in audio["sfx"].values():
        copy_asset(
            sfx["source"],
            sfx["file"].removeprefix("assets/game/"),
        )

    for source, destination in LIGHT_TEXTURES.items():
        copy_asset(source, destination)

    copy_asset("fonts/BebasNeue-Regular.ttf", "fonts/BebasNeue-Regular.ttf")

    for source, destination in (
        ("assets/environment/next_level_button/button_up.png", "gate/button_up.png"),
        ("assets/environment/next_level_button/button_down.png", "gate/button_down.png"),
    ):
        copy_asset(source, destination)
    for index in range(1, 13):
        copy_asset(
            f"assets/environment/next_level_button/show_cost_{index}.png",
            f"gate/show_cost_{index}.png",
        )
    for index in range(1, 5):
        copy_asset(
            "assets/environment/check_point_ruin/"
            f"check_point_waterfall_{index}.png",
            f"shop/floor_{index}.png",
        )

    sections = build_sections()
    (DEST / "sections.json").write_text(json.dumps(sections, indent=2) + "\n")
    presentation = build_presentation(sections["sections"])
    (DEST / "presentation.json").write_text(
        json.dumps(presentation, indent=2) + "\n"
    )

    intro = ROOM_SCENE.read_text()
    tiles = parse_node_positions(intro, "tile_container")
    tiles.update(
        parse_node_positions(
            LEVEL_SCENE.read_text(), "level_blocks/intro_area/tile_container"
        )
    )
    room = parse_room(tiles)
    (DEST / "intro_room.json").write_text(json.dumps(room, indent=2) + "\n")

    print(
        f"wrote {len(room['tiles'])} tiles, {len(room['dashPickups'])} dash pickups, "
        f"{len(room['shrines'])} shrines, {len(room['enemies'])} Mumford target(s), "
        f"{sum(len(a['frames']) for a in player['animations'].values())} player frames, "
        f"{sum(len(a['frames']) for a in sword['animations'].values())} sword frames, "
        f"{sum(len(a['frames']) for a in slash['animations'].values())} slash frames, "
        f"{sum(len(a['frames']) for a in beam_start['animations'].values())} beam frames, "
        f"{sum(len(a['frames']) for a in spear_landing['animations'].values())} "
        f"landing-effect frames, {len(spear_landed['animations'])} landed spear variants, "
        f"{len(sections['sections'])} sections"
    )


if __name__ == "__main__":
    main()
