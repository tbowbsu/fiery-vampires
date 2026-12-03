# Nightfall

A small isometric Vampire Survivors-style prototype built with Flutter and
Flame. Move through the Hollow Woods while creatures close in; your character
automatically fires at the nearest enemy. Each enemy kill awards 100 points,
and your best score is saved locally between sessions. Every 2,500 points,
choose one of three chests for a powerful upgrade: critical chance, projectile
damage, movement speed, or rotating contact-damage orbs. Upgrades can appear
again and stack; critical chance over 100% adds additional critical damage.

## Run

```sh
flutter pub get
flutter run
```

## Controls

- **WASD** or **arrow keys** to move on desktop.
- Use the **on-screen joystick** on touch devices.
- Attacks are automatic; stay moving to avoid enemies.

When you die, a results overlay displays a reserved ad area. Replace the
`AdPlaceholder` widget in `lib/main.dart` with the ad provider widget when
integrating an ad SDK.