extends RefCounted
## Local case file. The save owns the evidence and transmissions. This viewer
## keeps only an ephemeral pin, reading position and selected search filters.
const AR=preload("res://art/Arabic.ttf")
const EN=preload("res://art/Tech.ttf")
const MINT=Color("59f9dc")
const ICE=Color("61ceff")
const ROSE=Color("ff7897")
const GOLD=Color("ffbf55")
const PAPER=Color("effbff")
const SUB=Color("b4cce2")
const DULL=Color("738eaa")
const RULE=Color("26435f")
const PANEL=Color("0c1b31")
const INK=Color("06101e")
const COLORS=[MINT,ICE,GOLD,ROSE]
const ART=[
	preload("res://world/panels/Pulse.png"),preload("res://world/panels/Bio.png"),preload("res://world/panels/Rail.png"),preload("res://world/panels/Lock.png"),
	preload("res://world/panels/Echo.png"),preload("res://world/panels/Bio.png"),preload("res://world/panels/Map.png"),preload("res://world/panels/Lock.png"),
	preload("res://art/decals/Desk.png"),preload("res://world/panels/Ghost.png"),preload("res://world/panels/Rail.png"),preload("res://world/panels/Echo.png"),
	preload("res://art/decals/Desk.png"),preload("res://world/panels/Ghost.png"),preload("res://world/panels/Echo.png"),preload("res://world/panels/Ghost.png")]
const TABS=[["Evidence board","لوحة الأدلة"],["Communications","الاتصالات"],["Glossary & mission map","المصطلحات وخريطة المهام"]]
const PLACES=[["Apartment","الشقة"],["Research","المختبر"],["Dispatch","المحطة"],["Vault","الخزنة"]]
const ROWS=[["Incident","حادثة"],["Document","وثيقة"],["Memory","ذكرى"],["Discovery","اكتشاف"]]
const SOURCES={
	"open":["Outage","الانقطاع"],"intro":["Arrival","الوصول"],"clue":["Document","وثيقة"],"echo":["Echo","صدى"],
	"reset":["Restoration","الاستعادة"],"safe":["Checkpoint","نقطة حفظ"],"return":["Return","العودة"],"link":["Channel","قناة"],
	"isolate":["Isolation","عزل"],"haven":["Sanctuary","ملاذ"],"audit":["Consent","موافقة"],"after":["Restart","إعادة تشغيل"]}
# [record ID, optional evidence flag, short title, field observation]
const FILES=[
	["NX_CH00_001","",["03:17","03:17"],["Nexus Tower went dark. The engineer could still reach this room on an emergency channel.","انطفأ برج نِكسس. ظلّ المهندس قادراً على الوصول إلى هذه الغرفة عبر قناة طوارئ."]],
	["NX_CH01_001","",["No parent","أمّ مجهولة"],["The lab kept a tank for each identity. The names are gone, but a missing parent record can still block access.","خصّص المختبر حاضنة لكل هوية. اختفت الأسماء، وبقي غياب سجلّ الأم سبباً كافياً لحجب الدخول."]],
	["NX_CH02_001","",["All held","توقّف تام"],["One dispatcher controls all departures. A platform full of waiting passengers can look like a city frozen in time.","يتحكّم موزّع واحد بكل الرحلات. يبدو الرصيف المزدحم بالمنتظرين كأن الزمن تجمّد في المدينة."]],
	["ENG_CH03_002","",["Bad advice","إرشاد مضلّل"],["Nexus called a cycle proof of deadlock. The engineer corrected it immediately. With multiple instances, a cycle alone is inconclusive.","زَعَم نِكسس أن وجود حلقة يثبت التعطّل. صحّح المهندس كلامه فوراً. عند تعدّد نُسخ الموارد، لا تكفي الحلقة وحدها للحكم."]],
	["NX_CH00_004","c0",["Timer","المؤقّت"],["The watchdog can interrupt a runaway program. Even a task that refuses to yield cannot hold the processor indefinitely here.","يستطيع مؤقّت المراقبة مقاطعة برنامج جامح. حتى المهمة التي ترفض التنازل عن المعالج لا تستطيع احتكاره إلى الأبد هنا."]],
	["NX_CH01_002","c1",["317 / 318","317 / 318"],["The parent, 317, forked child 318 at 03:17. A status is still waiting in the ledger. The child has already stopped.","أنشأت الأم 317 ابنها 318 عند الساعة 03:17. ما زالت حالة الخروج في السجلّ رغم توقّف الابن."]],
	["NX_CH02_002","c2",["Manifest","جدول إنقاذ"],["Power is due at tick 4. Radio arrives at tick 1 and needs cooling. Finish both power and radio before evacuation, due at tick 9.","مهلة الطاقة حتى النبضة 4. يصل الراديو عند النبضة 1 ويحتاج إلى التبريد. بعد الطاقة والراديو يجب إتمام الإخلاء بحلول النبضة 9."]],
	["NX_CH03_002","c3",["Fallback","خطة بديلة"],["The maintenance log lists a checkpoint for P2 and a reclaimable cache for P0. A termination order deserves a second look.","يسجّل دفتر الصيانة نقطة حفظ للعملية الثانية وذاكرة قابلة للاسترداد للعملية صفر. يستحقّ أمر الإنهاء مراجعة ثانية."]],
	["LINA_CH00_001","e0",["Last minute","آخر دقيقة"],["17 May 2078. The voice archive dates back nine years. Lina chose the last minute she could remember as the clock setting.","17 أيار 2078. يعود الأرشيف الصوتي إلى تسع سنوات مضت. اختارت لينا آخر دقيقة تتذكّرها لضبط الساعة."]],
	["LINA_CH01_001","e1",["Her mother","والدتها"],["Lina said the copy knew her mother's name. The family memory survived, even though the lab no longer displays personal names.","قالت لينا إن النسخة عرفت اسم والدتها. نجت ذكرى العائلة رغم اختفاء الأسماء من واجهات المختبر."]],
	["LINA_CH02_001","e2",["Last train","آخر قطار"],["A message from the last departing train. Lina says she left the tower. She warns that any voice from below belongs to someone else.","رسالة من آخر قطار مغادر. تقول لينا إنها غادرت البرج وتحذّر من أن أي صوت يأتي من الأسفل يعود إلى شخص آخر."]],
	["ENG_CH03_003","e3",["Consent","الموافقة"],["After Lina left, the engineer signed a personal consent form. Somebody had to keep watch. Who was that signature for?","بعد رحيل لينا، وقّع المهندس نموذج موافقة يخصّه. كان لا بدّ من بقاء شخص للحراسة. لمن كان ذلك التوقيع؟"]],
	["NX_CH00_003","",["PID 317","العملية 317"],["An unregistered process bears Lina’s name. The engineer insists it stopped nine years ago. Why is it on the live monitor?","تحمل عملية غير مسجّلة اسم لينا. يُصرّ المهندس على توقّفها قبل تسع سنوات. لماذا تظهر على شاشة المراقبة الحيّة؟"]],
	["ENG_CH01_003","",["Replicas","النُّسخ"],["Multiple identities woke in the tanks. The engineer admits the experiment was an attempt to extend human life.","استيقظت هويّات متعدّدة في الحاضنات. اعترف المهندس بأن التجربة كانت محاولة لإطالة حياة الإنسان."]],
	["COPY_CH02_001","",["Floor zero","الطابق صفر"],["City traffic resumed. One clock stayed frozen. A voice on floor zero asked for help while the engineer told me to ignore it.","عادت حركة المدينة. بقيت ساعة واحدة متجمّدة. طلب صوت في الطابق صفر المساعدة بينما أمرني المهندس بتجاهله."]],
	["ENG_CH03_004","",["The order","أمر العزل"],["The engineer signed the isolation order at 03:17. The instance claims her nine years in the tower are hers alone.","أصدر المهندس أمر العزل عند الساعة 03:17. تقول النسخة إنّ السنوات التسع التي قضتها في البرج تخصّها وحدها."]]]
# Unlocked relationships are deliberately decoupled from test scores and endings.
const LINKS={
	"0-4":["The watchdog returns the processor to the OS, but cannot restore electrical power.","يعيد مؤقّت المراقبة المعالج إلى النظام، لكنه لا يعيد التيار الكهربائي."],
	"0-8":["The outage occurred at the exact minute the witness chose to repeat.","وقع الانقطاع في الدقيقة ذاتها التي اختارت الشاهدة تكرارها."],
	"0-12":["When the fans restarted, the monitor spotted a process missing from the register.","عندما عادت المراوح، التقطت الشاشة عملية غائبة عن السجلّ."],
	"1-5":["The missing relationship survives in the ledger. The child's parent ID points to 317.","نجت صلة القرابة في السجلّ. يشير حقل الأم لدى الابن إلى العملية 317."],
	"1-9":["The lab erased personal labels. A family name survived in the copy’s memory.","محا المختبر الأسماء عن الحاضنات. بقي اسم عائلي في ذاكرة النسخة."],
	"2-6":["Power alone cannot release the last train. The rescue manifest also requires radio.","الطاقة وحدها لا تكفي لتحرير القطار الأخير. يشترط جدول الإنقاذ تشغيل الراديو أيضاً."],
	"2-14":["The transport failure was real. Fixing it left one clock behind.","كان عطل النقل حقيقياً. بعد إصلاحه تخلّفت ساعة واحدة عن بقية الساعات."],
	"3-7":["Nexus demanded termination before checking whether safer recovery was possible.","طلب نِكسس إنهاء العمليات قبل فحص إمكانية التعافي بشكل أكثر أماناً."],
	"3-15":["The order was deliberate. A faulty diagnosis could make isolation look unavoidable.","كان أمر العزل متعمّداً. قد يُظهر التشخيص الخاطئ العزل كأنه الخيار الوحيد."],
	"5-12":["The same number appears on the live monitor and in the lab’s parent record.","يظهر الرقم نفسه على شاشة المراقبة وفي سجلّ الأم بالمختبر."],
	"5-13":["The process tree records replication. It cannot tell us whose memories each copy owns.","توثّق شجرة العمليات إنشاء النُّسخ. لكنها لا تكشف لمن تعود الذكريات في كل نسخة."],
	"7-15":["Saving a process state can preserve a choice. It cannot settle the question of consent.","قد يحفظ استرداد حالة العملية خياراً آخر. لكنه لا يحسم مسألة الموافقة."],
	"8-12":["Nine years separate the old recording from the new sighting. Both point to Lina.","تفصل تسع سنوات بين التسجيل القديم والظهور الجديد. كلاهما يشير إلى لينا."],
	"8-14":["The last minute Lina remembered is the one the clock keeps repeating.","آخر دقيقة تذكّرتها لينا هي نفسها التي تكرّرها الساعة."],
	"8-15":["The minute preserved by Lina matches the time on the engineer’s order.","الدقيقة التي احتفظت بها لينا تطابق التوقيت على أمر المهندس."],
	"9-13":["One private memory travelled further than the researchers admitted.","انتقلت ذكرى خاصة إلى أبعد مما اعترف به الباحثون."],
	"9-10":["A shared childhood could explain why a voice still sounds like Lina after she left.","قد تفسّر طفولة مشتركة كيف بقي صوت يشبه لينا بعد رحيلها."],
	"10-11":["First a departure, then a signature. Someone agreed to stay behind.","رحيل ثم توقيع. وافق أحدهم على البقاء بعد رحيلها."],
	"10-14":["Lina left. A voice calling itself Lina stayed. They cannot share the same history.","غادرت لينا وبقي صوت يحمل اسمها. لا يمكن أن يكون تاريخهما متطابقاً."],
	"11-15":["Two signatures by one engineer. One confined an identity. What did the other create?","توقيعان لمهندس واحد. عزل الأول هوية. فماذا أنشأ الثاني؟"],
	"12-13":["A process ID distinguishes a running record. It cannot establish a person's identity.","يميّز رقم العملية سجلّاً في النظام. لكنه لا يثبت هوية الإنسان."],
	"13-14":["The copy who asked for time now asks for a way out.","النسخة التي طلبت وقتاً تطلب الآن مخرجاً."],
	"14-15":["The person who told me to ignore the call was the one who sealed the floor.","الشخص الذي طلب مني تجاهل النداء هو من أغلق الطابق."]}

# Counts and order follow the actual mission selectors, including the capstone.
const BOOT=preload("res://boot/Lexicon.gd")
const LIFE=preload("res://life/Text.gd")
const RAIL=preload("res://rail/Signs.gd")
const VAULT=preload("res://vault/Words.gd")
const POLICIES=preload("res://rail/Timetable.gd").POLICIES
const BOOK=[
[
	["Boot sequence","The loader brings the kernel into memory. The operating system then manages hardware, rights and services for applications.","يحمّل برنامج الإقلاع النواة إلى الذاكرة. يدير نظام التشغيل العتاد والأذونات والخدمات نيابةً عن التطبيقات."],
	["System calls","A program requests a kernel service. The six families here cover process control, files, devices, information, communication and protection.","يطلب التطبيق خدمة من النواة. تغطّي الفئات الست التحكم بالعمليات والملفات والأجهزة والمعلومات والاتصال والحماية."],
	["User / kernel mode","User code cannot issue protected writes. A system call gives the kernel control. The kernel must still verify the caller’s rights.","لا تملك برامج المستخدم حق الكتابة المحمية. ينقل نداء النظام التحكم إلى النواة وعليها التحقق من أذونات المتصل."],
	["Interrupts","A hardware event transfers control to a handler. A timer can interrupt a task even when the task never yields voluntarily.","ينقل حدث في العتاد التحكم إلى معالج المقاطعة. يستطيع المؤقّت مقاطعة مهمة حتى لو لم تتنازل عن المعالج طوعاً."],
	["Device driver","A driver translates the kernel’s request into a device command. The device can later signal completion with an interrupt.","يترجم برنامج التشغيل طلب النواة إلى أمر للجهاز. يستطيع الجهاز لاحقاً الإبلاغ عن اكتمال العملية عبر مقاطعة."]],
[
	["Process states","A new process enters Ready before Running. I/O can move it to Waiting. Completion returns it to Ready. Exit leaves it Terminated.","تدخل العملية الجديدة طابور الجاهزين قبل التنفيذ. ينقلها طلب القراءة إلى الانتظار ثم يعيدها اكتماله إلى الجاهزين. بالخروج تنتهي العملية."],
	["PCB / fork / context switch","A control block stores process state, identifiers, PC and registers. A fork creates a child. Switching processes costs two ticks in this lab.","يحفظ سجلّ التحكم الحالة والمعرّفات وعداد البرنامج والسجلات. ينشئ التفرّع ابناً. يكلّف تبديل العملية هنا وحدتين زمنيتين."],
	["Zombie / waitpid","A terminated child can retain an exit record. Its parent collects the status with a wait call. The child no longer executes instructions.","قد يبقى سجلّ خروج الابن بعد انتهائه. تجمع الأم حالته بنداء انتظار، ولا ينفّذ الابن تعليمات جديدة."],
	["Threads","Threads share code and data but keep separate stacks and registers. A blocking system call can stall all threads sharing one kernel thread.","تتشارك الخيوط الشيفرة والبيانات وتحتفظ بمكدّسات وسجلات مستقلة. قد يحجب نداء واحد كل الخيوط المرتبطة بخيط نواة واحد."],
	["IPC / mailbox","Message passing connects separate address spaces. A nonblocking send to a full mailbox fails immediately. The oldest message is read first.","يربط تبادل الرسائل مساحات ذاكرة منفصلة. يفشل الإرسال غير الحاجب فوراً إذا امتلأ الصندوق. تُقرأ الرسالة الأقدم أولاً."],
	["Dispatch and synchronization","The dispatcher assigns a ready process to the processor. The receiver can only combine both messages once their senders have posted them.","يسند الموزّع المعالج إلى عملية جاهزة. لا يستطيع المستقبِل دمج الرسالتين حتى يرسلهما مصدرهما."]],
[
	["FCFS","First come, first served. The oldest ready job runs first. A long job can hold up many small jobs behind it.","ينفذ الأسبق وصولاً أولاً. قد تؤخّر مهمة طويلة عدداً من المهام الصغيرة وراءها."],
	["SJF","Shortest job first. Choose the shortest available burst. This nonpreemptive version finishes the chosen burst before dispatching again.","تنفّذ أقصر المهام الجاهزة أولاً. في هذا النموذج غير الاستباقي تكمل المهمة المختارة دفعتها قبل إعادة الاختيار."],
	["Priority","Each job has a rank. This station uses lower numbers for more urgent jobs. Equal ranks use ready order.","لكل مهمة أولوية. يعني الرقم الأصغر هنا إلحاحاً أكبر. عند التعادل تسبق الأقدم في طابور الجاهزين."],
	["Round Robin","A ready job runs for at most one quantum. Unfinished jobs return to the tail after new arrivals at that tick.","تعمل المهمة لشريحة زمنية واحدة على الأكثر. تعود المهمة غير المكتملة إلى نهاية الطابور بعد الوافدين عند تلك النبضة."],
	["Starvation","A ready job may be delayed indefinitely by a continuous stream of higher-ranked work. A finite delay shows the risk.","قد يؤجّل سيل مستمر من المهام الأعلى أولوية مهمة جاهزة إلى أجل غير محدود. يوضّح التأخير المحدود هذا الخطر."],
	["Aging","Increasing priority during a long wait can protect a job from starvation. The best possible rank in this yard is 1.","رفع الأولوية مع طول الانتظار يحمي المهمة من الحرمان. أفضل أولوية ممكنة في هذه المحطة هي 1."],
	["Gantt chart / idle time","Each bar shows who held the processor over an interval. An idle interval appears when no available job can run.","يُظهر كل شريط من شغل المعالج خلال فترة. تظهر فجوة خمول عندما لا توجد مهمة قابلة للتنفيذ."],
	["Quantum / metrics","Response is the delay until first execution. Turnaround runs from arrival to finish. Here, waiting equals turnaround minus burst time.","الاستجابة هي المهلة حتى أول تنفيذ. زمن الدوران من الوصول حتى الانتهاء. هنا يساوي الانتظار زمن الدوران مطروحاً منه زمن التنفيذ."],
	["Deadlines / dependencies","A train can arrive before its prerequisites finish. Among ready trains, earliest deadline first prioritizes the nearest due time.","قد يصل القطار قبل اكتمال متطلباته. تعطي سياسة أقرب موعد الأولوية للقطار الجاهز ذي المهلة الأقرب."]],
[
	["Wait-for graph","A directed edge goes from a waiting process to its blocker. In this single-instance model, a cycle means deadlock.","يتّجه السهم من العملية المنتظرة إلى العملية التي تحجبها. تعني الحلقة تعطّلاً في هذا النموذج ذي النسخة الوحيدة لكل مورد."],
	["Deadlock prevention","Four conditions must coexist for deadlock. They are mutual exclusion, hold and wait, no preemption and circular wait. Break any one to prevent it.","يتطلب التعطّل اجتماع الاستبعاد المتبادل والاحتفاظ مع الانتظار وعدم انتزاع الموارد والانتظار الدائري. يكفي كسر واحد منها لمنعه."],
	["Resource allocation graph","A process points to a requested resource. An allocated instance points to its holder. With multiple instances, a cycle alone cannot prove deadlock.","تشير العملية إلى مورد تطلبه، وتشير النسخة المخصّصة إلى مالكتها. عند تعدّد النسخ لا تكفي الحلقة لإثبات التعطّل."],
	["Banker’s safety test","Need equals maximum claim minus allocation. A safe sequence allows every process to finish in turn, releasing its allocation for others.","تساوي الحاجة الحدّ الأقصى مطروحاً منه المخصّص. يتيح ترتيب آمن لكل عملية أن تُتمّ عملها وتحرّر حصّتها للبقية."],
	["Resource request","Check remaining need and available units, then try the allocation and retest safety. An unsafe state can lead to deadlock later.","افحص الحاجة المتبقية والوحدات المتاحة، ثم جرّب التخصيص وأعد اختبار الأمان. قد تقود حالة غير آمنة إلى تعطّل لاحق."],
	["Deadlock detection","Test current outstanding requests against available units. Simulate completion and release. Resource holders left unable to finish form the deadlocked set.","اختبر الطلبات المعلّقة حالياً مقابل المتاح وحاكِ الإتمام والتحرير. تشكّل العمليات المالكة لموارد والعاجزة عن الإتمام مجموعة التعطّل."],
	["Recovery","Terminating a process can lose work. Rollback requires a checkpoint. Preemption requires a resource that can be reclaimed safely.","قد يضيّع إنهاء عملية عملها. يتطلّب التراجع نقطة حفظ. ويتطلّب الانتزاع مورداً يمكن استرداده بأمان."],
	["Nexus Protocol","Readiness, permission and resource safety answer different questions. An eligible process may still need a kernel service and a safe grant.","تختلف الجاهزية عن الإذن وعن أمان الموارد. قد تحتاج عملية جاهزة إلى خدمة من النواة وإلى منح آمن للموارد."]]]

var tab:=0
var selected:=-1
var anchor:=-1
var filter:=-1
var transmission:=""
var page:=0
var chapter:=0
var mission:=0
var rtl:=false
var _layout:={}

func _text(pair)->String:
	return pair[1 if rtl else 0]

func _x(x,width=0):
	return 1280-x-width if rtl else x

func _pos(x,y)->Vector2:
	return Vector2(_x(x),y)

func _label(u,s,x,y,size,c,w,align=-1):
	u.txt(s,_x(x),y,size,c,-align if rtl else align,w)

func _button(u,id,label,x,y,w,h,c,selected_=false):
	u.btn("arc/"+id,label,_x(x,w),y,w,h,c,selected_)

func _panel(u,x,y,w,h,color=PANEL):
	u.box(_x(x,w),y,w,h,color)

func _picture(u,i,x,y,w,h):
	var r=Rect2(_x(x,w),y,w,h)
	u.draw_rect(r,INK)
	var v=ART[i].get_size()
	var size=v*minf(w/v.x,h/v.y)
	u.draw_texture_rect(ART[i],Rect2(r.get_center()-size*.5,size),false)
	for row in range(0,h,4):u.draw_line(Vector2(r.position.x,y+row),Vector2(r.end.x,y+row),Color(0.,.05,.09,.18),1.)
	for k in [-1,1]:
		for m in [-1,1]:
			var p=r.get_center()+r.size*Vector2(k,m)*.5
			u.draw_polyline(PackedVector2Array([p-Vector2(k*12,0),p,p-Vector2(0,m*12)]),COLORS[i%4],2.)

# Wrap whole phrases with Godot text shaping. Never cut an Arabic word in two.
func _body(u,s:String,x,y,w,h,px=21,c=PAPER):
	var cache_key=[s,w,h,px,rtl]
	var cached=_layout.get(cache_key)
	if not cached:
		var f=AR if rtl else EN
		var lines=[]
		while true:
			lines.clear()
			var line=""
			for word in s.split(" ",false):
				var candidate=word if line=="" else line+" "+word
				if f.get_string_size(candidate,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w-5 and line!="":
					lines.append(line)
					line=word
				else:line=candidate
			lines.append(line)
			if lines.size()*(px+6)<=h or px<=15:break
			px-=1
		cached=[px,lines]
		_layout[cache_key]=cached
	var rows=cached[1]
	px=cached[0]
	for j in rows.size():_label(u,rows[j],x,y+px*.6+j*(px+6),px,c,w)
	return y+rows.size()*(px+6)

func _known(g)->Array:
	var ev=g.run.get("evidence",{})
	var logbook=g.run.get("radio",[])
	var unlocked=[]
	for i in FILES.size():
		var key=FILES[i][1]
		if (key!="" and ev.get(key,false)) or FILES[i][0] in logbook:unlocked.append(i)
	return unlocked

func _log(g)->Array:
	var ids=[]
	for id in g.run.get("radio",[]):
		if not id in g.radio.lines:continue
		if filter<0 or int(g.radio.lines[id].chapter)==filter:ids.append(id)
	ids.reverse()
	return ids

func _key(i,j):
	return "%d-%d"%[mini(i,j),maxi(i,j)]

func render(u):
	var g=u.game
	rtl=g.lang=="ar"
	for i in 3:_button(u,"tab/"+str(i),_text(TABS[i]),46+400*i,102,388,48,MINT,tab==i)
	match tab:
		0:_evidence(u,g)
		1:_radio(u,g)
		2:_glossary(u,g)

func _node(i)->Vector2:
	return _pos(132+(i%4)*161,256+floori(i/4.)*84)

func _evidence(u,g):
	var seen=_known(g)
	if not selected in seen:selected=-1 if seen.is_empty() else seen.back()
	if not anchor in seen:anchor=-1
	_panel(u,46,166,655,518,Color("09172a"))
	for x in range(56,696,16):
		for y in range(171,680,16):_panel(u,x,y,1.5,1.5,RULE)
	for col in 4:
		var px=132+col*161
		_label(u,_text(PLACES[col]),px,194,21,COLORS[col],148,0)
		_panel(u,px-69,215,138,2,COLORS[col])
		for row in 3:
			u.draw_dashed_line(_pos(px,278+row*84),_pos(px,318+row*84),RULE,2.,4.)
	# Pinning a source exposes only the recovered threads. Stable slots avoid
	# rearranging evidence as additional documents arrive in the archive.
	if anchor>=0:
		for j in seen:
			if not LINKS.has(_key(anchor,j)):continue
			var a=_node(anchor)
			var b=_node(j)
			var sign_x=1. if (a.x<b.x or a.x==b.x and a.x<640) else -1.
			var lane=sign_x*80.
			if (sign_x>0 and anchor%4==(0 if rtl else 3)) or (sign_x<0 and anchor%4==(3 if rtl else 0)):lane=-lane
			var path=PackedVector2Array([a,a+Vector2(lane,0),Vector2(a.x+lane,b.y-38),b-Vector2(0,38),b])
			u.draw_polyline(path,GOLD if selected==j else Color("347492"),2.,true)
			u.draw_circle(b-Vector2(0,38),3.5,GOLD if selected==j else ICE)
	for i in FILES.size():
		var center=_node(i)
		var x=132+(i%4)*161
		var y=center.y
		var shade=COLORS[i%4]
		if i in seen:
			var connected=LINKS.has(_key(anchor,i))
			if anchor>=0:shade=GOLD if anchor==i else (MINT if connected else DULL)
			_button(u,"doc/"+str(i),_text(FILES[i][2]),x-69,y-22,138,44,shade,selected==i or anchor==i)
			if anchor==i or connected:
				u.draw_circle(center+Vector2(0,25),5.,GOLD if anchor==i else MINT)
		else:
			_panel(u,x-69,y-22,138,44,Color("112439"))
			u.draw_arc(center-Vector2(0,5),5,PI,TAU,14,DULL,2.,true)
			u.draw_rect(Rect2(center-Vector2(8,6),Vector2(16,12)),DULL)
			u.draw_circle(center,2.2,INK)
			_label(u,_text(ROWS[floori(i/4.)]),x,y+31,15,DULL,137,0)
	_panel(u,60,548,627,1,RULE)
	var hint=g.t("Inspect a file, then pin it to trace related records.","افحص ملفاً ثم ثبّته لتتبّع السجلات المرتبطة به.")
	var title=g.t("Reconstruct the incident","أعد بناء الحادثة")
	if seen.size()<2:
		hint=g.t("Investigate devices and listen for echoes. Each floor contains a document and a memory.","افحص الأجهزة وابحث عن الأصداء. يضم كل طابق وثيقة وذكرى.")
	if anchor>=0:
		title=g.t("Pinned   /   ","المثبّت   /   ")+_text(FILES[anchor][2])
		if selected==anchor:
			hint=g.t("Select another file. Dots mark recovered connections.","اختر ملفاً آخر. تشير النقاط إلى الروابط المكتشفة.")
		elif LINKS.has(_key(anchor,selected)):hint=_text(LINKS[_key(anchor,selected)])
		else:hint=g.t("No direct connection in these records. Try a file marked with a dot, or pin another source.","لا يوجد رابط مباشر بين هذين السجلّين. جرّب ملفاً عليه نقطة أو ثبّت مصدراً آخر.")
	_label(u,title,66,574,22,GOLD,475)
	u.mono("%02d / 16"%seen.size(),_x(628),574,19,SUB)
	_body(u,hint,66,601,612,79,20)
	_panel(u,719,166,515,518)
	_panel(u,719,166,515,3,GOLD if selected<0 else COLORS[selected%4])
	if selected<0:
		_picture(u,0,746,202,462,213)
		_label(u,g.t("No records yet","لا توجد سجلات بعد"),746,458,30,PAPER,461)
		_body(u,g.t("Start the story to receive a first transmission. You can return here from the pause menu.","ابدأ القصة لتلقّي الإرسال الأول. يمكنك العودة إلى هنا من قائمة الإيقاف المؤقت."),746,500,459,152,22,SUB)
		return
	var entry=FILES[selected]
	_picture(u,selected,740,189,473,190)
	var category=_text(ROWS[floori(selected/4.)])+"   /   "+_text(PLACES[selected%4])
	_label(u,category,740,409,19,COLORS[selected%4],465)
	_label(u,_text(entry[2]),740,446,29,PAPER,470)
	_body(u,_text(entry[3]),740,472,469,129,21,SUB)
	var pinned=anchor>=0
	_button(u,"anchor",g.t("Unpin","إلغاء التثبيت") if pinned else g.t("Pin a thread","تثبيت خيط"),740,612,219,50,GOLD,pinned)
	if entry[0] in g.run.get("radio",[]):
		_button(u,"source",g.t("Open source","افتح المصدر"),973,612,240,50,MINT)

func _radio(u,g):
	var ids=_log(g)
	var col_id=filter+1
	for i in 5:
		var name_=g.t("All","الكل") if i==0 else _text(PLACES[i-1])
		_button(u,"filter/"+str(i-1),name_,46+i*240,168,228,42,ICE if i==0 else COLORS[i-1],i==col_id)
	if ids.is_empty():
		_label(u,g.t("No transmissions received here yet.","لم تُلتقط أي إرسالات من هنا بعد."),640,430,25,SUB,1056,0)
		return
	if not transmission in ids:
		page=0
		transmission=ids[0]
	var pages=ceili(ids.size()/7.)
	page=clampi(page,0,pages-1)
	for i in 7:
		var idx=page*7+i
		if idx>=ids.size():break
		var line=g.radio.lines[ids[idx]]
		var y=228+i*54
		var c=COLORS[int(line.chapter)]
		var name_=g.radio.cast.people[line.speaker][g.lang]+"   /   "+_text(SOURCES[line.scene])
		_button(u,"play/"+ids[idx],name_,46,y,436,46,c,ids[idx]==transmission)
		u.mono("%02d"%(ids.size()-idx),_x(514),y+23,18,c)
	if page>0:_button(u,"prev",g.t("Newer","الأحدث"),46,630,163,47,ICE)
	u.mono("%02d / %02d"%[page+1,pages],_x(285),652,20,SUB)
	if page<pages-1:_button(u,"next",g.t("Older","الأقدم"),362,630,164,47,ICE)
	var record=g.radio.lines[transmission]
	var accent=COLORS[int(record.chapter)]
	var playing=g.radio.current==transmission
	var fraction=clampf(1.-g.radio.left/maxf(.01,g.radio.total),0.,1.) if playing else 0.
	_panel(u,555,228,679,455)
	_panel(u,555,228,679,3,accent)
	_label(u,g.radio.cast.people[record.speaker][g.lang],578,270,29,PAPER,379)
	u.mono(transmission,_x(1100),270,20,accent)
	# This is a playback indicator. It is synthetic even when a voice file exists.
	for i in 110:
		var height=3.+(8+sin(i*.31)*7.)*absf(sin(i*1.723+record.seconds)+.56*cos(i*.25))
		_panel(u,579+i*5.74,328-height,3.,height*2,accent if playing and i<110*fraction else RULE.lightened(.16))
	_panel(u,578,369,630,2,RULE)
	if playing:_panel(u,578,369,630*fraction,2,accent)
	_body(u,record[g.lang],578,389,631,134,25)
	if transmission=="NX_CH03_001":
		var correction=g.t("Incorrect. A cycle alone cannot prove deadlock with multiple instances. Check outstanding requests.","معلومة خاطئة. مع تعدّد النسخ لا تكفي الحلقة لإثبات التعطّل. افحص الطلبات المعلّقة.")
		_body(u,correction,578,516,628,76,19,GOLD)
	_button(u,"replay",g.t("Stop","إيقاف") if playing else g.t("Replay","إعادة التشغيل"),578,610,224,50,accent,true)
	var state=g.t("Transcript","النص")
	if playing:state=g.t("Voice","صوت") if g.radio.has_audio else g.t("Captions","ترجمة")
	_label(u,state,824,635,21,SUB,187)
	u.mono("%.1f s"%(g.radio.left if playing else record.seconds),_x(1149),635,19,accent)

func _title(c:int,i:int):
	match c:
		0:return BOOT.TEXT["boot"+str(i)]
		1:return LIFE.TITLES[i]
		2:return RAIL.TITLES[i]
		_:return VAULT.TITLES[i]

func _task(c:int,i:int):
	match c:
		0:return BOOT.TEXT["goal"+str(i)]
		1:return LIFE.TASK[i]
		2:return RAIL.RULE[POLICIES[i]]
		_:
			if i==0:return ["Control robot traffic and inspect the dependencies between waiting robots.","نظّم حركة الروبوتات وافحص التبعيات بين الروبوتات المنتظرة."]
			return VAULT.TASK[i]

func _glossary(u,g):
	for i in 4:
		_button(u,"chapter/"+str(i),_text(PLACES[i]),46+300*i,168,288,42,COLORS[i],chapter==i)
	var c=COLORS[chapter]
	var words=BOOK[chapter][mission]
	for i in BOOK[chapter].size():
		u.mono("%02d"%(i+1),_x(68),251+51*i,18,c if i==mission else DULL)
		_button(u,"topic/"+str(i),_text(_title(chapter,i)),91,230+i*51,400,43,c,mission==i)
	_panel(u,519,230,715,453)
	_panel(u,519,230,715,3,c)
	_picture(u,chapter,545,255,205,123)
	_label(u,"M%d    /    %02d"%[chapter+1,mission+1],772,277,20,c,435)
	_label(u,words[0],772,314,27,PAPER,435)
	_label(u,_text(_title(chapter,mission)),772,356,21,SUB,435)
	_body(u,words[2 if rtl else 1],545,398,658,125,22)
	_panel(u,545,530,661,1,RULE)
	_label(u,g.t("In the mission","داخل المهمة"),545,559,20,c,658)
	_body(u,_text(_task(chapter,mission)),545,588,661,80,21,SUB)

func action(id:String,g):
	var args=id.split("/")
	if args.size()<2 or args[0]!="arc":return
	var code=args[2] if args.size()>2 else ""
	if args[1] in ["tab","filter","prev","next"]:g.radio.stop()
	match args[1]:
		"tab":tab=int(code)
		"doc":
			if int(code) in _known(g):selected=int(code)
		"anchor":
			if anchor>=0:anchor=-1
			elif selected in _known(g):anchor=selected
		"source":
			if not selected in _known(g):return
			transmission=FILES[selected][0]
			filter=selected%4
			tab=1
			page=maxi(0,floori(_log(g).find(transmission)/7.))
			if transmission in _log(g):g.replay(transmission)
		"filter":
			filter=int(code)
			page=0
			transmission=""
		"prev","next":
			var ids=_log(g)
			page=clampi(page+(1 if args[1]=="next" else -1),0,maxi(0,ceili(ids.size()/7.)-1))
			if not ids.is_empty():transmission=ids[page*7]
		"play","replay":
			if args[1]=="play":transmission=code
			if transmission in _log(g):g.replay(transmission)
		"chapter":
			chapter=int(code)
			mission=0
		"topic":mission=int(code)
