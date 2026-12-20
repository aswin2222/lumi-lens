# Lumi Lens

An offline-first AI app in English, Telugu, Hindi and Tamil. Point at things and
hear their names, train with friends without internet, and get walking help if
you cannot see well.

## The five parts

| Part | What it does |
|---|---|
| **Scan** | Tap anything in the camera. It shows and says the name, and Lumi answers questions about it |
| **My words** | Every word you found, with its photo. **Friends found** is the online room on Serverpod |
| **Coach** | Seven exercises, counted and scored on the phone, with spoken help |
| **Arena** | Gym challenges between phones. No internet, no server, no account |
| **Guard** | VisionGuard: says and vibrates when something is in the way |

## Arena: challenges with no internet

- One phone is the host. Phones find each other with Google Nearby Connections
  (Bluetooth and Wi-Fi), and also over a shared Wi-Fi or hotspot. Whichever
  works first is used. Up to 8 people.
- The host sends the room, the exercise, the start and the ranking. Every
  repetition has its own number, so one that arrives twice counts once and one
  that is lost is sent again.
- All phones start together: each measures how long a message takes and starts
  its countdown to match.
- Ranking: most valid repetitions, then better form, then fewer invalid ones,
  then a shared place.
- If a phone drops out, it joins again by itself. Results that could not be
  confirmed are marked.
- Every phone keeps the result in **History**, also after a restart.

A repetition counts only after a valid start position, enough movement, good
alignment and a return to the start. Counting pauses when the body is not seen
well. Form is an estimate, not medical advice.

**Still to check on real phones:** joining and rejoining over Bluetooth, the
start in step, and fair counting for different bodies. Automatic tests cover the
rules and a full game over Wi-Fi sockets on one computer.

## Where things are

| Place | What it does |
|---|---|
| `lens_vaani_flutter/lib/ui.dart`, `figure.dart`, `buddy.dart` | Colours, buttons, exercise figures, the mascot |
| `lens_vaani_flutter/lib/coach.dart` | The rules for counting and scoring |
| `lens_vaani_flutter/lib/arena/radio.dart` | Phone to phone: Nearby and Wi-Fi |
| `lens_vaani_flutter/lib/arena/arena.dart` | The room: host, players, start, ranking |
| `lens_vaani_flutter/lib/arena/records.dart` | Saved challenges |
| `lens_vaani_flutter/lib/visionguard/guard_eyes.dart` | The three models VisionGuard sees with |
| `lens_vaani_flutter/lib/visionguard/guard_rules.dart` | What it says, and when |
| `lens_vaani_flutter/lib/ai/` | Gemma on the phone |
| `lens_vaani_flutter/android/.../NearbyRadio.kt` | Nearby Connections |
| `lens_vaani_server/` | Serverpod: online rooms, shared photos, local words |

## VisionGuard is an extra help, not a replacement

It can miss things and it can be wrong. It never says a way is safe and never
gives distances in numbers. It has not been tested by blind people or mobility
trainers, and must be before anyone relies on it. A white cane or guide dog is
always needed.

How the hole model did on photos it had never seen:

| Test | Result |
|---|---|
| Potholes found | 81% of 203 |
| Open or broken manholes found | 76% of 170 |
| Ordinary photos with a wrong warning | 4% of 157 |
| Good, closed manhole covers with a wrong warning | 26% of 164 |

A moving phone on a real street will do worse, and that has not been measured.
Open roadside drains were not in the photos. Stairs and water were checked on
sample photos only.

## Credits

- EfficientDet-Lite0 from Google MediaPipe, trained on COCO (Apache 2.0).
- DeepLab v3 MobileNetV2, trained on ADE20K, from TensorFlow (Apache 2.0).
- The hole model was trained for this app, starting from MobileNetV2, on
  [Potholes Detection](https://universe.roboflow.com/project-ssayl/potholes-detection-d4rma)
  (CC BY 4.0),
  [pothole-detection-dataset](https://huggingface.co/datasets/rupesh002/pothole-detection-dataset)
  (MIT) and
  [manhole-4.1](https://universe.roboflow.com/shengteng/manhole-4.1-8l9kp)
  (CC BY 4.0). Ordinary photos from COCO taught it what is not a hole.

## Build and run

Needs Flutter 3.47 and `dart pub global activate serverpod_cli 4.2.0`.

    cd lens_vaani_flutter && flutter test
    cd lens_vaani_flutter && flutter build apk --release \
      --target-platform android-arm64 \
      --dart-define=SERVER_URL=https://lensvaani.api.serverpod.space/
    cd lens_vaani_server && serverpod cloud deploy

Lumi's answers need the Gemma model. The app downloads it once, from
**My words**, **Works without internet**. There is no AI key in this project.
