# Sky War 3D - Physics Upgrade Plan (v3)

Budget cap: 5,000,000 tokens (user raised 2026-12-28, wants results). Models: glm-5.3-flash for lighter stages, strongest available catalog model (kimi-k3.1-pro verified working; glm-5.3 and deepseek-v4-pro returned 503 upstream on first test) for complex stages.
Method: one subsystem per call, unified diff only, Muse reviews + Godot --check-only locally after each stage, commit per stage.

Inspired by Ace Combat-style feel: bank-to-turn, high-G turns that bleed speed, stall, missile lock-on + flares + break turns, clouds breaking locks, weight/inertia.

## Stage 1 - Player flight physics
- Velocity/inertia model replacing lerp-to-target: acceleration, drag, turn rate limited by speed, bank-to-turn coupling, pitch inertia.
- Throttle: BOOST / BRAKE touch buttons; airspeed variable; world streaming speed follows airspeed; FOV + shake scale with speed.
- High-G turn: boost+brake together = tighter turn, bleeds speed; stall below threshold: nose drop, control loss, warning, recovery by diving/boosting.
- Barrel roll button (evasion, brief invulnerability to bullets), G-force meter, speed/altitude HUD.
- Helicopter variant: hover drift, tilt-to-accelerate, slower throttle, no stall, stronger damping.

## Stage 2 - Weapons & missile physics
- Bullets inherit player velocity, slight spread, tracer drop at range.
- Missile lock-on: acquisition time, lock reticle + tone, only fire locked; proportional-navigation guidance with turn-rate limit, proximity fuse, self-destruct at max range.
- Enemy/boss homing missiles with MISSILE ALERT warning; FLARE button (cooldown) decoys missiles; break-turn evasion bonus.
- Lead pipper for guns on locked target.

## Stage 3 - Enemy AI & wreck physics
- Enemies fly with velocity/banking, turn-rate limits, evasion rolls when locked or damaged, formation offsets, dive/climb attacks, separation between enemies.
- Death: burning wreck falls with gravity + spin + smoke trail, explodes on ocean impact; debris pieces with physics.
- Collision momentum: ramming damage scales with relative speed.

## Stage 4 - World physics & polish
- Wind gusts affecting player, bullets, clouds; turbulence shake in clouds; clouds break missile lock and add drag.
- Island/ocean collision, soft altitude ceiling/floor, ground-effect lift near ocean.
- Speed lines at boost, sonic ring, control tuning pass, HUD warnings (STALL / MISSILE / PULL UP).
