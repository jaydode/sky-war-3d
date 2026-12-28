import pathlib,sys
lines=pathlib.Path.home().joinpath("workspace/dev/sky-war-3d/main.gd").read_text().splitlines()
def ex(a,b): return "\n".join(lines[a-1:b])
def find(s):
    for i,l in enumerate(lines):
        if s in l: return i+1
stage=sys.argv[1]
if stage=="g3":
    prompt=f"""GRAPHICS G3 environment, Godot 4.3 mobile game main.gd excerpts. ONLY one unified diff, proper @@ headers, context EXACT, no prose/fences.
Implement (keep perf similar):
1. Islands layered: sand base wider flatter, grass top offset, rocky cliff ring cylinder between, 5-7 trees varied greens/heights, 3 rocks, random scale 0.8-1.6 rotation.y. Colors grass (0.13,0.45,0.22) sand (0.93,0.82,0.58) cliff (0.45,0.38,0.32).
2. Clouds puffier: 7 spheres 2 layers scale y 0.75 alpha 0.88, grey-blue underside (0.82,0.87,0.95,0.85), random scale 0.9-1.9, y 8..30, keep 26.
3. Mountains: blue-grey (0.36,0.42,0.55) cone + white snow cap top third + smaller side peak, keep 9.
4. Ocean shader: foam sparkle hash noise smoothstep(0.92,1.0)*0.25 white; wave_height 0.28; normal perturb 0.035; water (0.015,0.24,0.48) deep (0.005,0.06,0.16); spec pow 140 emission 0.9; update water_color param.
Valid 4.3. cylinder()/sphere() helpers as in excerpt.
Ocean shader:
```gdscript
{ex(find('const OCEAN_SHADER_CODE'),find('var ocean_shader')-1)}
```
World build:
```gdscript
{ex(find('ocean_shader.set_shader_parameter("water_color"'),find('snd_shoot = AudioStreamPlayer.new()')-1)}
```"""
elif stage=="g4":
    prompt=f"""GRAPHICS G4 effects+UI polish, Godot 4.3 mobile game main.gd excerpts. ONLY one unified diff, proper @@ headers, context EXACT, no prose/fences.
Implement:
1. explode(): layered - fireball sphere emissive expanding+fading via tween (effects ttl), sparks amount up (60/120), smoke particles dark grey rising slower second emitter, shockwave ring torus expanding fading, flash light range/energy up big. Billboard particle quads, color ramp orange->dark red alpha fade.
2. Bullet tracers: longer thinner cylinder, emissive 3.2, add small glow sphere; enemy red.
3. Muzzle flash already exists - scale up slightly + light energy 3.
4. HUD/menu buttons: make_button style - rounded corners radius 14, semi-transparent dark blue bg, accent border 2px, hover/pressed brighter, font size 30. Health/shield bars rounded via theme styleboxes if simple.
5. Damage vignette: red ColorRect edges? Simple full-rect red alpha pulse on damage_player (var dmg_overlay created in build_ui, alpha set 0.28 on hit, decays in _process anchor flight_label). 
Valid 4.3 mobile safe.
explode excerpt:
```gdscript
{ex(find('func explode'),find('func explode')+45)}
```
make_button excerpt:
```gdscript
{ex(find('func make_button'),find('func make_button')+25)}
```
fire_bullet excerpt:
```gdscript
{ex(find('func fire_bullet'),find('func fire_bullet')+12)}
```
damage_player excerpt:
```gdscript
{ex(find('func damage_player'),find('func damage_player')+20)}
```"""
pathlib.Path(f'/tmp/prompt-{stage}.txt').write_text(prompt);print(len(prompt))
