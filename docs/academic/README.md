# The Silent Room • Nexus Protocol
## Operating systems teaching pack

**Start here.** [Player rules](Rules.md) · [Instructor guide](Teacher.md) · [Concept–mechanic map](Map.md) · [Solution key](../verification/AnswerKey.md) · [Playtest plan](Playtest.md) · [Evidence planning](Portfolio.md)

**للمدرّس واللاعب** — يضم هذا المجلّد دليل اللعب وخطة الدرس وربط المفاهيم بالأنشطة ونموذجَي الاختبار [القبلي](Pre.md) و[البعدي](Post.md). هذه مواد مرجعية مولّدة بالذكاء الاصطناعي. لم تُجمع نتائج من طلبة ولم يُتحقّق من مطابقتها لدليل المساق الرسمي. تبقى تعليمات المساق وقرارات المدرّس هي المرجع.

### Use and limitations

The available specification was the creator's *Master Development Prompt V3.0* for OS Quest, Option 3. The separate *PBL Project Guide – Operating Systems – V2* and its appendices were unavailable for independent inspection. Guide-specific compliance is open. No instructor exception, actual human evaluation or student contribution is assumed.

The available course-integrity summary limits AI use to brainstorming, conceptual explanation, debugging and language editing. The game, model code, teaching materials, worksheets and answer keys here are AI-generated reference materials. Keep them separate from assessed student work. Do not submit them as your own or infer that verification or disclosure by itself permits submission.

### Requirement and evidence register

The numbers in the first column correspond to Master Prompt §49. The register covers support materials. Runtime and platform results belong to [DEVELOPMENT_STATUS.md](../../DEVELOPMENT_STATUS.md).

| §49 | Material | Evidence or remaining action |
|---|---|---|
| 1 | Integrated game | [Open and run the project](../../README.md). Check the current build status before a live session. |
| 2 | Rule book | [Rules and movement](Rules.md) |
| 3–4 | Teacher's guide and learning objectives | [Objectives, route and blank classroom worksheets](Teacher.md) |
| 5 | Concept–mechanic map | [Four milestones and 28 cases](Map.md), with tested models and assumptions |
| 6 | Answer keys | [Instructor reference and replay commands](../verification/AnswerKey.md) |
| 7 | Scheduling verification | [Scheduling.xlsx](../verification/Scheduling.xlsx), 42 runs on nine decks, including all four §44 examples |
| 8 | Resource verification | [Deadlock.xlsx](../verification/Deadlock.xlsx), safety, requests, detection and recovery. Official Appendix E equivalence unverified. |
| 9 | Playtesting plan | [Peer review and final sessions](Playtest.md). Human execution pending. |
| 10–11 | Five-question instruments | [Before play](Pre.md) and [After play](Post.md), sample Arabic/English forms requiring review |
| 12 | Playtesting report | [Blank report and log](Playtest.md#blank-playtesting-report). No participant data. |
| 13 | Final report | [Provisional evidence plan](Portfolio.md). Appendix D order, headings, declarations and length requirements pending. |
| 14–15 | Presentation and live showcase | [Outline](Portfolio.md#presentation-outline) and [five-minute live plan](Teacher.md#demonstrating-live-in-five-minutes) |
| 16–17 | Work log and AI use | Technical provenance below. [Blank contributor and disclosure records](Portfolio.md). Human records pending. |
| 18–19 | Asset attribution and references | Source and licensing notes below. Confirm any personal or additional material separately. |
| 20–21 | Individual reflections and peer evaluation | [Private prompts and blank evaluation structure](Portfolio.md). Authorship and official forms remain with participants. |

### Checks before any academic claim

1. Obtain the authorized V2 guide. Verify option, deadlines, deliverables, rubric, assessment restrictions, Appendix D structure, official forms, citation style and any documented exception. Retain the controlling source and version.
2. Compare each Appendix E scheduling input, tie convention, expected interval and metric with the supplied §44 extract. Compare Banker, request, detection and allocation-graph datasets **row by row**. Include the number and type of each resource instance. Preserve any discrepancy as written and record independent calculations separately.
3. If the guide differs, keep the current demonstration cases and add distinct verified official cases where authorized. Rerun the [model and workbook checks](../verification/AnswerKey.md#verification-and-limits). Archive the build ID and actual command output.
4. Conduct the M2 peer review and revision. Conduct the M4 evaluation with at least eight real first-year students under the required consent process. Collect genuine paired measurements. Complete the outstanding human materials only from documented work.

### Technical work log and AI-use statement

The creator described the original 3D-to-2D OS interaction and provided the expansion specification. ChatGPT and Codex generated the standalone demonstration, including program logic, procedural art, dialogue, audio, tests, explanations and these reference materials. No new human authorship, recording, review, playtest, approval, grading decision or contribution duration is represented by this log.

| Development stage | Evidence retained | Scope of evidence |
|---|---|---|
| Baseline | `khaledaburjea/The-Silent-Room`, commit `2c89835` | Existing independent apartment and robot project used as the foundation. |
| Development checkpoint | Commit `3544b54` | Preserved score, recording manifest, profile and checkpoint notes for the expanded game. |
| Model verification | [Simulation checks](Map.md#evidence-and-scope), [replay](../verification/Keys.gd) and [independent verifier](../verification/verify.py) | Automated technical evidence for the included fixtures. A separate implementation checks the traces. No independent human review is claimed. |
| Teaching support | This directory and the two workbooks | AI-generated reference materials, explicitly separated from personal submissions. |
| Integration and packaging | [Development status](../../DEVELOPMENT_STATUS.md) | Latest working state, tests and outstanding work. |

### Attribution and references

- Creator-supplied *The Silent Room: Nexus Protocol, Master Development Prompt V3.0*, §§4, 9–12, 37 and 43–49. Source of assignment scope and the four stated scheduling traces.
- A. Silberschatz, P. B. Galvin and G. Gagne, *Operating System Concepts*, 10th ed., Wiley, chapters 1–5 and 8. Conceptual reference for OS services, processes, threading, scheduling and deadlocks. The standard five-process safety and detection examples are adapted for this demonstration. The two-resource rack, recovery restrictions and additional scheduling cases are synthetic teaching examples.
- Course-integrity summary in the separate OS-Quest team's `docs/DEVELOPMENT.md`, section “Course integrity”. Secondary guidance only. Consult the actual guide and any dated written exception before assessed use.
- [Original independent repository](https://github.com/khaledaburjea/The-Silent-Room) at the baseline above. Procedural environments, custom sprites, textures, music and effects are project assets retained or generated for this demonstration. No personal voice recordings are attributed. See [the recording script](../creator/Script.md).
- Godot Engine 4.7.2, standard build. [Runtime license and bundled notices](../../licenses/Godot.txt). Font notices for [Chakra Petch](../../licenses/chakrapetch.txt), [Share Tech Mono](../../licenses/sharetechmono.txt) and [Tajawal](../../licenses/tajawal.txt) accompany the project. Retain those notices when redistributing the corresponding assets. The engine license applies to the engine and cannot establish permissions for separately supplied materials.
