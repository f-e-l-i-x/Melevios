# Mission Elevator — iOS Remake

A loving native iOS remake of **Mission Elevator** (Eurogold / Micropool, 1986),
the beloved C64 arcade-adventure by Rolf Lakämper — rebuilt with Swift +
SpriteKit, hand-made C64-palette pixel art and synthesized chip-tune sound
effects. No third-party dependencies, no downloaded assets: everything is
generated in code.

![Genre](https://img.shields.io/badge/genre-shoot'em%20up%20%2F%20platformer-purple)
![Tech](https://img.shields.io/badge/tech-Swift%20%2B%20SpriteKit-orange)

## The mission

The FBI is being blackmailed: a bomb ticks on the **62nd floor** of a hotel.
Fight your way up through **9 sections**, examine every corner for the
**18 hidden direction signs**, and defuse the bomb before the countdown
(**999**) runs out — with only **8 agents (lives)**.

## Faithful details from the original

- **Hotel**: 62 floors in 9 sections, masses of elevators (patrolling when
  empty), doors that only open **from the right side**, curtains, candles,
  paintings, plants, chairs, tables, long-case clocks, doric columns,
  sockets, fire hoses, receptions and a bar.
- **Keys**: the universal key **K1** waits at each section's reception and
  opens the blue doors; the **porter** hides behind one of them and liberally
  hands out the **ED** key for the emergency door to the next section
  (no way back!).
- **Signs**: 2 per section, hidden at random in examinable furniture. Each is
  a direction (←→↑↓). At the bomb you must walk the keypad from the flashing
  button along *all 18 directions* — missed signs mean guessing.
- **Hostile agents** come out of curtains and elevators, shoot standing or
  ducked, some stab you at close range, and get faster the higher you climb.
  Duck or jump to dodge; shoot back (200 points, **400 in the dark**).
- **Gimmicks**: money under paintings **bribes** enemy agents into whispering
  where signs hide; the barkeeper trades floor tips for a drink (alcohol
  swaps your controls!); the **fire hose** blacks out the hotel (matches are
  behind plants); the clocks play the Westminster chimes; chairs let you rest
  (pauses the countdown); sockets... be careful with sockets.
- Behind doors: the porter, a hostile agent — or **a woman** (close the door
  like a gentleman, or press fire and lose 100 points).
- Elevator deaths return you to the floor where you boarded, left of the shaft.
- Defusing the bomb rewards the classic **+100 points**.

## Building

1. Open `MissionElevator.xcodeproj` in **Xcode 16 or newer** on your Mac.
2. Select the *MissionElevator* scheme and an iPhone/iPad simulator — or your
   device (set your development team under *Signing & Capabilities* first).
3. **⌘R**. The app runs landscape-only, iOS 16+.

## Controls

| Action | Touch | Keyboard (Simulator/iPad) | Gamepad |
|---|---|---|---|
| Walk | ◀ ▶ | ← → / A D | D-pad / stick |
| Jump / elevator up | ↑ | ↑ / W | D-pad up |
| Duck / elevator down | ↓ | ↓ / S | D-pad down |
| Shoot | ✱ (large button) | Space / J | A |
| Examine | ? | E / K | X |

Stand in the middle of an elevator car and press up/down to ride it. Examine
*everything* — and note down the directions you find, agent. Good luck!

## Project layout

```
MissionElevator/
├── App/            SwiftUI entry point hosting the SpriteKit view
├── Engine/         C64 palette, pixel-art/texture generator, 5x7 pixel font,
│                   sprite maps, chip-tune synthesizer
├── Model/          hotel generator (floors, shafts, items, signs), game state
├── Scenes/         title, gameplay (+combat/examine/mini-games), bomb keypad,
│                   game over
└── UI/             HUD bar and touch/keyboard/gamepad input
```

*Based on the game description in the [C64-Wiki article](https://www.c64-wiki.com/wiki/Mission_Elevator). This is a fan remake homage; all code and art here are original.*
