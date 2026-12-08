# Nightfall

A small isometric Vampire Survivors-style prototype built with Flutter and
Flame. Survive within the bounded Hollow Woods arena while creatures close in;
your character automatically fires toward the nearest foe in the direction you
last moved, falling back to the nearest enemy otherwise.
Shots keep flying through every foe, striking each one once. The arena is a
2,160-by-2,160-unit square, and enemy spawns become more frequent over time.
Each enemy kill awards 100 points, and you start with three lives; enemy
contact costs one life. Swift stalkers spawn closer to the player than hulking
brutes; the Hollow Warden arrives later as the boss. A defeated foe has a 1%
chance to drop a life when you are below your maximum. Hits briefly stop the
action, grant 0.5 seconds of invulnerability, and boost your movement speed by
50% for 0.5 seconds. Enemy health rises as the run goes on, with bars above
foes showing their remaining health. Your best score is
saved locally between sessions. Score-earned chests start at 2,500 points, and
the next score requirement grows by 250 after each selection. Choose one of
three chests for an upgrade: critical chance
(capped at 75%), critical damage (uncapped), bolt damage and speed (30% per
pickup), firing speed, bullet size (up to 500%), movement speed, orbiting
orbs that deal half your bolt damage per hit and scale with bolt-damage upgrades,
the Sonic Boom fan (three sonic waves on unlock, then one
additional wave per upgrade), or +1 maximum life (which also restores one life).
Upgrades can appear again and stack. Critical hits flash with a bright impact
burst.
The shared active item slot is triggered with **E** or its HUD button; picking
either active item in a chest equips it. The Stopwatch slows enemies to 50%
speed, then 25%, then freezes them for eight seconds (30-second cooldown).
Dash Boots dodge-roll through enemies with 0.3 seconds of invulnerability;
each pickup adds 20% roll distance and reduces their cooldown by one second,
down to three seconds.
Sound effects use Flame Audio and original generated clips in `assets/audio/`.
Replace those WAV files with final sound assets while keeping their filenames,
or update the mappings in `lib/game_audio.dart`.
Starting at one minute, the Hollow Warden returns every minute with a growing
health pool, heavier contact damage, and slow projectiles fired every two
seconds. Defeating one opens an upgrade chest selection.

## Run

```sh
flutter pub get
flutter run
```

Choose **Start Game** on the main menu to begin a run. Use the back arrow
during a run, or **Main Menu** on the results screen, to return to the menu.
Returning to the menu ends the current run.

Open **Settings** from the main menu to adjust sound volume in 10% steps,
toggle sound effects, or move the touch joystick to the right. These settings
are saved between app launches and apply to the next run.

## Controls

- **WASD** or **arrow keys** to move relative to the camera on desktop.
- Use the **on-screen joystick** on touch devices; its directions are
  camera-relative too.
- Attacks are automatic; stay moving to avoid enemies.

When you die, the results screen offers one rewarded continue per run. A
completed Android test ad returns you with one life and ten seconds of
invulnerability. The app preloads a test ad while the main menu is open;
tap **Watch Test Ad to Continue** to view it. An
internet connection and an Android device or emulator with Google Play
services are required. If the ad fails to load or is dismissed before earning
the reward, the run remains unchanged and you can retry. Test ads are not
available on desktop or web.

The Android app ID and rewarded ad unit ID are Google's public test IDs; these
ads do not generate revenue. Before publishing with real ads, configure your
own AdMob IDs and implement any required privacy and consent handling.