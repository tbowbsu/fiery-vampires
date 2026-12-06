# Nightfall

A small isometric Vampire Survivors-style prototype built with Flutter and
Flame. Survive within the bounded Hollow Woods arena while creatures close in;
your character automatically fires at the nearest enemy, and shots keep flying
through every foe, striking each one once. The arena is a 2,160-by-2,160-unit
square, and enemy spawns become more frequent over time. Each enemy kill awards
100 points, and you start with three lives; enemy contact costs one life.
Swift stalkers and hulking brutes pursue you; the Hollow Warden arrives later
as the boss. A defeated foe has a 1% chance to drop a life when you are below
your maximum. Hits briefly stop the action and grant 0.5 seconds of
invulnerability. Your best score is saved locally between sessions. Every
2,500 points, choose one of three chests for an upgrade: critical chance,
bolt damage, firing speed, bolt speed, movement speed, life-pickup reach,
orbiting contact-damage orbs, or +1 maximum life (which also restores one
life). Upgrades can appear again and stack; critical chance over 100% adds
additional critical damage.
The shared active item slot is triggered with **E** or its HUD button; picking
either active item in a chest equips it. The Stopwatch slows enemies to 50%
speed, then 25%, then freezes them for eight seconds (30-second cooldown).
Dash Boots dodge-roll through enemies with 0.3 seconds of invulnerability;
each pickup adds 20% roll distance and reduces their cooldown by one second,
down to three seconds.
Sound effects use Flame Audio and original generated clips in `assets/audio/`.
Replace those WAV files with final sound assets while keeping their filenames,
or update the mappings in `lib/game_audio.dart`.
At one minute, the Hollow Warden arrives with a large health pool, heavier
contact damage, and slow projectiles fired every two seconds. Defeating it
opens an upgrade chest selection.

## Run

```sh
flutter pub get
flutter run
```

## Controls

- **WASD** or **arrow keys** to move relative to the camera on desktop.
- Use the **on-screen joystick** on touch devices; its directions are
  camera-relative too.
- Attacks are automatic; stay moving to avoid enemies.

When you die, a results overlay displays a reserved ad area. Replace the
`AdPlaceholder` widget in `lib/main.dart` with the ad provider widget when
integrating an ad SDK.