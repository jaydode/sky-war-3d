# Sky War 3D ✈️🔥 v2

لعبة حرب طيارات ثلاثية الأبعاد بمحرك Godot 4.3.

## الأطوار
- **المراحل (Campaign):** 12 مرحلة، كل مرحلة بهدف إصابات وأجواء مختلفة (نهار/غروب/ليل/فجر)، وكل 3 مراحل مرحلة زعيم قوية، والمرحلة 12 زعيم أخير ضخم. التقدم محفوظ.
- **البقاء (Survival):** موجات لا نهائية بتتصاعد، زعيم كل 30 إصابة، وأفضل نتيجة محفوظة.

## الحظيرة
4 طائرات: Falcon F-16، Viper X السريعة، Titan Bomber الثقيلة، وهليكوبتر Apache بروّار دوّار ومنصات صواريخ. تُشترى بالعملات.

## الأسلحة والمعدات
ترقيات محفوظة: مدافع (حتى 4 مستويات)، صواريخ موجهة، درع هيكل، محرك، ودرع طاقة متجدد.

أعداء متنوعون: مقاتلات، درونات سريعة، قاذفات ثقيلة، هليكوبترات معادية، وزعماء. مكافآت تسقط أثناء القتال: إصلاح، درع، إطلاق سريع، عملات.

التحكم: اسحب بإصبعك لتحريك الطائرة، والتصويب تلقائي. الـAPK بينبنى بـ GitHub Actions.

## v3.0 — Physics update
- Flight model: velocity/inertia, BOOST/BRAKE throttle, high-G turn (both), stall, barrel roll (ROLL), SPD/ALT/G/wind HUD
- Lock-on reticle + lead pipper; player missiles need lock, proportional-navigation guidance with turn limit
- Enemy homing missiles with MISSILE ALERT; FLARES decoys; break-turn/roll evasion
- Enemy steering/banking/evasion/separation; burning wrecks + debris fall with gravity
- Wind, cloud turbulence/whiteout/lock-break, ground effect, island/ocean crash, PULL UP warning, speed lines, sonic ring

## v4.0 — Graphics update
- Real CC0 aircraft models (mint.gg): player fighter, enemy jet/drone/heli, dropship bomber/boss
- ACES tonemap, glow, color adjustment, sky curves, sun shadows
- Layered islands, puffy clouds, snow-cap mountains, ocean foam shader
- Layered explosions (fireball/smoke/sparks/shockwave), tracers, rounded UI, damage vignette
