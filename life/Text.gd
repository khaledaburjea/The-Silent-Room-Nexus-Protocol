extends RefCounted
# Player-facing copy. Technical register and opcode identifiers are invariant.
const TITLES=[
	["The assembly line","خط التجميع"],["Broken checkpoint","نقطة الحفظ"],["Ghost in the ledger","سجل الأشباح"],
	["Clone chambers","غرف الاستنساخ"],["The relay","صندوق البريد"],["Identity reconstruction","استعادة الهوية"]]
const TASK=[
	["Complete a disk read and a timer interruption, then exit.","أكمل قراءة القرص ومقاطعة المؤقت ثم أنهِ العملية."],
	["Fork, switch to the child, then restore the parent.","أنشئ ابناً، وبدّل إليه ثم استعد حالة الأب."],
	["Collect the exit status of PID 318 using its parent.","استلم حالة خروج العملية 318 عبر أبيها."],
	["Run T2 in both chambers. Finish both reads.","شغّل الخيط الثاني في الغرفتين وأكمل القراءتين."],
	["Deliver all four packets without overflowing the mailbox.","سلّم الحزم الأربع دون تجاوز سعة الصندوق."],
	["Both echoes must post and exit. Rebuild the name.","أرسل جزأي الاسم وأنهِ النسختين ثم استعد الهوية."]]
const PURPOSE=[
	["Route PID 317 through all five states.","وجّه العملية 317 عبر الحالات الخمس."],
	["Restore the exact register snapshot before resuming.","استعد السجلات المحفوظة قبل متابعة التنفيذ."],
	["A zombie has no CPU time. Its status still exists.","العملية الشبح لا تعمل، لكن سجل خروجها باقٍ."],
	["Only one chamber lets T2 progress during a blocked read.","غرفة واحدة تتيح للخيط الثاني العمل أثناء انتظار القراءة."],
	["PID 317 writes. PID 318 reads in arrival order.","العملية 317 ترسل، والعملية 318 تقرأ حسب ترتيب الوصول."],
	["Dispatch the two children, then return to PID 317.","شغّل الابنين ثم عُد إلى الأب 317."]]
const RESULTS=[
	["The disk returned 317 to Ready. Only dispatch returned it to Running.","أعاد القرص العملية إلى قائمة الجاهزين، والمُجدول وحده أعادها للتنفيذ."],
	["PID 317 resumed at PC 142. The child kept its own registers.","عادت العملية 317 إلى التعليمة 142 واحتفظ الابن بسجلاته المستقلة."],
	["PID 317 reaped its child. The record outlived the process.","جمع الأب 317 حالة خروج ابنه. بقي السجل بعد انتهاء العملية."],
	["T2 progressed during blocked I/O only with its own kernel thread.","تقدم الخيط الثاني أثناء الانتظار بفضل خيط النواة المستقل."],
	["The message crossed separate address spaces in FIFO order.","عبرت الحزم بين مساحتين مستقلتين للذاكرة بترتيب وصولها."],
	["LINA is active. Two replicas returned fragments of the same identity.","لينا نشطة. استعادت نسختان أجزاء من الهوية نفسها."]]
const INTRO=[
	["A new process has no CPU yet. Use the gates to route it.","العملية الجديدة لم تحصل على المعالج بعد. استخدم البوابات لتوجيهها."],
	["The recorder keeps an independent trace of the checkpoint.","يحتفظ المسجّل بنسخة مستقلة من نقطة الحفظ."],
	["Inspect the PCB or read the laboratory archive to find the parent PID.","افحص سجل العملية أو سجل المختبر للعثور على رقم الأب."],
	["Each pair shares code and data. The stacks and registers are private.","لكل زوج تعليمات وبيانات مشتركة، ولكل خيط مكدس وسجلات مستقلة."],
	["Two FIFO slots. Nonblocking operations return immediately if unavailable.","خانتان بالطابور. عند التعذر يعود الطلب فوراً دون حجب التنفيذ."],
	["The scheduler can switch between ready tasks. Only a running process can send.","يمكن التبديل بين العمليات الجاهزة. وحدها العملية المنفّذة تستطيع الإرسال."]]
const HELP=[
	["The CPU is idle until a ready process is dispatched.","يبقى المعالج خاملاً حتى تشغيل عملية جاهزة."],
	["The child inherits a copy. Match the parent's trace, not the child's current PC.","يرث الابن نسخة. طابق سجل الأب الأصلي قبل استعادة تنفيذه."],
	["Look for PPID on the inactive process record.","ابحث في بطاقة العملية الخاملة عن حقل الأب PPID."],
	["A maps both threads to one kernel thread. B has two.","الغرفة الأولى تستخدم خيط نواة واحداً للخيطين والثانية خيطين."],
	["Watch both slots. Free one before the third packet arrives.","راقب الخانتين وحرّر إحداهما قبل وصول الحزمة الثالثة."],
	["Each child owns a fragment. The parent owns the reconstruction key.","يملك كل ابن جزءاً، ويملك الأب مفتاح التجميع."]]
const SPECIFIC=[
	["A disk completion and timer preemption both return a process to Ready.","إتمام القراءة ومقاطعة المؤقت يعيدان العملية إلى طابور الجاهزين."],
	["Interrupt each running robot to save it. Ready order is FIFO.","قاطع كل روبوت يعمل لحفظ سجلاته. الأول في الطابور يعمل أولاً."],
	["Have the parent issue waitpid for PID 318.","اطلب من الأب استدعاء waitpid للعملية 318."],
	["In A, finish I/O first. In B, let T2 advance before I/O finishes.","أكمل القراءة أولاً في الغرفة الأولى وشغّل الخيط الثاني قبل اكتمالها في الثانية."],
	["Use free slots to send. If both slots fill, drain the oldest one.","أرسل للخانات الفارغة، وإذا امتلأتا فاستلم أقدم حزمة."],
	["Post and exit per child. The parent must receive twice before joining.","أرسل من كل ابن ثم أنهِه، واستلم بالأب مرتين قبل التجميع."]]
const KEYS=["1  2  3  4  2  5  2  6","1  2  3  2  5  3","2","1  3  2  4  5  6","1  1  2  2  1  1  2  2","2  4  5  3  4  5  1  6  6  7"]
const STR={
	"undo":["Undo","تراجع"],"reset":["Reset","إعادة"],"hint":["Hint","تلميح"],"info":["Inspect PCB","فحص السجل"],"close":["Close","إغلاق"],
	"next":["Continue","متابعة"],"success":["Line restored","تم الإصلاح"],"info_title":["Process control blocks","سجلات التحكم في العمليات"],
	"admit":["Admit","قبول"],"dispatch":["Dispatch","تشغيل"],"read":["I/O request","طلب قراءة"],"done":["I/O done","إتمام القراءة"],
	"irq":["Interrupt","مقاطعة"],"exit":["Exit","إنهاء"],"fork":["Fork","إنشاء ابن"],
	"a":["158 / 3","158 / 3"],"b":["142 / 7","142 / 7"],"c":["151 / 4","151 / 4"],
	"w54":["54 · waitpid","54 · waitpid"],"w317":["317 · waitpid","317 · waitpid"],"w210":["210 · waitpid","210 · waitpid"],"run318":["Run 318","تشغيل 318"],
	"a_io":["A · T1 read","A · اقرأ T1"],"a_run":["A · Run T2","A · شغّل T2"],"a_done":["A · I/O done","A · أتم القراءة"],
	"b_io":["B · T1 read","B · اقرأ T1"],"b_run":["B · Run T2","B · شغّل T2"],"b_done":["B · I/O done","B · أتم القراءة"],
	"send":["Send","إرسال"],"receive":["Receive","استلام"],"p317":["Run 317","تشغيل 317"],"p318":["Run 318","تشغيل 318"],"p319":["Run 319","تشغيل 319"],
	"post":["Send","إرسال"],"collect":["Receive","استلام"],"join":["Rebuild","تجميع"],
	"not_new":["Only a new process can enter the admission gate.","القبول متاح لعملية جديدة فقط."],
	"not_ready":["Only a ready process can be dispatched.","لا يمكن تشغيل عملية غير جاهزة."],
	"not_running":["No running process. Check the Ready and Waiting queues.","المعالج خامل. افحص طابوري الجاهزين والانتظار."],
	"no_io":["No pending disk read to finish.","لا توجد قراءة معلّقة."],
	"unfinished":["The job still needs a completed read or a timer interruption.","ما زالت المهمة بحاجة إلى قراءة كاملة أو مقاطعة مؤقت."],
	"fork_err":["The parent must be running and PID 318 must be unused.","يجب أن يكون الأب قيد التنفيذ وأن يكون الرقم 318 شاغراً."],
	"need_fork":["Create the child before handing off this processor.","أنشئ الابن قبل تسليم المعالج."],
	"busy":["CPU occupied. Save the running context before dispatch.","المعالج مشغول. احفظ السياق الحالي قبل التبديل."],
	"corrupt":["Parent PCB damaged. Fit the matching PC / R0 bank first.","سجل الأب تالف. اختر أولاً شريحة PC / R0 المطابقة."],
	"no_damage":["No damaged register bank is waiting for replacement.","لا توجد سجلات تالفة تحتاج إلى إصلاح."],
	"wrong_bank":["Wrong checkpoint. The saved PC and R0 must match the trace.","نقطة حفظ مختلفة. طابق عداد البرنامج والسجل مع الأثر."],
	"zombie":["A terminated child cannot run. Its parent must collect the status.","لا يمكن تشغيل ابن منتهٍ. على الأب جمع حالة الخروج."],
	"not_parent":["Only the original parent can collect this record here.","فقط الأب الأصلي يمكنه جمع هذا السجل هنا."],
	"again":["That task is already complete.","اكتملت هذه المهمة سابقاً."],
	"read_first":["Start T1’s blocking read to test the other thread.","ابدأ قراءة الخيط الأول لاختبار الخيط الآخر."],
	"one_kernel":["Both user threads depend on one blocked kernel thread. Finish I/O first.","يعتمد الخيطان على خيط نواة واحد محجوب. أكمل القراءة أولاً."],
	"show_progress":["Let T2 advance now to demonstrate independent execution.","شغّل الخيط الثاني الآن لرؤية التنفيذ المستقل."],
	"empty":["Mailbox empty. The nonblocking receive returned EAGAIN.","الصندوق فارغ. أعاد طلب الاستلام رمز EAGAIN."],
	"full":["Mailbox full. Send returned EAGAIN. Receive a packet first.","الصندوق ممتلئ. أعادت العملية EAGAIN. استلم حزمة أولاً."],
	"all_sent":["All four packets sent. Drain the mailbox.","أُرسلت الحزم الأربع. أفرغ صندوق البريد."],
	"not_sender":["Only 318 and 319 hold memory fragments.","فقط العمليتان 318 و319 تملكان أجزاء الذاكرة."],
	"early_exit":["Send the fragment before ending a child. Keep the parent alive.","أرسل الجزء قبل إنهاء الابن واترك الأب قيد التنفيذ."],
	"no_exit":["Both children must exit before the parent collects both records.","يجب أن ينتهي الابنان قبل جمع السجلين."],
	"already":["This process is already running.","العملية قيد التنفيذ حالياً."],
	"more_data":["Collect both fragments before rebuilding the identity.","استلم الجزأين قبل إعادة بناء الهوية."],
	"idle":["Dispatch a ready process first.","شغّل عملية جاهزة أولاً."],
	"inactive":["No open gate for this operation.","لا توجد بوابة متاحة لهذه العملية."],
	"locked":["Challenge hint budget spent.","نفدت تلميحات التحدي."],
	"opened":["Lab record unlocked. Parent PID 317 signed the fork at 03:17.","توقيع من المختبر. أنشأت العملية 317 الابن عند الساعة 03:17."],
	"record":["A clean snapshot survives in the recorder. Find its matching PC / R0 chip.","بقيت نسخة سليمة في المسجّل. اختر شريحة PC / R0 المطابقة."],
	"forked":["New child admitted. Its return register is 0. Parent received PID 318.","قُبل الابن وسجل عودته صفر. استلم الأب الرقم 318."],
	"block":["T1 blocked the sole kernel thread. Both user threads must wait.","حُجب خيط النواة الوحيد. على خيطي المستخدم الانتظار."],
	"free":["T1 is blocked. T2 can still use the CPU through another kernel thread.","الخيط الأول محجوب، والثاني قادر على استخدام المعالج عبر خيط نواة آخر."],
	"resume":["T2 changed shared data. Its own stack and PC remain separate.","عدّل الخيط الثاني البيانات المشتركة، وله مكدس وعداد برنامج مستقلان."],
	"trace":["Context saved to PCB. A dispatch to a different PID costs two ticks.","حُفظ السياق. يكلف الانتقال إلى عملية أخرى وحدتين زمنيتين."],
	"restored":["Registers restored. Resume the parent when it reaches the queue head.","استُعيدت السجلات. شغّل الأب عند وصوله لمقدمة الطابور."],
	"hint4":["Use the highlighted gate","استخدم البوابة المضيئة"],
	"guided":["Next gate","البوابة التالية"],
	"example":["One valid route from reset","مسار صحيح من البداية"],
	"swcost":["2 ticks per PID change","وحدتان زمنيتان لكل تبديل"],
	"ticket":["Inspect the inactive record to identify its parent.","افحص السجل الخامل لتحديد رقم الأب."]
}
