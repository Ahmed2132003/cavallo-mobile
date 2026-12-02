// Policy texts shown by LegalDocumentScreen (Paymob review requirement).
// Source of truth: the reviewed markdown drafts (Dec 2, 2026). Plain data on
// purpose: the arb files hold only titles; long legal text lives here, one
// block list per language. Update both languages together.

enum LegalDoc { privacy, terms, refund, contact }

enum LegalBlockKind { heading, paragraph, bullet }

class LegalBlock {
  const LegalBlock(this.kind, this.text);

  final LegalBlockKind kind;
  final String text;
}

const String kLegalLastUpdatedEn = 'December 2, 2026';
const String kLegalLastUpdatedAr = '2 ديسمبر 2026';

/// Blocks of [doc] in [languageCode] ('ar', anything else falls back to en).
List<LegalBlock> legalBlocks(LegalDoc doc, String languageCode) {
  final bool ar = languageCode == 'ar';
  return switch (doc) {
    LegalDoc.privacy => ar ? _privacyAr : _privacyEn,
    LegalDoc.terms => ar ? _termsAr : _termsEn,
    LegalDoc.refund => ar ? _refundAr : _refundEn,
    LegalDoc.contact => ar ? _contactAr : _contactEn,
  };
}

const List<LegalBlock> _privacyAr = <LegalBlock>[
  LegalBlock(LegalBlockKind.heading, 'من نحن'),
  LegalBlock(LegalBlockKind.paragraph, 'تطبيق كفالو (Cavallo) يديره أحمد إبراهيم، فرد في مصر ("نحن"). للتواصل: cavallo.sochial@gmail.com، هاتف 01272615244.'),
  LegalBlock(LegalBlockKind.heading, 'البيانات التي نجمعها'),
  LegalBlock(LegalBlockKind.bullet, 'بيانات الحساب: البريد الإلكتروني وكلمة المرور (نخزنها مشفرة)، نوع الحساب (عميل أو نشاط تجاري)، واللغة المفضلة.'),
  LegalBlock(LegalBlockKind.bullet, 'ملف العميل: الاسم المعروض والدولة والمدينة.'),
  LegalBlock(LegalBlockKind.bullet, 'ملف النشاط التجاري: اسم النشاط ونوعه والدولة والمدينة والوصف والتصنيف ورقم الهاتف وصورة الملف.'),
  LegalBlock(LegalBlockKind.bullet, 'المحتوى الذي ترفعه: منشورات وريلز وستوري ومنتجات وصور، ورسائل المحادثة، والطلبات التي يسجلها التاجر، والمتابعات والتقييمات والبلاغات.'),
  LegalBlock(LegalBlockKind.bullet, 'بيانات الاستخدام للتجار: أرقام مشاهدات وتفاعل تظهر في لوحة التحليلات.'),
  LegalBlock(LegalBlockKind.bullet, 'بيانات تقنية: رمز الإشعارات (Firebase Cloud Messaging) وتقارير الأعطال (Sentry).'),
  LegalBlock(LegalBlockKind.bullet, 'المدفوعات: عند شراء خطة تخزين، تدفع في صفحة Paymob. لا نرى ولا نخزن رقم البطاقة أو CVV أو تاريخ الانتهاء. نحتفظ فقط بسجل الدفع: الخطة، المبلغ، العملة، الحالة، ورقم العملية من Paymob.'),
  LegalBlock(LegalBlockKind.heading, 'كيف نستخدمها'),
  LegalBlock(LegalBlockKind.paragraph, 'لتشغيل الحساب والتطبيق، عرض المحتوى والمحادثات، إدارة الاشتراكات والمدفوعات، إرسال الإشعارات، منع الإساءة، وإصلاح الأعطال.'),
  LegalBlock(LegalBlockKind.heading, 'مع من نشاركها'),
  LegalBlock(LegalBlockKind.bullet, 'Paymob: لمعالجة الدفع.'),
  LegalBlock(LegalBlockKind.bullet, 'Firebase (Google): للإشعارات.'),
  LegalBlock(LegalBlockKind.bullet, 'Sentry: لتقارير الأعطال.'),
  LegalBlock(LegalBlockKind.bullet, 'مزود تخزين الملفات: لحفظ الصور والفيديو.'),
  LegalBlock(LegalBlockKind.bullet, 'مستخدمون آخرون: المحتوى الذي تنشره والملف العام للنشاط يظهر للآخرين. المحادثات تظهر لطرفيها فقط.'),
  LegalBlock(LegalBlockKind.paragraph, 'لا نبيع بياناتك.'),
  LegalBlock(LegalBlockKind.heading, 'الاحتفاظ بالبيانات'),
  LegalBlock(LegalBlockKind.paragraph, 'نحتفظ ببياناتك طوال فترة حسابك. عند طلب حذف الحساب نحذف بياناتك خلال 30 يوما، وقد تبقى نسخ احتياطية لفترة قصيرة. سجلات الدفع نحتفظ بها 5 سنوات لأغراض محاسبية. إذا انتهى اشتراك حساب تجاري ولم يتم التجديد، قد يتم حذف المحتوى نهائيا بعد انتهاء الاشتراك: يومين لحسابات التجربة المجانية، و60 يوما للاشتراكات المدفوعة، كما يظهر في التطبيق.'),
  LegalBlock(LegalBlockKind.heading, 'حقوقك'),
  LegalBlock(LegalBlockKind.paragraph, 'يمكنك طلب الاطلاع على بياناتك أو تصحيحها أو حذفها بمراسلتنا على cavallo.sochial@gmail.com. نرد خلال 3 أيام عمل.'),
  LegalBlock(LegalBlockKind.heading, 'الأطفال'),
  LegalBlock(LegalBlockKind.paragraph, 'التطبيق ليس موجها لمن هم أقل من 16 سنة.'),
  LegalBlock(LegalBlockKind.heading, 'الأمان'),
  LegalBlock(LegalBlockKind.paragraph, 'نستخدم اتصالا مشفرا (HTTPS) ونخزن كلمات المرور مشفرة. لا يوجد نظام آمن بنسبة 100%.'),
  LegalBlock(LegalBlockKind.heading, 'التغييرات'),
  LegalBlock(LegalBlockKind.paragraph, 'قد نحدّث هذه السياسة، وسنعرض التاريخ الجديد أعلاها.'),
  LegalBlock(LegalBlockKind.heading, 'التواصل'),
  LegalBlock(LegalBlockKind.paragraph, 'cavallo.sochial@gmail.com | 01272615244'),
];

const List<LegalBlock> _privacyEn = <LegalBlock>[
  LegalBlock(LegalBlockKind.heading, 'Who we are'),
  LegalBlock(LegalBlockKind.paragraph, 'The Cavallo app is run by Ahmed Ibrahim, an individual in Egypt ("we"). Contact: cavallo.sochial@gmail.com, phone +20 127 261 5244.'),
  LegalBlock(LegalBlockKind.heading, 'Data we collect'),
  LegalBlock(LegalBlockKind.bullet, 'Account data: email, password (stored hashed), account type (customer or business), preferred language.'),
  LegalBlock(LegalBlockKind.bullet, 'Customer profile: display name, country, city.'),
  LegalBlock(LegalBlockKind.bullet, 'Business profile: business name, type, country, city, description, category, phone number, profile picture.'),
  LegalBlock(LegalBlockKind.bullet, 'Content you upload: posts, reels, stories, products and images; chat messages; orders recorded by merchants; follows, ratings, reports.'),
  LegalBlock(LegalBlockKind.bullet, 'Usage data for merchants: view and interaction counts shown in the analytics dashboard.'),
  LegalBlock(LegalBlockKind.bullet, 'Technical data: push notification token (Firebase Cloud Messaging) and crash reports (Sentry).'),
  LegalBlock(LegalBlockKind.bullet, 'Payments: when you buy a storage plan you pay on a Paymob page. We never see or store your card number, CVV or expiry date. We keep only a payment record: plan, amount, currency, status, and Paymob\'s transaction ID.'),
  LegalBlock(LegalBlockKind.heading, 'How we use it'),
  LegalBlock(LegalBlockKind.paragraph, 'To run your account and the app, show content and chats, manage subscriptions and payments, send notifications, prevent abuse, and fix crashes.'),
  LegalBlock(LegalBlockKind.heading, 'Who we share it with'),
  LegalBlock(LegalBlockKind.bullet, 'Paymob: payment processing.'),
  LegalBlock(LegalBlockKind.bullet, 'Firebase (Google): notifications.'),
  LegalBlock(LegalBlockKind.bullet, 'Sentry: crash reports.'),
  LegalBlock(LegalBlockKind.bullet, 'File storage provider: to store images and video.'),
  LegalBlock(LegalBlockKind.bullet, 'Other users: content you publish and a business\'s public profile are visible to others. Chats are visible only to the people in them.'),
  LegalBlock(LegalBlockKind.paragraph, 'We do not sell your data.'),
  LegalBlock(LegalBlockKind.heading, 'Retention'),
  LegalBlock(LegalBlockKind.paragraph, 'We keep your data while your account is active. When you ask us to delete your account, we delete your data within 30 days; short-lived backups may remain. Payment records are kept for 5 years for accounting. If a business subscription ends and is not renewed, content may be permanently deleted after the plan ends: 2 days for free-trial accounts, 60 days for paid plans, as the app warns.'),
  LegalBlock(LegalBlockKind.heading, 'Your rights'),
  LegalBlock(LegalBlockKind.paragraph, 'You can ask to see, correct or delete your data at cavallo.sochial@gmail.com. We reply within 3 business days.'),
  LegalBlock(LegalBlockKind.heading, 'Children'),
  LegalBlock(LegalBlockKind.paragraph, 'The app is not meant for people under 16.'),
  LegalBlock(LegalBlockKind.heading, 'Security'),
  LegalBlock(LegalBlockKind.paragraph, 'We use encrypted connections (HTTPS) and store passwords hashed. No system is 100% secure.'),
  LegalBlock(LegalBlockKind.heading, 'Changes'),
  LegalBlock(LegalBlockKind.paragraph, 'We may update this policy; the new date will appear at the top.'),
  LegalBlock(LegalBlockKind.heading, 'Contact'),
  LegalBlock(LegalBlockKind.paragraph, 'cavallo.sochial@gmail.com | +20 127 261 5244'),
];

const List<LegalBlock> _termsAr = <LegalBlock>[
  LegalBlock(LegalBlockKind.heading, '1. القبول'),
  LegalBlock(LegalBlockKind.paragraph, 'باستخدامك تطبيق كفالو (Cavallo) الذي يديره أحمد إبراهيم، فرد في مصر، فإنك توافق على هذه الشروط. إن لم توافق، لا تستخدم التطبيق.'),
  LegalBlock(LegalBlockKind.heading, '2. الحساب'),
  LegalBlock(LegalBlockKind.bullet, 'التسجيل بالبريد الإلكتروني وكلمة المرور، ونوع الحساب إما عميل أو نشاط تجاري.'),
  LegalBlock(LegalBlockKind.bullet, 'أنت مسؤول عن سرية كلمة المرور وعن كل ما يتم من حسابك.'),
  LegalBlock(LegalBlockKind.bullet, 'يجب أن تكون بياناتك صحيحة. العمر الأدنى 16 سنة، و18 سنة لمن يشتري خطة.'),
  LegalBlock(LegalBlockKind.heading, '3. ما يقدمه التطبيق'),
  LegalBlock(LegalBlockKind.paragraph, 'منصة اجتماعية للتجارة: ملفات أنشطة تجارية، منشورات وريلز وستوري، منتجات، محادثات، وتسجيل الطلبات. كفالو لا تبيع المنتجات ولا تحصّل ثمنها، ولا تتحمل مسؤولية الصفقات بين التاجر والعميل. الطلبات في التطبيق هي سجلات يدخلها التاجر.'),
  LegalBlock(LegalBlockKind.heading, '4. الخطط المدفوعة (تخزين)'),
  LegalBlock(LegalBlockKind.paragraph, 'الحسابات التجارية تحصل على مساحة تخزين للمحتوى حسب الخطة. الأسعار الحالية بالجنيه المصري، شهريا:'),
  LegalBlock(LegalBlockKind.bullet, 'Pro | 1 جيجا | 99 جنيه'),
  LegalBlock(LegalBlockKind.bullet, 'Max | 3 جيجا | 199 جنيه'),
  LegalBlock(LegalBlockKind.bullet, 'Ultra | 10 جيجا | 449 جنيه'),
  LegalBlock(LegalBlockKind.bullet, 'Infinity (مخصصة) | من 13 جيجا فأكثر | يحسبه التطبيق (31.5 جنيه لكل جيجا)، بحد أدنى 500 جنيه، من 13 إلى 500 جيجا'),
  LegalBlock(LegalBlockKind.bullet, 'يوجد استخدام تجريبي مجاني لمدة 15 يوما (مع مساحة 100 ميجا) للحسابات التجارية الجديدة.'),
  LegalBlock(LegalBlockKind.bullet, 'الدفع عبر Paymob. كل دفعة تغطي 30 يوما. الاشتراك لا يتجدد تلقائيا من بطاقتك، وتجدده بنفسك من التطبيق، وننبهك قبل الانتهاء بـ 3 أيام ويوم.'),
  LegalBlock(LegalBlockKind.bullet, 'الأسعار قد تتغير، والتغيير لا يؤثر على فترة دفعت ثمنها.'),
  LegalBlock(LegalBlockKind.bullet, 'التفاصيل في سياسة الاسترجاع والإلغاء.'),
  LegalBlock(LegalBlockKind.heading, '5. انتهاء الاشتراك'),
  LegalBlock(LegalBlockKind.paragraph, 'عند انتهاء التجربة أو الاشتراك دون تجديد، يُقفل الحساب التجاري (لا يمكن استخدام لوحة التحكم والنشر) ويظهر تحذير بأن البيانات قد تُحذف نهائيا بعد الانتهاء: يومين لحسابات التجربة المجانية، و60 يوما للاشتراكات المدفوعة. حين تتجاوز مساحتك الحد، لا يمكن رفع محتوى جديد حتى تحذف محتوى أو ترقي الخطة.'),
  LegalBlock(LegalBlockKind.heading, '6. المحتوى والسلوك'),
  LegalBlock(LegalBlockKind.paragraph, 'محتواك ملكك، وتمنحنا ترخيصا محدودا لتخزينه وعرضه داخل التطبيق لتشغيل الخدمة. ممنوع: المحتوى غير القانوني أو المسيء أو المضلل، انتحال الشخصية، بيع سلع محظورة، إساءة استخدام التطبيق أو محاولة اختراقه، الرسائل المزعجة. يمكننا حذف المحتوى أو إيقاف الحسابات المخالفة، وللمستخدمين الإبلاغ عن المحتوى.'),
  LegalBlock(LegalBlockKind.heading, '7. إخلاء المسؤولية وحدود المسؤولية'),
  LegalBlock(LegalBlockKind.paragraph, 'الخدمة تُقدم "كما هي". لا نضمن أنها بلا انقطاع أو أخطاء. في الحدود التي يسمح بها القانون، لا نتحمل خسائر غير مباشرة، وأقصى مسؤولية لنا عن أي مطالبة هي المبلغ الذي دفعته لنا في آخر 3 أشهر.'),
  LegalBlock(LegalBlockKind.heading, '8. الإنهاء'),
  LegalBlock(LegalBlockKind.paragraph, 'يمكنك التوقف عن الاستخدام وطلب حذف الحساب في أي وقت (cavallo.sochial@gmail.com). يمكننا إيقاف حساب يخالف هذه الشروط.'),
  LegalBlock(LegalBlockKind.heading, '9. التعديلات'),
  LegalBlock(LegalBlockKind.paragraph, 'قد نعدل الشروط، والاستمرار في الاستخدام بعد التعديل يعني الموافقة.'),
  LegalBlock(LegalBlockKind.heading, '10. القانون الواجب التطبيق'),
  LegalBlock(LegalBlockKind.paragraph, 'تخضع هذه الشروط لقوانين جمهورية مصر العربية، والمحاكم المصرية المختصة هي صاحبة الاختصاص.'),
  LegalBlock(LegalBlockKind.heading, '11. التواصل'),
  LegalBlock(LegalBlockKind.paragraph, 'cavallo.sochial@gmail.com | 01272615244'),
];

const List<LegalBlock> _termsEn = <LegalBlock>[
  LegalBlock(LegalBlockKind.heading, '1. Acceptance'),
  LegalBlock(LegalBlockKind.paragraph, 'By using the Cavallo app, run by Ahmed Ibrahim, an individual in Egypt, you agree to these terms. If you do not agree, do not use the app.'),
  LegalBlock(LegalBlockKind.heading, '2. Accounts'),
  LegalBlock(LegalBlockKind.bullet, 'You register with an email and password, as a customer or a business.'),
  LegalBlock(LegalBlockKind.bullet, 'You are responsible for your password and everything done from your account.'),
  LegalBlock(LegalBlockKind.bullet, 'Your details must be accurate. Minimum age is 16, and 18 to buy a plan.'),
  LegalBlock(LegalBlockKind.heading, '3. What the app is'),
  LegalBlock(LegalBlockKind.paragraph, 'A social commerce platform: business profiles, posts, reels, stories, products, chat, and order records. Cavallo does not sell products or collect payment for them, and is not responsible for deals between a merchant and a customer. Orders in the app are records entered by the merchant.'),
  LegalBlock(LegalBlockKind.heading, '4. Paid plans (storage)'),
  LegalBlock(LegalBlockKind.paragraph, 'Business accounts get content storage according to their plan. Current prices in Egyptian pounds (EGP), per month:'),
  LegalBlock(LegalBlockKind.bullet, 'Pro | 1 GB | EGP 99'),
  LegalBlock(LegalBlockKind.bullet, 'Max | 3 GB | EGP 199'),
  LegalBlock(LegalBlockKind.bullet, 'Ultra | 10 GB | EGP 449'),
  LegalBlock(LegalBlockKind.bullet, 'Infinity (custom) | 13 GB and above | Calculated by the app (EGP 31.5 per GB), minimum EGP 500, from 13 to 500 GB'),
  LegalBlock(LegalBlockKind.bullet, 'New business accounts get a free trial of 15 days (with 100 MB of storage).'),
  LegalBlock(LegalBlockKind.bullet, 'Payment is through Paymob. Each payment covers 30 days. The plan does not renew automatically from your card; you renew it yourself in the app, and we remind you 3 days and 1 day before it ends.'),
  LegalBlock(LegalBlockKind.bullet, 'Prices may change. A change does not affect a period you already paid for.'),
  LegalBlock(LegalBlockKind.bullet, 'See the Refund and Cancellation Policy for details.'),
  LegalBlock(LegalBlockKind.heading, '5. When a plan ends'),
  LegalBlock(LegalBlockKind.paragraph, 'When a trial or plan ends without renewal, the business account is locked (no console, no publishing) and the app warns that data may be permanently deleted after the plan ends: 2 days after a free trial, 60 days after a paid plan. When you reach your storage limit, you cannot upload new content until you delete content or upgrade.'),
  LegalBlock(LegalBlockKind.heading, '6. Content and conduct'),
  LegalBlock(LegalBlockKind.paragraph, 'You own your content. You give us a limited licence to store and show it inside the app to run the service. Not allowed: illegal, abusive or misleading content, impersonation, selling prohibited goods, abusing or attacking the app, spam. We may remove content or suspend accounts that break these rules. Users can report content.'),
  LegalBlock(LegalBlockKind.heading, '7. Disclaimer and limits'),
  LegalBlock(LegalBlockKind.paragraph, 'The service is provided "as is". We do not promise it will be uninterrupted or error free. To the extent the law allows, we are not liable for indirect losses, and our total liability for any claim is limited to what you paid us in the last 3 months.'),
  LegalBlock(LegalBlockKind.heading, '8. Ending'),
  LegalBlock(LegalBlockKind.paragraph, 'You can stop using the app and ask to delete your account at any time (cavallo.sochial@gmail.com). We may suspend an account that breaks these terms.'),
  LegalBlock(LegalBlockKind.heading, '9. Changes'),
  LegalBlock(LegalBlockKind.paragraph, 'We may change these terms. Continuing to use the app after a change means you accept it.'),
  LegalBlock(LegalBlockKind.heading, '10. Governing law'),
  LegalBlock(LegalBlockKind.paragraph, 'These terms are governed by the laws of the Arab Republic of Egypt. The competent Egyptian courts have jurisdiction.'),
  LegalBlock(LegalBlockKind.heading, '11. Contact'),
  LegalBlock(LegalBlockKind.paragraph, 'cavallo.sochial@gmail.com | +20 127 261 5244'),
];

const List<LegalBlock> _refundAr = <LegalBlock>[
  LegalBlock(LegalBlockKind.heading, 'المنتج'),
  LegalBlock(LegalBlockKind.paragraph, 'اشتراك شهري (30 يوما) في مساحة تخزين رقمية داخل تطبيق كفالو (Pro 99 ج / 1 جيجا، Max 199 ج / 3 جيجا، Ultra 449 ج / 10 جيجا، Infinity من 13 جيجا، 31.5 ج للجيجا بحد أدنى 500 ج). الدفع بالجنيه المصري عبر Paymob. لا يوجد شحن أو منتج مادي.'),
  LegalBlock(LegalBlockKind.heading, 'التجديد والإلغاء'),
  LegalBlock(LegalBlockKind.bullet, 'كل دفعة تغطي 30 يوما. لا نسحب من بطاقتك تلقائيا. نرسل لك تنبيها قبل الانتهاء بـ 3 أيام ويوم.'),
  LegalBlock(LegalBlockKind.bullet, 'لإلغاء الاشتراك: لا تجدده. يستمر الوصول حتى نهاية الشهر المدفوع، ثم يُقفل الحساب التجاري. لا يوجد زر "إلغاء" منفصل حاليا.'),
  LegalBlock(LegalBlockKind.bullet, 'مراجعة المحتوى: قبل انتهاء الاشتراك يمكنك حذف ما لا تريده. بعد انتهاء الاشتراك يُقفل الحساب، وقد يُحذف المحتوى نهائيا بعد 60 يوما من انتهاء الاشتراك المدفوع (يومين فقط بعد انتهاء التجربة المجانية).'),
  LegalBlock(LegalBlockKind.heading, 'تغيير الخطة'),
  LegalBlock(LegalBlockKind.bullet, 'الترقية: تتم بدفع سعر الخطة الجديدة من التطبيق.'),
  LegalBlock(LegalBlockKind.bullet, 'التخفيض: يُجدول لنهاية الفترة الحالية. لا يمكن وجود أكثر من تغيير معلق في نفس الوقت. لا يُسمح بالتخفيض إذا كان استخدامك للتخزين أكبر من مساحة الخطة الجديدة، فاحذف محتوى أولا.'),
  LegalBlock(LegalBlockKind.bullet, 'لا نعد بحساب جزء من الفترة عند التغيير.'),
  LegalBlock(LegalBlockKind.heading, 'الاسترجاع'),
  LegalBlock(LegalBlockKind.paragraph, 'لا نسترجع المبلغ بعد استخدام الخدمة، إلا في هذه الحالات:'),
  LegalBlock(LegalBlockKind.bullet, '1. تم خصم المبلغ مرتين أو بالخطأ.'),
  LegalBlock(LegalBlockKind.bullet, '2. دفعت ولم يتم تفعيل خطتك ولم نستطع إصلاح المشكلة.'),
  LegalBlock(LegalBlockKind.bullet, '3. طلبت الاسترجاع خلال 48 ساعة من الدفع ولم تستخدم مساحة تتجاوز المجانية (100 ميجا).'),
  LegalBlock(LegalBlockKind.paragraph, 'كيف تطلب: راسلنا على cavallo.sochial@gmail.com بالبريد المسجل في حسابك، مع رقم العملية (يظهر في إيصال Paymob) وسبب الطلب. نرد خلال 3 أيام عمل.'),
  LegalBlock(LegalBlockKind.paragraph, 'كيف يتم الرد للمال: يُرد المبلغ كاملا إلى وسيلة الدفع الأصلية عبر Paymob. قد يستغرق ظهوره في حسابك 5 إلى 14 يوم عمل حسب البنك.'),
  LegalBlock(LegalBlockKind.heading, 'فشل الدفع'),
  LegalBlock(LegalBlockKind.paragraph, 'إذا فشل الدفع، لا تتغير خطتك ولا يُخصم منك شيء. إذا خُصم المبلغ ولم تتفعل الخطة، لا تدفع مرة ثانية، وراسلنا برقم العملية.'),
  LegalBlock(LegalBlockKind.heading, 'التواصل'),
  LegalBlock(LegalBlockKind.paragraph, 'cavallo.sochial@gmail.com | 01272615244'),
];

const List<LegalBlock> _refundEn = <LegalBlock>[
  LegalBlock(LegalBlockKind.heading, 'The product'),
  LegalBlock(LegalBlockKind.paragraph, 'A 30-day digital storage subscription inside the Cavallo app (Pro EGP 99 / 1 GB, Max EGP 199 / 3 GB, Ultra EGP 449 / 10 GB, Infinity from 13 GB at EGP 31.5 per GB, minimum EGP 500). Paid in Egyptian pounds through Paymob. Nothing is shipped.'),
  LegalBlock(LegalBlockKind.heading, 'Renewal and cancellation'),
  LegalBlock(LegalBlockKind.bullet, 'Each payment covers 30 days. We do not charge your card automatically. We remind you 3 days and 1 day before it ends.'),
  LegalBlock(LegalBlockKind.bullet, 'To cancel: do not renew. Access continues to the end of the paid month, then the business account is locked. There is no separate "cancel" button at the moment.'),
  LegalBlock(LegalBlockKind.bullet, 'Before the plan ends you can delete content you do not want. After the plan ends the account is locked, and content may be permanently deleted 60 days after a paid plan ends (only 2 days after a free trial ends).'),
  LegalBlock(LegalBlockKind.heading, 'Changing plan'),
  LegalBlock(LegalBlockKind.bullet, 'Upgrade: pay the new plan\'s price in the app.'),
  LegalBlock(LegalBlockKind.bullet, 'Downgrade: it is scheduled for the end of the current period. Only one pending change is allowed at a time. A downgrade is blocked if your storage use is above the new plan\'s size; delete content first.'),
  LegalBlock(LegalBlockKind.bullet, 'We do not promise to prorate part of a period on a change.'),
  LegalBlock(LegalBlockKind.heading, 'Refunds'),
  LegalBlock(LegalBlockKind.paragraph, 'We do not refund after the service has been used, except when:'),
  LegalBlock(LegalBlockKind.bullet, '1. You were charged twice or by mistake.'),
  LegalBlock(LegalBlockKind.bullet, '2. You paid but your plan was not activated and we could not fix it.'),
  LegalBlock(LegalBlockKind.bullet, '3. You ask within 48 hours of paying and have not used storage beyond the free tier (100 MB).'),
  LegalBlock(LegalBlockKind.paragraph, 'How to ask: email cavallo.sochial@gmail.com from the email on your account with the transaction number (shown on the Paymob receipt) and the reason. We reply within 3 business days.'),
  LegalBlock(LegalBlockKind.paragraph, 'How the money comes back: in full to the original payment method through Paymob. It may take 5 to 14 business days to show, depending on your bank.'),
  LegalBlock(LegalBlockKind.heading, 'Failed payments'),
  LegalBlock(LegalBlockKind.paragraph, 'If a payment fails, your plan does not change and nothing is charged. If you were charged but your plan did not activate, do not pay again; email us the transaction number.'),
  LegalBlock(LegalBlockKind.heading, 'Contact'),
  LegalBlock(LegalBlockKind.paragraph, 'cavallo.sochial@gmail.com | +20 127 261 5244'),
];

const List<LegalBlock> _contactAr = <LegalBlock>[
  LegalBlock(LegalBlockKind.heading, 'كفالو (Cavallo)'),
  LegalBlock(LegalBlockKind.paragraph, 'يديره أحمد إبراهيم، فرد في مصر.'),
  LegalBlock(LegalBlockKind.bullet, 'البريد: cavallo.sochial@gmail.com'),
  LegalBlock(LegalBlockKind.bullet, 'الهاتف / واتساب: 01272615244 (+20 127 261 5244)'),
  LegalBlock(LegalBlockKind.bullet, 'الرد: خلال 3 أيام عمل'),
  LegalBlock(LegalBlockKind.heading, 'ما نساعدك فيه'),
  LegalBlock(LegalBlockKind.bullet, 'مشاكل الحساب وكلمة المرور'),
  LegalBlock(LegalBlockKind.bullet, 'الدفع والاشتراكات (اكتب رقم العملية من إيصال Paymob)'),
  LegalBlock(LegalBlockKind.bullet, 'طلبات الاسترجاع (انظر سياسة الاسترجاع والإلغاء)'),
  LegalBlock(LegalBlockKind.bullet, 'طلبات الاطلاع على البيانات أو حذفها (انظر سياسة الخصوصية)'),
  LegalBlock(LegalBlockKind.bullet, 'الإبلاغ عن محتوى مخالف'),
  LegalBlock(LegalBlockKind.heading, 'عند مراسلتنا اكتب'),
  LegalBlock(LegalBlockKind.paragraph, 'البريد المسجل في حسابك، وصف المشكلة، ولقطة شاشة إن أمكن.'),
];

const List<LegalBlock> _contactEn = <LegalBlock>[
  LegalBlock(LegalBlockKind.heading, 'Cavallo'),
  LegalBlock(LegalBlockKind.paragraph, 'Run by Ahmed Ibrahim, an individual in Egypt.'),
  LegalBlock(LegalBlockKind.bullet, 'Email: cavallo.sochial@gmail.com'),
  LegalBlock(LegalBlockKind.bullet, 'Phone / WhatsApp: +20 127 261 5244 (01272615244)'),
  LegalBlock(LegalBlockKind.bullet, 'Reply time: within 3 business days'),
  LegalBlock(LegalBlockKind.heading, 'What we help with'),
  LegalBlock(LegalBlockKind.bullet, 'Account and password problems'),
  LegalBlock(LegalBlockKind.bullet, 'Payments and subscriptions (include the transaction number from your Paymob receipt)'),
  LegalBlock(LegalBlockKind.bullet, 'Refund requests (see the Refund and Cancellation Policy)'),
  LegalBlock(LegalBlockKind.bullet, 'Requests to see or delete your data (see the Privacy Policy)'),
  LegalBlock(LegalBlockKind.bullet, 'Reporting content that breaks the rules'),
  LegalBlock(LegalBlockKind.heading, 'When you write, include'),
  LegalBlock(LegalBlockKind.paragraph, 'The email on your account, a description of the problem, and a screenshot if you can.'),
];
