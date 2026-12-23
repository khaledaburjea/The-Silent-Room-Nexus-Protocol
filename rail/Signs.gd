extends RefCounted
## Bilingual station announcements and educational prompts.
const TITLES=[
	["The convoy","القافلة"],
	["Short lines","الخطوط القصيرة"],
	["City services","خدمات المدينة"],
	["Time slices","شرائح الزمن"],
	["Night freight","الشحن الليلي"],
	["Fair access","الإنصاف"],
	["Mixed arrivals","أوقات الوصول"],
	["Quantum lab","مختبر الشرائح"],
	["Emergency rescue","الإنقاذ العاجل"]
]
const RULE={
	"FCFS":["Dispatch in arrival order. Break ties by PID.","أرسل الأسبق وصولاً. عند التعادل اختر الرقم الأصغر."],
	"SJF":["Dispatch the shortest ready train. Run it to completion.","أرسل أقصر قطار جاهز حتى نهاية رحلته."],
	"Priority":["Select the lowest priority number. 1 runs first.","اختر أصغر رقم أولوية. تبدأ الأولوية 1."],
	"RR":["Run the front train for Q ticks. Requeue it if unfinished.","شغّل القطار الأول لشريحة ثم أعده إن لم ينتهِ."],
	"Aging":["Every 2 ticks waiting, rank improves by 1 toward rank 1.","كل وحدتين من الانتظار ينقص رقم الأولوية واحداً حتى 1."],
	"EDF":["Meet all deadlines. Check the relay before departure.","التزم بالمواعيد النهائية. راجع تبعيات الطاقة قبل الانطلاق."]
}
const LESSON=[
	["A long first job stalls the short ones. Compare with SJF.","القطار الطويل يؤخّر القطارين القصيرين. قارن بالأقصر أولاً."],
	["Short jobs wait less. Compare against arrival order.","يقلّ انتظار المهام القصيرة. قارن بترتيب الوصول."],
	["A low-priority job can wait behind every later urgent job.","قد تتأخّر مهمة منخفضة الأولوية وراء كل مهمة عاجلة تصل بعدها."],
	["Shorter slices improve first response here. Compare switch counts.","الشرائح الأقصر تحسّن الاستجابة هنا. قارن عدد التبديلات."],
	["P1 waits 12 ticks. A nonstop stream could starve it indefinitely.","انتظرت الأولى 12 وحدة. تدفّق مستمر قد يحرمها من التنفيذ."],
	["Aging halves P1’s wait from 12 to 6 ticks.","خفض التقادم انتظار العملية الأولى من 12 إلى 6 وحدات."],
	["An empty queue leaves the CPU idle. Arrival gates matter.","يفرغ الطابور فيخمل المعالج. توقيت الوصول مهمّ."],
	["Each switch costs one tick. Find a balance between speed and fairness.","كل تبديل يكلّف وحدة. وازن بين سرعة الاستجابة والإنصاف."],
	["The cooling circuit, radio and relay are in sync. One clock is still frozen.","تزامنت الطاقة والتبريد والراديو. ما زالت ساعة واحدة متوقّفة."]
]
const ERR={
	"done":["This train has already arrived at its destination.","أكمل القطار رحلته بالفعل."],
	"early":["Arrival is in the future. Dispatch a train already here.","لم يصل القطار بعد. اختر قطاراً وصل بالفعل."],
	"blocked":["The line is locked. Finish the predecessor trains first.","الخط مقفل. أكمل القطارات السابقة المطلوبة."],
	"tie":["Equal ranks. Use the earliest ready train, then lowest PID.","تعادل. اختر الأسبق جاهزية ثم أصغر رقم عملية."],
	"FCFS":["The front train has waited longer in the queue.","القطار الأول في الطابور ينتظر منذ وقت أطول."],
	"SJF":["A shorter burst is already waiting. Look at BURST.","توجد رحلة أقصر جاهزة. راجع مدّة التنفيذ."],
	"Priority":["A higher priority is ready. A smaller number goes first.","هناك أولوية أعلى جاهزة. الرقم الأصغر يسبق."],
	"Aging":["Recheck the live rank. Long waits improve priority.","راجع رقم الأولوية الحالي. الانتظار الطويل يرفع الأولوية."],
	"RR":["Honor the queue. An expired time slice moves to the back.","احترم الطابور. تنتهي الشريحة فيعود القطار لآخره."]
}
const SERVICE=[
	["Air","تهوية"],["Radio","اتصال"],["Guard","حراسة"],["Repair","صيانة"],["Scan","فحص"]
]
const RESCUE=[
	["Cool","تبريد"],["Relay","طاقة"],["Radio","اتصال"],["Exit","إخلاء"]
]
const TIPS={
	"dispatch":["Click a train or use its number to dispatch.","انقر القطار أو اضغط رقمه لإرساله."],
	"rewind":["Simulation rewound. The previous choice is restored.","أعدت المحاكاة إلى قرارك السابق."],
	"first":["You are at the first departure.","هذه بداية المحاكاة."],
	"reset":["New simulation from tick zero.","بدأت المحاكاة من الصفر."],
	"stale":["Recovery needs the physical relay log.","احصل على سجلّ الطاقة من غرفة التحكّم."],
	"budget":["Too many switches or too slow. Adjust Q to replay.","تبديلات كثيرة أو استجابة بطيئة. غيّر الشريحة."],
	"q_intro":["Tune Q. Target ≤4 switches and all response times ≤10.","اضبط الشريحة. حدّ التبديلات 4 وأقصى استجابة 10."],
	"cost":["1 tick per switch. Changing Q restarts the simulation.","تكلفة التبديل وحدة. تغيير الشريحة يعيد المحاكاة."],
	"q":["Q is the slice length. Changing Q restarts the simulation.","قيمة الشريحة بوحدات الزمن. تغييرها يعيد المحاكاة."],
	"late":["Deadline lost. Rewind or reset the simulation.","تعذّر بلوغ الموعد. تراجع أو أعد المحاكاة."],
	"rescue":["P2 by 4. P3 needs P1. P4 needs P2 and P3.","الثاني قبل نهاية 4. الثالث بعد الأول والرابع بعد الثاني والثالث."],
	"manual":["Any ready dispatch is allowed. Missing a deadline halts the line.","اختر أي قطار جاهز. تجاوز الموعد سيوقف الخط."],
	"i1":["Watch the platform signals and the arrival column.","راقب إشارات الرصيف وعمود وقت الوصول."],
	"concept_FCFS":["Arrival time determines order, even for a long burst.","وقت الوصول يحدد الترتيب حتى لو طالت مدة التنفيذ."],
	"concept_SJF":["Ignore future arrivals. The shortest ready burst wins.","استبعد من لم يصل بعد، واختر أقصر مدة بين الجاهزين."],
	"concept_Priority":["Rank 1 outranks 2. Give ties to the earlier release.","الأولوية 1 تسبق 2. عند التعادل اختر الأسبق جاهزية."],
	"concept_Aging":["After each two ticks waiting, improve the rank by one.","كل وحدتين من الانتظار تحسّن رقم الأولوية بمقدار واحد."],
	"concept_RR":["Expired slices rejoin behind arrivals. Read the queue.","أعد الشريحة المنتهية خلف الوافدين، وراقب ترتيب الطابور."],
	"concept_EDF":["Meet deadlines without violating dependencies.","حافظ على ترتيب اعتماد الخدمات والتزم بالمواعيد النهائية."],
	"focus_FCFS":["Read QUEUE from left to right. Start at the front.","اقرأ الطابور من اليسار لليمين، وابدأ بأوله."],
	"focus_SJF":["Compare BURST values for trains with green signals.","قارن مدد تنفيذ القطارات ذات الإشارات المفتوحة."],
	"focus_Priority":["Find the smallest RANK number among ready trains.","ابحث عن أصغر رقم للأولوية بين القطارات الجاهزة."],
	"focus_Aging":["Compare live RANK, then the order in QUEUE.","قارن الأولوية الحالية ثم ترتيب الوصول للطابور."],
	"focus_RR":["The leftmost PID in QUEUE gets the next slice.","القطار في أقصى يسار الطابور يحصل على الشريحة التالية."],
	"units":["All times are in ticks. A CPU switch counts only when the PID changes.","الزمن بوحدات المحاكاة، ولا نعدّ تبديلاً إلا عند تغيّر رقم العملية."],
	"tune":["Adjust Q","غيّر الشريحة"],
	"i4":["Dispatch train","أرسل القطار"],
	"limit":["Challenge hint limit reached.","نفدت تلميحات التحدّي."],
	"cpu":["Dispatch complete","اكتمل التشغيل"],
	"lab":["Use Q = 4, then dispatch in queue order.","اضبط الشريحة على 4 ثم اتبع ترتيب الطابور."],
	"compare":["Comparison only. Your own dispatch is saved.","للمقارنة فقط. جدولك الأصلي محفوظ."],
	"replay":["Comparison schedule. Replay with this policy in training.","جدول للمقارنة. أعد التجربة بهذه السياسة في التدريب."],
	"clear":["Line restored","استُعيد الخط"],
	"result":["Finished. Compare runs before continuing.","انتهيت. قارن النتائج قبل المتابعة."],
	"hint":["Hint","تلميح"],"retry":["Reset","إعادة"],"undo":["Rewind","تراجع"],
	"continue":["Continue","متابعة"],"compare_btn":["Compare","قارن"],"try":["Try","جرّب"],
	"key":["Answer key","الحلّ"],
	"back":["Your run","جدولك"],"default":["Default","الافتراضي"],
	"ready":["READY","جاهز"],"left":["LEFT","باقٍ"],"burst":["BURST","مدة"],
	"arrival":["IN","وصول"],"rank":["RANK","أولوية"],"due":["DUE","موعد"],
	"tick":["Ticks","وحدات"],"queue":["QUEUE","الطابور"],"standby":["STANDBY","انتظار"]
}
