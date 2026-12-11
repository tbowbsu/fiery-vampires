# Nightfall

A small isometric Vampire Survivors-style prototype built with Flutter and
Flame. Survive within the bounded Hollow Woods arena while creatures close in;
your character automatically fires toward the nearest foe in the direction you
last moved, falling back to the nearest enemy otherwise.
Shots keep flying through every foe, striking each one once. The arena is a
2,160-by-2,160-unit square. Spawn frequency and enemy health each increase by
25% of their starting values per minute, with spawn frequency capped.
Each brute kill awards 250 points; other enemies award 100 points. You start
with 100 health. Common enemy contact initially deals one-third of starting
health; brutes and bosses deal twice that, and enemy damage scales with their
health at spawn. Swift stalkers spawn closer to the player than hulking
brutes; the Hollow Warden arrives later as the boss. A defeated foe has a 2%
chance to drop a pickup when you are below maximum health; pickups restore 50%
of maximum health. Hits briefly stop the
action, grant 0.5 seconds of invulnerability, and boost your movement speed by
50% for 0.5 seconds. Enemy health rises as the run goes on, with bars above
foes showing their remaining health. Your best score is
saved locally between sessions. Score-earned chests start at 2,500 points, and
the next score requirement grows by 250 after each selection. Choose one of
three chests for an upgrade: critical chance
(capped at 75%), critical damage (uncapped), bolt damage and speed (30% per
pickup), firing speed, bullet size (up to 500%), movement speed, orbiting
orbs that deal twice your bolt damage per hit and scale with bolt-damage upgrades,
the Sonic Boom fan (three sonic waves on unlock, then one
additional wave per upgrade), Kindling Shots, Vampiric Bolts, or 25% more
maximum health (which also restores the added health). Vampiric Bolts heal for
1% of bullet damage per pickup, up to 100%. Kindling Shots ignite an enemy after five bullet hits,
dealing 100% of those hits' damage over five seconds; each additional pickup
adds 20 percentage points to that scaling. Another five hits add their burn
damage to the remaining damage and refresh the duration. The white portion of
an enemy's health bar shows its remaining burn damage.
Upgrades can appear again and stack. Critical hits flash with a bright impact
burst.
The shared active item slot is triggered with **E** or its HUD button; picking
either active item in a chest equips it. The Stopwatch slows enemies to 50%
speed, then 25%, then freezes them for eight seconds (20-second cooldown).
Dash Boots dodge-roll in the last movement direction, including diagonally,
with equal camera-space distance and 0.3 seconds of invulnerability;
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
- Use the pause button or **Escape** to pause and resume. The game also pauses
  when the app loses foreground access or the screen turns off; resume manually.
- Use the **on-screen joystick** on touch devices; its directions are
  camera-relative too.
- Attacks are automatic; stay moving to avoid enemies.

When you die, the results screen offers one rewarded continue per run. A
completed Android test ad returns you with half of maximum health and ten seconds of
invulnerability. The app preloads a test ad while the main menu is open;
tap **Watch Test Ad to Continue** to view it. An
internet connection and an Android device or emulator with Google Play
services are required. If the ad fails to load or is dismissed before earning
the reward, the run remains unchanged and you can retry. Test ads are not
available on desktop or web.

The Android app ID and rewarded ad unit ID are Google's public test IDs; these
ads do not generate revenue. Before publishing with real ads, configure your
own AdMob IDs and implement any required privacy and consent handling.