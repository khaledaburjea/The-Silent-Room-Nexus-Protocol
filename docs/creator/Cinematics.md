# Shot register · The Silent Room

**Story spoilers.** Cue IDs in [Recording.csv](Recording.csv) are the recording stems. For example, ENG 004 in the CH1 row means `ENG_CH01_004.wav`. The script, speaker directions and actual subtitle text live in [Script.md](Script.md) and [lines.json](../../narrative/lines.json). The tables follow the director's playback order within each scene.

## Timing and control rules

- [Director.gd](../../narrative/Director.gd) holds the beat list. [Main.gd](../../core/Main.gd) owns the story state, input, camera, transition, skip and checkpoint boundaries. [Overlay.gd](../../ui/Overlay.gd) supplies letterboxing, captions, transitions and the credits.
- The times below are approximate seconds with the shipped subtitles and no personal audio. There is no frame rounding in the estimates. A voiced beat lasts at least the larger of its authored minimum and the measured clip length plus 0.25 seconds of tail and 0.48 seconds of hold. A missing cue uses its script estimate plus the same 0.48-second hold. The director waits for playback to finish.
- Every directed dialogue scene records its ordered cue IDs in the save before the camera begins. Pause with **P** or the on-screen control. **Space**, **Enter** or **Skip** closes the current sequence. A skip clears blackout and voice playback, then enters the same destination as normal completion. A skipped restoration advances the room's mechanisms. The optional ending line requires a matching recovery and evidence.
- Reduce motion removes director drift and zoom and shortens digital crossings. The reduced motion and reduced flash settings also request lower intensity from boards and facilities. Check every scene in both languages, at subtitle size 32, with and without the matching recording. Check the pause boundary, volume controls, skipping on the first and last beat, replay in the archive and reload at the destination.

## Camera and sound assets

| Code | Physical set and shot numbers | Score and room bed |
|---|---|---|
| S | [Suite.gd](../../world/Suite.gd) and [Loft.gd](../../world/Loft.gd). 0 watch, 1 city through rain, 2 access panel, 3 impeller, 4 desk screen, 5 lift, 6 archive by window, 7 apartment wide, 8 exterior looking in | city / rain |
| L | [Facility.gd](../../world/Facility.gd), research lab. 0 tank gallery, 1 register, 2 empty chamber, 3 first scan, 4 group, 5 last portrait | layer / air |
| T | Facility, dispatch. 0 concourse, 1 manifest, 2 outbound line, 3 moving trains, 4 three clocks, 5 central clock | signals / platform |
| V | Facility, vault. 0 core wide, 1 maintenance bench, 2 sealed heart, 3 mechanism, 4 projected speaker, 5 switches | depth / servers. Silence before the recovery manifest |
| D | Facility `verdict_shots(id)`. 0 chosen lever, 1 branch-specific viewpoint, 2 final look at the core | ending for isolation, dawn for the other three. Rain resumes at credits |

The set scripts use the original room geometry, city texture and decals, facility panel textures and projection shaders. [Score.gd](../../audio/Score.gd) controls music and effects, with automatic attenuation under speech. [Radio.gd](../../narrative/Radio.gd) routes spatial audio, speaker identity and subtitles. The director uses soft fades on each cut. The actor actions in this register are voices, projections and visible changes to the set.

## Story route

| ID and seconds | Trigger and destination on watch or skip | Shot order, action, light and sound | Voice order | Specific check |
|---|---|---|---|---|
| CH0/open · 45.92 | New story → apartment control | S 1, 8, 6, 0, 7, 2, 6, 7, 2. Rain over black, exterior and clock. Cut the power and sound, bring up the alarm and emergency light. The engineer asks the occupant to restore the tower. | NX 001, ENG 001, 002, 003 | Clock reads 03:17. Blackout clears. The player can reach the terminal. |
| CH0/reset · 20.92 | Boot & Serve cleared → lift available | S 3, 3, 4, 4, 5. Fan starts, desk wakes with an unregistered identity, door opens. Success cue, then a ping interrupts the engineer. | NX 002, 003, ENG 004, 005 | PID 317 appears, the lift opens and the research destination is available. |
| CH1/intro · 20.06 | Lift from apartment → lab control | L 0, 2, 1, 0. Arrival sound. Cool, empty tanks reveal the missing parent record. | ENG 001, NX 001, ENG 002 | Register can be inspected and opens access to the board. |
| CH1/reset · 21.92 | Process Life cleared → lab exit | L 3, 3, 4, 4, 5. Sequential scans light multiple numbered portraits. The copy speaks, the engineer confesses, one portrait remains. Success then ping. | NX 003, COPY 001, ENG 003, COPY 002 | Check the displayed process states and surviving instance. |
| CH1/return · 7.48 | Exit lab → apartment hub | S 1, 4. Lift cue and skyline, then a lit desk warning that transit is frozen. | ENG 004 | Apartment terminal opens the archive. Lift leads to dispatch. |
| CH2/intro · 19.04 | Lift from hub → dispatch control | T 0, 2, 1, 0. Amber signals, halted line and emergency manifest. The engineer explains the time constraint after the lift cue. | NX 001, ENG 001, 002 | Read the manifest and confirm rescue evidence is retained. |
| CH2/reset · 20.44 | Scheduler Challenge cleared → dispatch exit | T 3, 3, 4, 4, 5. Trains accelerate, clocks relight and a single clock remains behind. The copy calls from floor zero over the success and ping cues. | NX 003, ENG 003, COPY 001, ENG 004 | Central clock remains at 03:17 while adjacent clocks advance. |
| CH2/return · 7.18 | Exit dispatch → apartment hub | S 1, 4. Transit returns to the skyline and desk. Lift cue, then an admission about the sealed floor. | ENG 005 | Elevator leads to the vault. |
| CH3/intro · 20.44 | Lift from hub → vault control | V 0, 2, 1, 0. A red-lit sealed core and the maintenance record. The engineer corrects a false system direction. Background layers remain silent until the manifest. | ENG 001, NX 001, ENG 002 | Replay both the claim and correction. A cycle alone is insufficient with multiple resource instances. |
| CH3/reset · 26.12 | Deadlock Escape cleared → decision controls | V 3, 3, 4, 4, 5. Unlock core, reveal Lina's projection and uncover the switches. The engineer acknowledges the earlier order. Success and ping cues. | NX 003, COPY 001, ENG 004, COPY 002 | Two main switches work independently of the optional evidence. |
| CH3/safe · +7.28 | Additional beat in CH3/reset if the lab echo and rollback or preemption are present → same controls | Hold V 5 with a safe-state sound while the engineer describes the controlled channel. | ENG 005 | Requires the lab echo and a non-destructive recovery. Termination alone cannot enable this path. |

## Decisions and postscript

Each switch requires a physical interaction and a confirmation. Cancel returns to the vault. Confirm records the decision and activates the selected lever. All four choices have the same academic scoring policy. Every ending proceeds to the corresponding apartment view. Skipping its camera sequence preserves the choice.

| ID and seconds | Trigger and destination | Shots, action, effects and sound | Voice order | Specific check |
|---|---|---|---|---|
| CH3/link · 17.48 | Open uplink → credits | D 0, 0, 1, 2. Lock sound, network-open light, duplicate projections around the core. Lina's original voice challenges the global broadcast. | NX 004, COPY 003, LINA 001 | Inspect city relay and Lina signs. |
| CH3/isolate · 15.60 | Seal uplink → credits | D 0, 0, 1, 2. Lock sound, head-on then oblique core view. The speaker fades as the shutters close and the isolated label appears. | NX 005, COPY 004, 005 | Check final speech remains audible after the projection dims and the gate closes. |
| CH3/haven · 16.46 | Permit controlled channel → credits | D 0, 0, 1, 2. Lock sound, lit sandbox label, close view of the continuing instance. The copy receives her own key. | NX 006, COPY 006, ENG 006 | Check the consent-key desk state and optional prerequisite. |
| CH3/audit · 16.08 | Collect every echo and seal evidence → credits | D 0, 0, 1, 2. Lock sound, archive evidence station, then core. The engineer recognizes his own signature. | NX 007, ENG 007, COPY 007 | Missing any one echo locks this switch. Check order 02 and the sealed record. |
| CH3/credits · 13 | Any ending → postscript | S 1. A slow view of the restored city behind credits and branch-dependent lights. Rain returns with the ending score. | None | Skip reaches the postscript without changing the ending. |
| CH3/after · 16.68 | Credits end or skip → results | S 1, 0, 4, 7. Rain replaces score. Clock cue, boot cue at desk, unresolved identity notice and an engineer callback. | NX 008, ENG 008 | Return to the menu and revisit the switches with the prior evidence intact. |

## Interactive cues and digital crossings

The eight clue and echo events run under player control. No scripted camera or skip is needed. A station ping starts a caption, puts the cue in the archive and opens a tray where supported. Interacting again replays it. Check that each diary entry survives a reload.

| Chapter | Clue | Echo |
|---|---|---|
| CH0 | NX 004 · 5.3 s · watchdog | LINA 001 · 5.7 s · remembered time |
| CH1 | NX 002 · 5.6 s · parent and child | LINA 001 · 6.8 s · mother's name |
| CH2 | NX 002 · 4.3 s · deadlines | LINA 001 · 6.8 s · departure |
| CH3 | NX 002 · 5.7 s · checkpoint and cache | ENG 003 · 6.4 s · consent |

All four chapters use a 2.25-second terminal crossing in each direction, shortened to 0.8 seconds with reduced motion. A terminal interaction saves the next board mission. The camera approaches the terminal and the room bed drops out for the dive sound. Surface reverses the effect after the board saves completion, starts the repaired room and invokes its reset scene. Skipping either crossing follows the same path. Test each direction with keyboard and pointer and verify that no digital input changes the physical state during the crossing.

| Crossing IDs | Overlay geometry | Digital asset and music |
|---|---|---|
| CH0/dive, CH0/surface | Mint right-angle traces and contacts | [Boot board](../../boot/Board.gd) · kernel |
| CH1/dive, CH1/surface | Blue scanning fragments and memory addresses | [Process board](../../life/Board.gd) · layer |
| CH2/dive, CH2/surface | Amber rotating timeline arcs and tick marks | [Scheduler board](../../rail/Board.gd) · signals |
| CH3/dive, CH3/surface | Pink resource links and square endpoints | [Vault board](../../vault/Board.gd) · depth |

The individual board cases use their own interactive success and result sequences. Between regular story missions the overlay identifies the preceding restoration for 1.15 seconds while the next mission is active. [StoryTest.gd](../../tests/StoryTest.gd) covers game-state transitions and [RadioTest.gd](../../tests/RadioTest.gd) exercises timing and audio routing. The checks above also require a final human audiovisual pass with the actual recordings.

### Lost reel • optional silent record

After recovering the apartment echo, the apartment and title provide a Lost reel control. This side scene uses a duplicate Suite in [Reel.gd](../../world/Reel.gd), two historical states and live camera close-ups of the visitor pass, lift sign and clock. Switching between years is a fictional comparison. No new voice files are needed. The camera returns to the original transform on exit, including early exits. Three matches unlock a three-panel studio that explains the city, train art and locks. Test coverage is in [ReelTest.gd](../../tests/ReelTest.gd).
