# GTA VI: Arcade Racing — Prototype v0.1.0

An original, offline-friendly arcade racing prototype inspired by open-world street racing games. This is a fan-made prototype and is not affiliated with Rockstar Games or the Grand Theft Auto franchise. It uses original placeholder/vector car art and does not include GTA VI assets.

## Included
- Third-person-style chase view with pseudo-3D road rendering
- 5-car race field (player + 4 AI rivals)
- 3-lap race and free-drive mode
- Touch controls: steer, gas, brake, nitro
- Speedometer, lap, position, timer
- Lightweight canvas rendering, capped device pixel ratio for mobile performance

## Important scope
This is a first playable prototype, not a PS5-quality 3D game. Cars and scenery are currently drawn with lightweight canvas shapes. Police pursuits, real 3D car models, garage customization, story characters, and the full eight-track map are planned for later versions.

## Build Android APK
Requires Node.js 20 and Java 17.

```bash
npm install
npx cap add android
npx cap sync android
```
Then open `android/` in Android Studio and build:
**Build > Build Bundle(s) / APK(s) > Build APK(s)**

For an existing Android folder, use `npm run android:sync`.

## Controls
- Left / Right: steering
- GAS: accelerate
- BRAKE: slow down
- N2O: nitro boost
- Keyboard fallback: arrows/WASD and Space for nitro

## Suggested next milestones
1. Add proper 3D scene and optimized low-poly vehicle models.
2. Add garage and selectable car roster.
3. Add police pursuit and bounty system.
4. Add track selection and five-lap option.
5. Add repair/tuning parts and save progress.
