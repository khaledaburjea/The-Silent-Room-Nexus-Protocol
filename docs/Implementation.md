# Implementation and verification register

The reference point is the existing Silent Floor code at `2c89835`. This branch preserves the original prototype history. [Changes.tsv](Changes.tsv) lists additions and modifications relative to that commit. No unrelated repository was modified. The original menu and linear two-ending controller were replaced in place because they could address only the old robot puzzle. Their old implementation remains in Git history. The replacement story regression drives the integrated controllers. The original resource test still runs.

## Runtime design

The editor entry point is [Main.tscn](../Main.tscn). Godot creates the apartment, labs and boards at runtime. The story controller swaps one active room and at most one interactive board. The director keeps control during shots. Both completion and skip reach the same handoff. The local profile commits a verified temporary file and retains its previous version. A later save schema is protected. A mission checkpoint is the next problem to solve, and retrying a mission resets its local simulation. Pausing disables board processing and freezes the dialogue clock. The story and teaching routes do not share puzzle state.

| Master sections | Actual implementation | Evidence and boundary |
|---|---|---|
| 01–03, 05–07 | Local development branch, original apartment and robot art, four chapters, nonlinear investigation of PID 317. | [Controller](../core/Main.gd), [dialogue](../narrative/lines.json), [story regression](../tests/StoryTest.gd). |
| 04, 43–45 | Four academic milestones, term-to-interaction map, quantitative results, request, safety, detection and recovery exercises. | [28 mapped missions](academic/Map.md), [answer key](verification/AnswerKey.md), [independent verification](verification/verify.py). The separate guide remains unverified. |
| 08 | The tower apartment is the title set, home hub and final skyline. Timer, fan, radio, lift and city transport reflect progress. | [Suite](../world/Suite.gd), [navigation](../core/Walker.gd), [route tests](../tests/WalkerTest.gd). |
| 09–12 | Circuit routing, process assembly line, railway timeline, resource vault. Each world separates decisions from display code. | [Boot](../boot/BootMachine.gd), [processes](../life/Plant.gd), [scheduling](../rail/Timetable.gd), [vault](../vault/Chamber.gd), [robots](../net/Allocation.gd). |
| 13–15 | Hints, redo by retrying, undo, a misleading cycle claim followed by its technical correction, four optional echoes, clues and interactive evidence links. Lost reel compares two dates in the same room and opens a studio. | [Archive](../ui/Archive.gd), [reconstruction](../world/Reel.gd), [tests](../tests/ReelTest.gd). Investigation, playback and moral choices are fiction, not OS rules or grades. |
| 16–27 | Timed camera beats, blackout, cues, dialogue holds, boot circuits, scan fragments, time rings and resource-chain effects. Ending variations, city, credits, identity check. | [Shot and audio register](creator/Cinematics.md), [director](../narrative/Director.gd), [overlay](../ui/Overlay.gd). Short puzzle payoffs use the in-board animation and results. Full camera timelines mark narrative changes. |
| 28–31 | Rain shader, moving trams, lab cells, vault machinery, holographic characters, animated 2D robots, trains and factory. | [Facility](../world/Facility.gd) and [facility checks](../tests/FacilityTest.gd). The cast uses screens, silhouettes, holograms and subtitle identities. |
| 32–34, 50–51 | Scripted bilingual cues, spatial and filtered playback, music crossfades, ducking and separate gains. | [Handoff](creator/README.md) and [audio tests](../tests/RadioTest.gd). Silent test WAVs exercise the routing path. Personal takes and a final listening session are deferred. |
| 35–37 | Guided or manual room movement, evidence inspection, four-stage assistance and six routes including the short story. | [Rules](academic/Rules.md), [board runs](../life/tests/BoardPlaybackTest.gd), [vault runs](../vault/GameTest.gd). Showcase is explicitly automated. Challenge restricts assistance. |
| 38–42 | Menus, confirmations, subtitles, English and shaped Arabic, remappable 3D keys, reduced effects, offline saves, release presets. | [Profile](../core/Profile.gd), [save tests](../tests/ProfileTest.gd), [catalogue](../core/Atlas.gd). Some technical labels remain English. Overlay messages live alongside their views. |
| 46–48 | Repeatable tests, batched geometry, moderate texture sizes, switchable 3D render scale, embedded desktop builds and single-threaded WebGL 2 export. | [Runner](../tests/run.py), [platform results](../DEVELOPMENT_STATUS.md), [launch instructions](../README.md). No claim of a particular frame rate on student hardware. |
| 49, 52–57 | Offline handbook, question sheets, templates, workbook snapshots, credit and use notes, versioned checkpoint and delivery instructions. | [Requirements register](academic/README.md), [playtest plan](academic/Playtest.md), [development status](../DEVELOPMENT_STATUS.md). Human evidence is still required. |

## Chapter flow and decisions

- Boot services restore airflow, reveal the unregistered PID and unlock the lift to Research.
- In Research, inspect the parent record before entering. Follow the process and thread cases. Restoration awakens the cells. Take the lift back home and use it again to reach dispatch.
- Recover the manifest before boarding. The rescue uses logical ticks. Rewinding rolls back simulated dispatches. The clocks and trains change on recovery. Return home to reach floor zero.
- At the vault, examine the recovery options. A cycle alone cannot diagnose general multiple-instance deadlock. Compare current requests with available units. The repair and end decision are separate.
- Two switches are always accessible after the repair. The isolated independent home requires the lab echo and a checkpoint rollback or eligible preemption. The sealed engineer record requires all four echoes. Every choice shows a confirmation, a distinct outcome and a return to the city. A replay from the menu retains recovered evidence. No choice alters a grade.
- The classroom variant takes all five boot missions, the first five process missions, the four scheduling examples, and robot, Banker, request, detection and recovery missions. Use full story or the lab to inspect the other nine cases.

## Testing and interpretation

The integration suite exercises controller events, real guide movement, simulation operations, visible mission transitions, including a saved resume inside each chapter, and all four endings. Automated solution drivers are deterministic and share the game models. The independent Python verifier addresses that shared-model limitation for the quantitative cases. No result here reports learner success. Run human sessions using fresh profiles and retain only permitted, de-identified evidence outside the playable distribution.
