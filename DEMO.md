# The 3-minute demo

**Before you go on**
- Two phones, charged, with `release/LensVaani_Gemma3_Offline_AI.apk` installed and both in room `HACK1`.
- Volume up. Language set to Telugu. In **My words**, download the **language pack**, **offline voice**, and verify **Offline AI (Gemma 3 1B)** shows **Offline AI Ready** via **Run Test**. Then test once in airplane mode.
- Practise with the objects you will use: mug, water bottle, phone, laptop,
  keyboard, backpack, pen or banana. Plain background, good light.
- Mark the floor where the squatter stands: sideways, 2 to 3 metres away.

| Time | Do | Say |
|---|---|---|
| 0:00 | Hold up the phone | "Most learning apps speak English first. Ours speaks your language, and it can see." |
| 0:20 | Scan a mug, then something from a judge | "The phone names it by itself. The camera is the app." |
| 0:45 | Hold the microphone and say the Telugu name | "It also checks how you say it." |
| 1:00 | Tap "Share to room"; show phone 2 | "The photo is in Serverpod storage, and it is already on the other phone." |
| 1:20 | A judge does 5 squats | "It counts, scores the form and tells you what to fix." |
| 2:10 | Show the leaderboard on phone 2 | "Serverpod streams every rep live." |
| 2:30 | Airplane mode, scan again | "Recognition and these words work with no internet." |
| 2:45 | Close | "Next: more languages and more words from every district." |

**If something goes wrong**
- Wrong name: move closer, use a plain background and tap the middle of the object.
- Squats not counted: step back until your head and feet are in view.
- Room says "No connection": check the internet. It joins again by itself.

**Be accurate with the judges**
- Say "everyday objects", not "any object".
- Say "video never leaves the phone". Photos are uploaded only when you share them.
- Vision uses ML Kit + EfficientNet-Lite2; generative descriptions and Q&A run 100% on-device via Google **Gemma 3 1B IT Q4** (`.litertlm`, LiteRT-LM), translated by ML Kit; connected rooms and leaderboards use **Serverpod**.
- For airplane-mode Q&A, use the typed question box if the phone's system speech recognizer requires internet.
