# Creator handoff · Nexus Protocol

[Open the offline recording desk](Recording.html) to filter the script, print selected lines or audition local WAVs by filename. It starts on the Engineer. No browser upload or microphone permission is needed.

**التسجيل بعد إنهاء اللعبة** — كل الحوار متاح الآن مترجماً. دورك المقترح هو المهندس، وله ٢٢ مقطعاً بالأردنية. افتح [النص](Script.md) وسجّل كل سطر في ملف WAV مستقلّ بالاسم المكتوب فوقه. ضع تسجيلاتك في مجلّد `audio/voice/ar/` داخل مشروع غودوت، أو في `voice/ar/` بجانب ملف تشغيل اللعبة. يمكنك تجربة أول سطر من الأرشيف بعد بدء القصة. كل سطر ينقصه تسجيل يبقى مقروءاً على الشاشة.

The game works with zero voice files. No personal voice, likeness, consent, credit or final character decision has been assumed. The following package groups the remaining decisions into one pass.

| Status | Material or decision |
|---|---|
| Already completed | [Recording script](Script.md) grouped by role, Jordanian Arabic and English. [Recording sheet](Recording.csv) with all 54 IDs, exact filenames, speaker, chapter, scene, trigger, script and subtitle text, direction, estimated seconds, processing route and status. [Cue and shot register](Cinematics.md) includes spoilers. |
| Already completed | Editable [cast](../../narrative/cast.json), [dialogue](../../narrative/lines.json), archive replay, individual WAV discovery, subtitle fallback, filters, score crossfades, dialogue volume and timing adjustment. |
| Deferred | Personal takes for the Engineer, final listening and dialogue approval. Other authors or performers can remain unvoiced. |
| Deferred | Replace the generic creator credit in both languages if desired. Confirm role names, spelling, authorized credits and acknowledgments before release. |
| Optional | Name the silent first-person protagonist, adapt the title art, revise dialogue, localize additional production material, record other roles or choose a primary ending for a trailer. All four endings remain playable. |
| Mandatory before publishing personal material | Confirm usage rights and attribution for every supplied recording or replacement asset. Keep masters and consents private. Only deliver the chosen takes to the audience with permission. |
| Mandatory for course evaluation | Verify the actual guide, academic rules and appendices with the instructor. Follow the [human playtest plan](../academic/Playtest.md), record the actual findings and complete personal evidence independently. The [course register](../academic/README.md) lists the open items. |
| Mandatory after replacement | Listen to the final takes on the presentation machine and verify the rebuilt game in both languages. Check the launch, save, pause and playback procedures below before distributing a voiced build. |

## Record by character

Times estimate finished audio for one language across **all** branches. They exclude extra takes and editing. Different performances may use different lengths.

| ID | Current role | Takes | Approximate seconds | Direction and runtime treatment |
|---|---|---:|---:|---|
| ENG | The Engineer · المهندس | 22 | 115.8 | Creator's proposed part. Speak naturally in Jordanian Arabic, close and restrained. A confident technician becomes someone afraid of what he did. The game applies a radio filter. |
| NX | Nexus · نِكسس | 18 | 73.6 | Precise and clinical. Keep the delivery steady even when the system is wrong. Filtered intercom in the room. |
| COPY | Lina, digital instance · لينا، النسخة | 10 | 50.2 | Human and curious, with slightly unusual pauses. The sound comes from a point in the room. |
| LINA | Lina, original · لينا، الأصل | 4 | 25.7 | Restrained memories, then one frightened live response. World-positioned memory channel. |
| Total | All roles | 54 | 265.3 | About 4 minutes and 25 seconds for a complete language set. |

1. Use a quiet, soft-furnished space. Keep the microphone 15–20 cm away, slightly off axis. Keep posture, room and microphone gain consistent. Save one room-tone sample separately for editing.
2. Record each line dry, with no music or radio effects. Use the emotion and speaker note above the take. Keep a short natural pause at each end. Leave peaks around −12 to −6 dBFS, avoiding clipping.
3. Preserve masters privately at the recording quality of your choice. For the game, use one uncompressed mono PCM **16-bit WAV at 48 kHz** per ID. Strip take numbers from the release filenames. Match case exactly, e.g. `ENG_CH00_001.wav`. Do not concatenate lines.
4. Use the CSV as a tracking sheet. Update its recording status as each take is approved. Runtime lookup depends on files and IDs, so marking “recorded” on the sheet alone never enables sound. Never substitute an unauthorized imitation for a missing voice.

## Install once

For each location in the table, the game checks a language subfolder (`ar/` or `en/`) before checking the same filename directly in that location. The first usable file wins. An unqualified file therefore supplies both languages and can override a more specific file in a lower-priority location.

| Priority | Base folder | How to use it |
|---|---|---|
| 1 | `voice/` beside the running desktop executable | Example on Windows or Linux, `voice/ar/ENG_CH00_001.wav` beside the game. No rebuild required. The editor's executable is Godot itself, so prefer the project folder when developing. This search location is skipped on web. |
| 2 | `user://voice/` | An optional per-device override inside the game's own application data. Godot's Project menu can open the user data folder. Keep QA overrides separate from delivery. |
| 3 | `res://audio/voice/` | The portable project path. Copy into `audio/voice/ar/` and optionally `audio/voice/en/`. Let Godot import the WAV files, keep looping disabled and rebuild exports, including web. |

To hear Arabic while English subtitles are selected, intentionally put that take directly in the base folder. To keep an unrecorded language subtitle-only, use the matching language subfolder exclusively. A missing file leaves the full script, speaker label and estimated duration intact.

## Names, script and credits

- In `narrative/cast.json` edit the paired display strings under `people`, `creator` and `title`. Keep the stable IDs ENG, NX, COPY and LINA. The first-person protagonist is deliberately unnamed. The title and creator fields feed the credits. Printed names in world props, title typography, archive text and dialogue need a separate editorial consistency pass if a fictional name or brand changes.
- In `narrative/lines.json` edit `ar`, `en`, `subtitle_ar`, `subtitle_en`, `direction` and estimated `seconds` as needed. Preserve cue IDs, scene order, triggers and filenames. The director binds the ordered entries of each scene. Mirror approved revisions in the script and CSV. These documents are reference copies.
- For replacement art, retain dimensions, orientation and transparency where an existing surface depends on them. Keep backups outside the project, retain the resource path, let Godot reimport and inspect every use in the title, apartment and archive. Include authorized license and origin details in the distribution.

## Acceptance pass

1. Add only the first Engineer file and run the opening. Check the initial Nexus caption is readable without a voice. The engineer should be heard after the alarm. Verify no clipped syllables or overlapping line changes.
2. Pause during the line and resume. Open Archive and choose the communications tab, replay the line and compare with the selected language. A recording plays for its actual duration plus a quarter-second tail. The director adds a short hold and keeps the minimum shot length. A cue without WAV uses its estimated duration.
3. Compare Arabic and English, the shared filename behavior, subtitle size and the master, music, effects, ambience and dialogue controls. Listen on headphones and the actual classroom speakers for room position, masking and gain. The archive uses centered playback. Listen to the Engineer, a system message, the digital copy and an archived memory.
4. Skip a cinematic and inspect the archive. Save and resume before the final choice, inspect all unlocked paths, then check post-credits playback. Test desktop overrides in a clean extracted build. For web, verify the rebuilt pack with a fresh page load and user input to enable audio.
5. Run `godot --headless --script res://tests/RadioTest.gd` in the project root after importing. It generates short silent WAVs in a temporary test folder and removes them. Automated timing and routing checks cannot establish the quality of a human performance.
