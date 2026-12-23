# The Silent Room • Nexus Protocol
## Release checkpoint for continuation

**Playable integrated build.** Godot 4.7.2 Standard, GL Compatibility. Open [project.godot](project.godot) and press F5. Read [README](README.md) for installation, controls and exports. The local development branch is `development/nexus-protocol` in `work/nexus-src`, based on `2c89835`. The original prototype and the separate OS Quest team project remain intact. Changes were kept local. The source ZIP contains the complete project without the editor cache or repository metadata.

**Exact next task** — obtain the separate *PBL Project Guide – Operating Systems – V2* and compare Project 3, its integrity rules, rubric and Appendices D/E against [the evidence register](docs/academic/README.md), [the supplied example checks](docs/verification/AnswerKey.md) and [report prompts](docs/academic/Portfolio.md). The only available assignment attachment was the Master Prompt. Preserve the existing working models. Record each discrepancy before updating fixtures, answer keys, workbook results or documentation. Repeat the affected verification groups. Until that guide is available, the next useful external check is a Windows x86-64 playthrough on a target computer. No developer approval, name or recording is required to play.

### Completed in the playable build

- The original room, first-person controls, city, robots, resource graph, rollback and two base outcomes were retained and expanded. Three new physical locations, an evolving apartment and interactive lift connect four chapters with both directions of the 3D/2D transition.
- Story runs all 28 missions. The classroom variant runs 19. Training, Challenge, Instructor and automatic Showcase offer direct access. Academic scores remain independent of narrative choices.
- Hardware startup, system calls, privilege, interrupts, process states, PCB, threads, communication, nine train dispatch cases and eight resource missions including the final combined protocol. See the [concept and test matrix](docs/academic/Map.md).
- Physical documents and optional echoes, a 16-record investigation board, replay archive, glossary, four end switches and end scenes, credits and postscript. The Lost reel compares two records of the apartment and opens a hidden three-piece studio.
- Arabic and English, resizable captions, motion and flash controls, three render scales, configurable audio, adjustable 3D bindings, pause, skip, checkpoint recovery and local records. Technical IDs, acronyms and some in-world signage remain English.
- 54 bilingual cues, including 22 Engineer takes. Missing audio uses timed captions. [Creator package](docs/creator/README.md) includes the script, filenames, directions, site-specific audio routing, shot register, editable cast data and remaining real-world checks.
- [Offline teaching handbook](docs/academic/Handbook.html), workbooks and independent checker. [Implementation notes](docs/Implementation.md) group the 57 sections. [File inventory](docs/Changes.tsv) lists new and changed files relative to the prototype. No baseline file was removed.

### Executed verification

The source was extracted to a clean folder and imported from scratch. Use `python3 tests/run.py --import` with Godot on PATH. [The runner](tests/run.py) prints each exact command and checks exit codes and engine errors. The individual board tests, integration checks and verifier are also playable independently from the project folder.

| Area | Observed result |
|---|---|
| Startup and processes | 405 boot assertions and 1,864 process assertions passed. |
| Schedules and resources | 42 schedule runs. Independent comparisons covered 167 process rows, 236 intervals, all four §44 examples, 16 safe sequences, four requests, three detection cases and five repairs. All eight sheets and 1,517 saved formula values checked. |
| Solution paths and digital interaction | 344 model checks covered the 28 mission keys. The first three boards passed 100 playback runs and 512 assertions. Vault passed 90 gameplay checks. Both robot acts covered 25 states and 67 transitions. |
| Movement and scenes | 1,148 walking trials and 224 facility routes passed. The memory comparison and gallery passed 18 checks. All four facilities and their shots received rendered inspection. |
| Story | 274 checks passed across English full and Arabic compact runs, including controls, saves during each chapter, watched and skipped scenes, all four outcomes, and isolation of practice from story progress. These are automated runs. |
| Profile, sound and UI | 26 profile checks for recovery, invalid values, newer versions, remaps and settings. 243 radio checks with synthetic WAV fixtures and missing files. All 54 CSV rows matched dialogue. The printable [recording desk](docs/creator/Recording.html) displayed 22 Engineer cues and all 54 role-filtered cues, previewed a one-second test WAV and printed an Arabic selection to seven A4 pages in Chromium via local HTTP. Direct file navigation was restricted on the test machine. Bilingual menus, scenes, boards and archive received visual sampling. |
| Documents | The handbook rendered to 25 A4 pages, one page per question form. The handbook's 120 local targets passed link checks. |
| Linux x86-64 | Exported, extracted and ran the packaged executable with `./Nexus.x86_64 --headless --fixed-fps 10 -- --tour`. Reached audit after chapters 0, 1, 2 and 3. The native compatibility renderer also started in the virtual display. |
| Web | Chromium WebGL 2 loaded Arabic and English, entered the apartment, guided to the boot board, paused, resumed and reloaded the save. Automatic Round Robin playback and clickable Pause tested. Portal layouts checked at desktop and narrow widths. |
| Windows x86-64 | An embedded 64-bit PE executable was produced and archive integrity checked. No native Windows session was available. |

**Issue found and corrected.** Immediate automated termination while music was running could warn that an Ogg playback was still held. Normal close requests now stop all streams and let the mixer finish. `godot --audio-driver Dummy --verbose --script res://tests/CloseTest.gd` exited without leaked objects on the virtual display. Engine-forced shutdown with `--quit-after` bypasses normal close handling and can still print a teardown warning. The virtual video driver also reports unavailable V-Sync. No blocking gameplay failure is known in the exercised routes.

### Unfinished or unverified

1. **Academic acceptance is open.** The four supplied scheduling examples match. The resource fixtures use standard and original cases pending comparison with the official guide. The Appendix D outline is provisional. The project is an AI-generated teaching reference. No permission for assessed submission or claim of student authorship is implied.
2. **Human evidence is absent.** Carry out peer review, revision, at least eight real first-year sessions with pre/post questions and the timed classroom trial under the institution's rules. No learning gain or 20–30 minute completion time has been measured. Reflection, evaluation and contribution records must come from the people involved.
3. **Audio and personalization are deferred.** The role and creator labels are editable. No final voice takes, personal credits, actor permissions or listening approvals have been supplied. Confirm playback on the intended equipment when takes arrive.
4. **Platform coverage is partial.** Verify Windows startup, local saves and fullscreen. Check performance and legibility on ordinary lab computers, physical touch devices, other browsers and actual speakers. The headless and virtual-display checks cannot establish those results.
5. **Scope choices.** Story checkpoints restart the current puzzle rather than preserving an in-flight animation. Most puzzles are turn-based with logical deadlines and no real-time countdown. Shorter result animations appear inside missions. Major story scenes use the full director. Long-form character animation is represented by screens, robots and projections.

### Continuation instruction

Resume on the existing branch or extract the Godot archive into a new folder. Read this file and the latest local changes first. Reconcile only newly available evidence, fix confirmed issues and preserve completed work. For changes to code or assets, rerun the affected tests and export presets. Update this file and the release inventory before packaging again.
