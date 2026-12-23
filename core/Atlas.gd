extends RefCounted
## Public names and narrative labels. The boards own their specialist vocabulary.
const WORLDS=["boot","life","rail","vault"]
const TITLES=[["The Awakening","الصحوة"],["The Lost Identity","الهوية المفقودة"],["The Broken Timeline","الخط الزمني المكسور"],["The Silent Floor","الطابق الصامت"]]
const PLACES=[["Apartment 317","الشقة ٣١٧"],["Replication laboratory","مختبر الاستنساخ"],["Central dispatch","مركز التحكّم"],["Identity vault","خزنة الهوية"]]
const SUBJECTS=["Boot & Serve","Process Life","Scheduler Challenge","Deadlock Escape"]
const ACCENTS=[Color("59f9dc"),Color("70caff"),Color("ffbf55"),Color("ff708e")]
const MUSIC=["city","layer","signals","depth"]
const BEDS=["rain","air","platform","servers"]
const MODES=["training","challenge","showcase","instructor"]
const MODE_NAMES=[["Training","تدريب"],["Challenge","تحدّي"],["Showcase","عرض آلي"],["Instructor","للمدرّس"]]
const MODE_TIPS=[
	["Practise one mission. Use hints, undo or retry as often as you need.","تدرّب على مهمة واحدة. استخدم التلميحات والتراجع وإعادة المحاولة بحرّية."],
	["Solve a single case with restricted assistance. Aim for a clean run.","حلّ قضية بتلميحات محدودة وحاول إتمامها دون أخطاء."],
	["Automatic demonstration. Watch the simulation make each move. Esc to leave.","عرض تلقائي فقط. راقب خطوات المحاكاة. اضغط زر الإيقاف للخروج."],
	["Teaching view with guided solutions. Open the archive for concepts and mechanics.","وضع التدريس مع مفاتيح الحل. افتح الأرشيف لربط المفاهيم بآليّات اللعب."]]
const MISSIONS=[
	[["Cold start","الإقلاع"],["Call router","توجيه النداءات"],["Kernel gate","بوابة النواة"],["Interrupt emergency","طوارئ المقاطعات"],["Restore life support","استعادة التهوية"]],
	[["The assembly line","خطّ التجميع"],["Broken checkpoint","نقطة الحفظ"],["Ghost in the ledger","سجلّ الأشباح"],["Clone chambers","غرف الاستنساخ"],["The relay","صندوق البريد"],["Identity reconstruction","استعادة الهوية"]],
	[["FCFS  /  Convoy","ترتيب الوصول"],["SJF  /  Short lines","الأقصر أولاً"],["Priority  /  Services","أولوية الخدمات"],["Round Robin  /  Time slices","الشرائح الزمنية"],["Starvation  /  Night freight","التجويع"],["Aging  /  Fair access","رفع الأولوية"],["Mixed arrivals","الوصول المتفاوت"],["Quantum lab","مختبر الشريحة"],["Emergency rescue","الإخلاء الطارئ"]],
	[["Robot interlock","الروبوتات العالقة"],["Break the conditions","كسر الشروط"],["Instance chamber","غرفة النُّسخ"],["Banker’s vault","خزنة المصرفي"],["Request airlock","حاجز الطلبات"],["Deadlock scan","كشف التعطّل"],["Recovery bay","محطّة الاستعادة"],["The Nexus Protocol","بروتوكول نِكسس"]]]
const CLUES=[["Watchdog timer","مؤقت المراقبة"],["Genealogy register","سجلّ النّسب"],["Emergency manifest","سجلّ الطوارئ"],["Recovery manifest","سجلّ الاسترجاع"]]
const ACTIONS={
	"terminal":["Access terminal","ادخل إلى النظام"],"echo":["Memory echo","صدى الذاكرة"],"exit":["Maintenance lift","مصعد الصيانة"],
	"link":["Liberation","التحرير"],"isolate":["Containment","الاحتواء"],"haven":["Reconciliation","المصالحة"],"audit":["The Forgotten Engineer","المهندس المنسيّ"]}
const CHOICES=["link","isolate","haven","audit"]
const OUTCOMES={
	"link":["Open the city uplink. Lina will share the public network without restrictions.","افتح قناة المدينة. ستدخل لينا الشبكة العامة بلا قيود."],
	"isolate":["Seal the vault. Residents will be safe and Lina will lose contact with them.","اعزل الخزنة. سيبقى السكان بأمان وستفقد لينا الاتصال بهم."],
	"haven":["Preserve the copy in an independent system. She decides when to answer.","احفظ النسخة في نظام مستقلّ. هي من تختار متى تردّ."],
	"audit":["Seal both signatures in the archive and expose the true author of the order.","احفظ التوقيعين في الأرشيف واكشف صاحب أمر العزل الحقيقي."]}
const HELP=[
	["Click a station or use its number. Route each service to its destination.","اختر المحطة بالماوس أو برقمها ووجّه كل خدمة إلى وجهتها."],
	["Read the PCB. Follow the owner, state and order of each message.","اقرأ سجلّ العملية. تتبّع المالك والحالة وترتيب كل رسالة."],
	["Choose a ready train. Z rewinds a dispatch. Compare the finished timelines.","اختر قطاراً جاهزاً. تراجع عن الإرسال وقارن الجداول المكتملة."],
	["Inspect outstanding requests. Preserve a path to completion before granting.","افحص الطلبات المعلّقة. تأكّد من وجود مسار للإنجاز قبل المنح."]]
const KEYS=["forward","back","left","right","interact","guide"]
const KEY_NAMES=[["Forward","تقدّم"],["Back","تراجع"],["Left","يسار"],["Right","يمين"],["Interact","تفاعل"],["Auto-walk","سير آلي"]]
const QUICK=[[0,1,2,3,4],[0,1,2,3,4],[0,1,2,3],[0,3,4,5,6]]
