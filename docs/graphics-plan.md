# Graphics upgrade plan (started 2026-12-28 night)
Cause: procedural primitives + flat materials. Fix in stages, validate each with Godot headless + screenshot render, watch mobile perf.
- G1 Real models (CC0, mint.gg): modern-fighter-jet (player), low-poly-fighter-jet (enemy jet), vtol drone, sci-fi dropship (bomber/boss), heli model or improved procedural. ~19k tris each, 1.9m long, embedded PBR textures. Scale ~3.2 player / enemies by kind; tint variants per plane/enemy; keep flames/trails/rotors meta hooks.
- G2 Lighting/post: ACES tonemap, glow, adjustment saturation/contrast, fog depth, sun shadows, sky shader/HDRI-like gradient + sun disc, ambient from sky.
- G3 Environment: ocean shader upgrade (normals, foam, reflection tint), island textures/vegetation density, cloud sprites/shader puffs, distant mountains haze.
- G4 Effects: explosion fireball/smoke/sparks richer, muzzle, missile smoke, damage states, UI polish.
Models downloaded to assets/models/ (CC0). Orientation to verify by render test.
