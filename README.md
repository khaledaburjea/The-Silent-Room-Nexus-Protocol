# The Silent Room • Nexus Protocol

**OS Quest | Godot 4.7.2 Standard | Single player | العربية • English**

At 03:17 the ventilation system in Tower 17 stops. A caller knows your room, the display knows a name it should have forgotten, and no train can leave. Walk into the terminal, repair the services, and look for the consequences outside the screen.

## التشغيل بالعربية

فكّ ضغط المشروع كاملاً. افتح **Godot 4.7.2 Standard** واضغط **Import** ثم اختر ملف **project.godot** الموجود في مجلّد اللعبة. انتظر استيراد الملفات واضغط **F5** لتشغيل المشروع. إذا حمّلت نسخة ويندوز الجاهزة، فكّ الضغط وشغّل **Nexus.exe** مباشرة. لا تحتاج إلى تسجيلات صوتية أو إضافات.

اختر **ابدأ القصة**. تحرّك بمفاتيح **W A S D** واسحب بالماوس للنظر حولك. اختر علامة مضيئة أو اضغط **G** للسير إلى هدفك والتفاعل معه. اجمع صدى الذاكرة عند حاسوب الشقّة لفتح الشريط المفقود. ابحث في كل طابق عن السجلّ والذاكرة قبل المغادرة. بعد حلّ الألغاز، استعمل المصعد. يفتح زر **Tab** الأرشيف أثناء الاستكشاف. اضغط **H** للتلميح، **Z** للتراجع، **R** لإعادة المحاولة، و**P** للإيقاف المؤقت.

## Play

1. Extract the entire source ZIP. In **Godot 4.7.2 Standard** choose **Import**, select the included **project.godot**, open it and let the first import finish.
2. Press **F5** to run **Main.tscn**. Levels are assembled at runtime. An empty root in the scene editor is expected. There are no add-ons, servers or recorded voices to install.
3. Arabic is the initial language. Choose **English** at the top right to switch. Select **Begin story**. A blue screen by the lift controls life support. The desk on the left has a memory echo that opens the optional Lost reel.
4. For the standalone builds, extract before running. Open **Nexus.exe** on Windows, or on Linux x86-64 run `chmod +x Nexus.x86_64` then `./Nexus.x86_64`. The game data is embedded. Windows has been cross-exported and still needs a Windows test.
5. Browser play needs WebGL 2, a hardware-accelerated browser where possible, and storage permission for local saves. The downloadable desktop builds work offline.

### Essential controls

| Action | Controls |
|---|---|
| Move and look | WASD and arrow keys. Drag with the left mouse button, or hold the right button for captured look. |
| Operate a device | Click its label or approach and press E. G walks to the objective and interacts. Manual movement cancels guided walking. |
| Inspect evidence | Tab in a room. Pin a record, inspect a connection, replay calls or look up a concept. |
| Cinematic | Space or Enter skips. P or Escape pauses. Skipped lines remain in the archive. |
| Digital system | Click an action or press its number, H hints, Z undo where available, R retry, Enter proceeds. I inspects the PCB. Tab has a board-specific meaning in dispatch and the vault. |
| Global | M mutes, F11 switches fullscreen. Customize controls, motion, volume and caption size through Settings. |
| Lost reel | After the apartment echo, open the reel from the apartment or title. Compare A and B, then pick a finding. Space switches years. Esc returns. |

The main story has 28 missions across four chapters. The shorter classroom story selects 19 missions. **Simulation lab** includes Training, Challenge, automated Showcase and Instructor. Instructor exposes solutions. Direct missions keep the story save intact. Moral choices have no educational score. The end screen returns to the menu, where the switch room can be revisited.

### Local data

The game saves the current story at mission boundaries, discoveries, physical recoveries, choices and settings. Continue starts the current mission from its beginning. Starting a new story, restarting a chapter or selecting an unlocked chapter replaces the active story after confirmation. The existing settings, best lab records and unlocked chapters remain. The save is `user://nexus-v3.json` with a previous copy. Godot's Project menu can open the user data folder. Browser storage is local to that browser and origin.

### Read, test and record

- [Offline teaching handbook](docs/academic/Handbook.html) opens in a browser after extraction. The [source register](docs/academic/README.md) links the rule book, teacher materials, traceability, assessment templates and references.
- [Scheduling workbook](docs/verification/Scheduling.xlsx) and [resource workbook](docs/verification/Deadlock.xlsx). Keep the [answer key](docs/verification/AnswerKey.md) away from player sessions.
- [Creator handoff](docs/creator/README.md) includes every bilingual take, file path, editable credit and rehearsal check. To test one take, add `audio/voice/ar/ENG_CH00_001.wav` to the source or put `voice/ar/ENG_CH00_001.wav` beside a desktop executable. The subtitles work on their own.
- [Delivery, test results and open work](DEVELOPMENT_STATUS.md) and [implementation register](docs/Implementation.md).
- Run `python3 tests/run.py --import` in this folder with Godot 4.7.2 on PATH and Python 3.9+. Set the GODOT environment variable if the executable has a different name. Python is only needed for the verifier. An unattended smoke test is `godot --headless --fixed-fps 10 -- --tour`. This uses guided solutions in memory and leaves player data untouched.

### Exporting

Use **Project → Export** with matching 4.7.2 export templates. There are Web, Linux and Windows presets. The following are equivalent from a terminal with an existing output folder outside the project.

```sh
godot --headless --import
godot --headless --export-release "Windows" ../build/Nexus.exe
godot --headless --export-release "Linux" ../build/Nexus.x86_64
godot --headless --export-release "Web" ../web-build/index.html
```

Serve all the web files together over HTTP or HTTPS, including the WebAssembly and game pack. Opening the HTML as a local file will fail.

### Credits and academic scope

This independent, AI-assisted game extends the original Silent Floor Godot prototype. The provided original procedural environments, project-specific illustrations and synthesized audio are included with new environments, simulations, music, dialogue and testing code. [Engine and font notices](licenses/) cover Godot, Tajawal, Chakra Petch and Share Tech Mono. No voice identity or performer is implied. The official PBL V2 guide and student testing evidence were unavailable. Treat this build and its supporting material as teaching and development references. Verify permitted use with the course before assessment.
