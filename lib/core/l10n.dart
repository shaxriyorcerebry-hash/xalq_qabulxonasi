// UI matnlari — 3 tilda (uz / ru / en).
// Kontent (bo'limlar, xizmatlar, FAQ, navbat) esa `data/app_data.dart` da.
// Har bir matn `[uz, ru, en]` uchligi sifatida saqlanadi.

enum Lang { uz, ru, en }

extension LangLabel on Lang {
  /// Almashtirgich yorlig'i.
  String get label {
    switch (this) {
      case Lang.uz:
        return "O'Z";
      case Lang.ru:
        return 'РУ';
      case Lang.en:
        return 'EN';
    }
  }

  String get nativeName {
    switch (this) {
      case Lang.uz:
        return "O'zbekcha";
      case Lang.ru:
        return 'Русский';
      case Lang.en:
        return 'English';
    }
  }

  String get flag {
    switch (this) {
      case Lang.uz:
        return '🇺🇿';
      case Lang.ru:
        return '🇷🇺';
      case Lang.en:
        return '🇬🇧';
    }
  }
}

/// Barcha UI matnlari. `Tr(lang).xxx` orqali olinadi.
class Tr {
  final Lang lang;
  const Tr(this.lang);

  String _p(List<String> v) => v[lang.index];

  // ── Umumiy / brand ──────────────────────────────────────────────
  String get appName => _p(const ['Xalq qabulxonasi', 'Народная приёмная', 'Public Reception']);
  String get orgFullName => _p(const [
        "O'zbekiston Respublikasi Prezidentining Xalq qabulxonasi",
        'Народная приёмная Президента Республики Узбекистан',
        "Public Reception of the President of the Republic of Uzbekistan",
      ]);
  String get orgFullNameRegional => _p(const [
        "O'zbekiston Respublikasi Prezidentining Toshkent viloyatidagi Xalq qabulxonasi",
        'Народная приёмная Президента Республики Узбекистан в Ташкентской области',
        "Public Reception of the President of the Republic of Uzbekistan in Tashkent region",
      ]);
  String get back => _p(const ['Orqaga', 'Назад', 'Back']);
  String get close => _p(const ['Yopish', 'Закрыть', 'Close']);
  String get retry => _p(const ['Qayta urinish', 'Повторить', 'Retry']);
  String get loadError => _p(const ['Ma\'lumotni yuklab bo\'lmadi', 'Не удалось загрузить', 'Could not load']);
  String get cancel => _p(const ['Bekor qilish', 'Отмена', 'Cancel']);
  String get ok => _p(const ['OK', 'ОК', 'OK']);
  String get loading => _p(const ['Yuklanmoqda…', 'Загрузка…', 'Loading…']);
  String get comingSoon => _p(const ['Tez orada', 'Скоро', 'Coming soon']);

  // ── Login ───────────────────────────────────────────────────────
  String get loginWelcome => _p(const ['Xush kelibsiz', 'Добро пожаловать', 'Welcome']);
  String get loginSubtitle => _p(const [
        'Davom etish uchun tizimga kiring',
        'Войдите, чтобы продолжить',
        'Sign in to continue',
      ]);
  String get phoneLabel => _p(const ['Telefon raqami', 'Номер телефона', 'Phone number']);
  String get phoneHint => _p(const ['+998 90 123 45 67', '+998 90 123 45 67', '+998 90 123 45 67']);
  String get passportLabel => _p(const ['Passport seriyasi', 'Серия паспорта', 'Passport series']);
  String get passportHint => _p(const ['AA1234567', 'AA1234567', 'AA1234567']);
  String get passwordLabel => _p(const ['Parol', 'Пароль', 'Password']);
  String get passwordHint => _p(const ['••••••••', '••••••••', '••••••••']);
  String get rememberMe => _p(const ['Meni eslab qol', 'Запомнить меня', 'Remember me']);
  String get forgotPassword => _p(const ['Parolni unutdingizmi?', 'Забыли пароль?', 'Forgot password?']);
  String get loginBtn => _p(const ['Kirish', 'Войти', 'Sign in']);
  String get guestBtn => _p(const ['Mehmon sifatida davom etish', 'Продолжить как гость', 'Continue as guest']);
  String get noAccount => _p(const ["Hisobingiz yo'qmi?", 'Нет аккаунта?', "Don't have an account?"]);
  String get register => _p(const ["Ro'yxatdan o'tish", 'Регистрация', 'Register']);
  String get haveAccount => _p(const ['Hisobingiz bormi?', 'Есть аккаунт?', 'Have an account?']);
  String get loginLink => _p(const ['Kirish', 'Войти', 'Sign in']);
  String get continueBtn => _p(const ['Davom etish', 'Продолжить', 'Continue']);

  // ── OTP (Telegram — TZ §3.4) ────────────────────────────────────
  String get otpTitle => _p(const ['Tasdiqlash kodi', 'Код подтверждения', 'Verification code']);
  String otpSubtitle(String target) => _p([
        '$target raqamiga Telegram orqali yuborilgan 6 raqamli kodni kiriting',
        'Введите 6-значный код, отправленный в Telegram на $target',
        'Enter the 6-digit code sent via Telegram to $target',
      ]);
  String get otpSent => _p(const ['Kod Telegram orqali yuborildi', 'Код отправлен в Telegram', 'Code sent via Telegram']);
  String get otpVerify => _p(const ['Tasdiqlash', 'Подтвердить', 'Verify']);
  String get otpInvalid => _p(const ['6 raqamli kodni kiriting', 'Введите 6-значный код', 'Enter the 6-digit code']);
  String get otpResend => _p(const ['Kodni qayta yuborish', 'Отправить код повторно', 'Resend code']);
  String otpResendIn(int s) => _p([
        '${s}s dan keyin qayta yuborish',
        'Повторить через $s с',
        'Resend in ${s}s',
      ]);
  String get otpDemoHint => _p(const ['(demo — istalgan 6 raqam)', '(демо — любые 6 цифр)', '(demo — any 6 digits)']);

  // ── Ro'yxatdan o'tish (TZ §3) ───────────────────────────────────
  String get registerTitle => _p(const ["Ro'yxatdan o'tish", 'Регистрация', 'Registration']);
  String get registerSubtitle => _p(const [
        'Passport seriyasi va shaxsiy ma\'lumotlaringizni kiriting',
        'Введите серию паспорта и личные данные',
        'Enter your passport series and personal details',
      ]);
  String get fioLabel => _p(const ['F.I.Sh (to\'liq)', 'Ф.И.О (полностью)', 'Full name']);
  String get fioHint => _p(const ['Familiya Ism Sharif', 'Фамилия Имя Отчество', 'Last First Middle']);
  String get passportCheckFailed => _p(const [
        'Passport seriyasi noto\'g\'ri — tekshiruvdan o\'tmadi',
        'Серия паспорта неверна — не прошла проверку',
        'Invalid passport series — verification failed',
      ]);

  /// Faqat **format** xatosi — server tekshiruvidan oldin.
  String get passportFormatInvalid => _p(const [
        'Passport seriyasi 2 harf va 7 raqamdan iborat bo\'lishi kerak (AA1234567)',
        'Серия паспорта: 2 буквы и 7 цифр (AA1234567)',
        'Passport series must be 2 letters and 7 digits (AA1234567)',
      ]);
  String get phoneInvalid => _p(const ['Telefon raqamini to\'g\'ri kiriting', 'Введите корректный номер', 'Enter a valid phone number']);

  // ── Ro'yxat sehrgari (multi-step, 2026-07-26) ───────────────────
  String stepOf(int cur, int total) => '$cur / $total';
  String get stepIdentity => _p(const ['Shaxsni tasdiqlash', 'Подтверждение личности', 'Identity']);
  String get stepPersonal => _p(const ['Shaxsiy ma\'lumotlar', 'Личные данные', 'Personal details']);
  String get stepAddress => _p(const ['Yashash manzili', 'Адрес проживания', 'Residence']);
  String get stepConfirm => _p(const ['Tasdiqlash', 'Подтверждение', 'Confirm']);
  /// Tug'ilgan sana — passport seriyasida kodlanmagani uchun so'raladi.
  String get birthLabel => _p(const ['Tug\'ilgan sana', 'Дата рождения', 'Date of birth']);
  String get birthHint => _p(const ['kk.oo.yyyy', 'дд.мм.гггг', 'dd.mm.yyyy']);
  String get birthDateInvalid => _p(const [
        'Tug\'ilgan sanani to\'g\'ri kiriting (kk.oo.yyyy)',
        'Введите корректную дату рождения (дд.мм.гггг)',
        'Enter a valid date of birth (dd.mm.yyyy)',
      ]);

  String get passportCheckBtn => _p(const ['Tekshirish', 'Проверить', 'Verify']);
  String get passportStepHint => _p(const [
        'Passport seriyasini kiriting — 2 harf va 7 raqam (masalan AA1234567)',
        'Введите серию паспорта — 2 буквы и 7 цифр (например AA1234567)',
        'Enter your passport series — 2 letters and 7 digits (e.g. AA1234567)',
      ]);
  String get passportVerified => _p(const ['Passport tasdiqlandi', 'Паспорт подтверждён', 'Passport verified']);

  // ── Ro'yxat: qo'lda kiritish (2026-07-28) ───────────────────────
  String get stepContact => _p(const ['Aloqa va parol', 'Контакты и пароль', 'Contact & password']);
  String get personalStepHint => _p(const [
        'Pasport yoki ID-kartangizdagi ma\'lumotlarni aynan kiriting',
        'Введите данные точно как в паспорте или ID-карте',
        'Enter the details exactly as in your passport or ID card',
      ]);
  String get contactStepHint => _p(const [
        'Parol hisobingizni himoyalaydi — kirishda so\'raladi',
        'Пароль защищает ваш аккаунт — он запрашивается при входе',
        'The password protects your account — it is required to sign in',
      ]);
  String get middleNameOptional => _p(const ['Sharifi (ixtiyoriy)', 'Отчество (необязательно)', 'Middle name (optional)']);
  String get birthDateHint => _p(const ['kk.oo.yyyy', 'дд.мм.гггг', 'dd.mm.yyyy']);
  String get birthDateRequired => _p(const [
        'Tug\'ilgan sanani kk.oo.yyyy shaklida kiriting',
        'Введите дату рождения в формате дд.мм.гггг',
        'Enter your birth date as dd.mm.yyyy',
      ]);
  String get nameRequired => _p(const [
        'Familiya va ismni to\'liq kiriting',
        'Введите фамилию и имя полностью',
        'Enter your last and first name in full',
      ]);
  String get birthDateLabel => _p(const ['Tug\'ilgan sana', 'Дата рождения', 'Birth date']);
  String get genderLabel => _p(const ['Jinsi', 'Пол', 'Gender']);
  String get genderMale => _p(const ['Erkak', 'Мужской', 'Male']);
  String get genderFemale => _p(const ['Ayol', 'Женский', 'Female']);
  String get phoneOptionalLabel => _p(const ['Telefon (ixtiyoriy)', 'Телефон (необязательно)', 'Phone (optional)']);
  String get geoRoutingNote => _p(const [
        'Online murojaatlaringiz aynan shu tumanga — mas\'ul hokim/xodimga yuboriladi',
        'Ваши онлайн-обращения будут направлены именно в этот район — ответственному',
        'Your online appeals will be routed to this district\'s responsible official',
      ]);
  String get geoLoadError => _p(const [
        'Hududlarni yuklab bo\'lmadi. Internetni tekshirib qayta urining',
        'Не удалось загрузить регионы. Проверьте интернет и повторите',
        'Could not load regions. Check your connection and retry',
      ]);
  String get reviewTitle => _p(const ['Ma\'lumotlaringizni tekshiring', 'Проверьте свои данные', 'Review your details']);
  String get submitRegister => _p(const ['Ro\'yxatdan o\'tish', 'Зарегистрироваться', 'Create account']);
  String get alreadyRegTitle => _p(const ['Bu passport ro\'yxatda bor', 'Паспорт уже зарегистрирован', 'Passport already registered']);
  String get alreadyRegBody => _p(const [
        'Bu passport seriyasi bilan hisob allaqachon mavjud. Kirish sahifasiga o\'tasizmi?',
        'С этой серией паспорта уже есть аккаунт. Перейти ко входу?',
        'An account with this passport series already exists. Go to sign in?',
      ]);
  String get goToLogin => _p(const ['Kirishga o\'tish', 'Перейти ко входу', 'Go to sign in']);

  // ── Bottom navigation ───────────────────────────────────────────
  String get navInfo => _p(const ["Ma'lumot", 'Информация', 'Info']);
  String get navGetQueue => _p(const ['Navbat olish', 'Взять талон', 'Get ticket']);
  String get navQueueStatus => _p(const ['Navbat holati', 'Статус очереди', 'Queue status']);
  String get navAi => _p(const ['AI suhbat', 'AI чат', 'AI chat']);
  String get navHome => _p(const ['Asosiy', 'Главная', 'Home']);
  String get navMurojaat =>
      _p(const ['Arizalarni ko‘rish', 'Посмотреть заявления', 'View applications']);

  /// Bottom nav tab uchun qisqa nom (uzun matn sig'maydi).
  String get navMurojaatShort => _p(const ['Murojaatlar', 'Обращения', 'Appeals']);

  /// Navbat holati ekranidagi ogohlantirish — chek endi ilovadan emas,
  /// qabulxona binosidagi kioskdan olinadi.
  String get queueGetNoticeTitle => _p(const ['Navbat olish', 'Получение талона', 'Getting a ticket']);
  String get queueGetNoticeBody => _p(const [
        'Toshkent viloyati xalq qabulxonasida navbat olishingiz mumkin',
        'Талон можно получить в народной приёмной Ташкентской области',
        'You can get a ticket at the Tashkent region people\'s reception',
      ]);
  String get queueGetNoticeHint => _p(const [
        'Chek qabulxona binosidagi kiosk orqali beriladi',
        'Талон выдаётся через киоск в здании приёмной',
        'The ticket is issued via the kiosk in the reception building',
      ]);

  // ── Drawer ──────────────────────────────────────────────────────
  String get menu => _p(const ['Menyu', 'Меню', 'Menu']);
  String get drawerHome => _p(const ['Bosh sahifa', 'Главная', 'Home']);
  String get drawerQabul => _p(const ['Qabul tartibi', 'Порядок приёма', 'Reception procedure']);
  String get drawerJadval => _p(const ['Ish vaqti va jadval', 'Часы работы', 'Schedule']);
  String get drawerBolimlar => _p(const ["Bo'limlar va xodimlar", 'Отделы и сотрудники', 'Departments']);
  String get drawerXizmatlar => _p(const ['Xizmatlar', 'Услуги', 'Services']);
  String get drawerFaq => _p(const ['Ko\'p beriladigan savollar', 'Частые вопросы', 'FAQ']);
  String get drawerContact => _p(const ["Bog'lanish va manzil", 'Контакты и адрес', 'Contact & address']);
  String get language => _p(const ['Til', 'Язык', 'Language']);
  String get theme => _p(const ['Ko\'rinish', 'Тема', 'Appearance']);
  String get darkMode => _p(const ['Tungi rejim', 'Тёмная тема', 'Dark mode']);
  String get lightMode => _p(const ['Kunduzgi rejim', 'Светлая тема', 'Light mode']);
  String get logout => _p(const ['Chiqish', 'Выйти', 'Log out']);
  String get logoutConfirm => _p(const [
        'Hisobdan chiqmoqchimisiz?',
        'Выйти из аккаунта?',
        'Do you want to log out?',
      ]);

  // Drawer bo'lim sarlavhalari (bosh harflar bilan chiziladi) va
  // bandlarning qisqa izohlari.
  String get drawerSecMenu => _p(const ["Bo'limlar", 'Разделы', 'Sections']);
  String get drawerSecSettings => _p(const ['Sozlamalar', 'Настройки', 'Settings']);
  String get drawerSecAccount => _p(const ['Hisob', 'Аккаунт', 'Account']);
  String get drawerProfileHint => _p(const [
        "Shaxsiy ma'lumotlar va yashash manzili",
        'Личные данные и адрес проживания',
        'Personal data and address',
      ]);
  String get drawerFaqHint => _p(const [
        "Eng ko'p so'raladigan savollarga javob",
        'Ответы на частые вопросы',
        'Answers to common questions',
      ]);
  String get drawerContactHint => _p(const [
        'Manzil, telefon va ish vaqti',
        'Адрес, телефон и часы работы',
        'Address, phone and working hours',
      ]);
  String get drawerThemeHint => _p(const [
        "Ko'zga qulay to'q ko'rinish",
        'Тёмное оформление',
        'Easier on the eyes',
      ]);
  String get drawerLogoutHint => _p(const [
        'Hisobdan chiqib, login oynasiga qaytish',
        'Выйти и вернуться к входу',
        'Sign out and return to login',
      ]);

  // ── Info home ───────────────────────────────────────────────────
  String get infoTitle => _p(const ["Kerakli bo'limni tanlang", 'Выберите нужный раздел', 'Choose a section']);
  String get infoSubtitle => _p(const [
        "Qabul, jadval, bo'limlar va xizmatlar haqida ma'lumot",
        'Информация о приёме, расписании, отделах и услугах',
        'Information about reception, schedule, departments and services',
      ]);
  String get quickActions => _p(const ['Tezkor amallar', 'Быстрые действия', 'Quick actions']);

  // ── Qabul ───────────────────────────────────────────────────────
  String get stepsTitle => _p(const ['Qabulga yozilish bosqichlari', 'Этапы записи на приём', 'Reception steps']);
  String get docsTitle => _p(const ['Kerakli hujjatlar', 'Необходимые документы', 'Required documents']);

  // ── Qabul tartibi: qonuniy eslatma (info_kiosk'dan) ─────────────
  String get qabulNote => _p(const [
        "Quyidagi murojaatlar ko'rib chiqilmaydi:\n"
            "•  anonim murojaatlar;\n"
            "•  jismoniy va yuridik shaxslarning vakillari orqali berilgan murojaatlar, ularning vakolatini tasdiqlovchi hujjatlar mavjud bo'lmagan taqdirda;\n"
            "•  mazkur Qonunda belgilangan boshqa talablarga muvofiq bo'lmagan murojaatlar.\n\n"
            "Murojaatlar ko'rmay qoldirilganda tegishli xulosa tuziladi, u davlat organining, tashkilotning rahbari yoki ularning vakolat berilgan mansabdor shaxsi tomonidan tasdiqlanadi.",
        'Не подлежат рассмотрению следующие обращения:\n'
            '•  анонимные обращения;\n'
            '•  обращения, поданные через представителей физических и юридических лиц, при отсутствии документов, подтверждающих их полномочия;\n'
            '•  обращения, не соответствующие иным требованиям, установленным настоящим Законом.\n\n'
            'При оставлении обращения без рассмотрения составляется соответствующее заключение, которое утверждается руководителем государственного органа, организации либо их уполномоченным должностным лицом.',
        'The following appeals shall not be considered:\n'
            '•  anonymous appeals;\n'
            '•  appeals submitted through representatives where documents confirming their authority are absent;\n'
            '•  appeals that do not meet other requirements established by this Law.\n\n'
            'When an appeal is left without consideration, a corresponding conclusion is drawn up and approved by the head of the state body or organisation, or by their authorised official.',
      ]);
  String get lawRef => _p(const [
        "O'zbekiston Respublikasining Qonuni 445-son, 29-modda",
        'Закон Республики Узбекистан № 445, статья 29',
        'Law of the Republic of Uzbekistan No. 445, Article 29',
      ]);

  // ── Jadval ──────────────────────────────────────────────────────
  String get jadvalPersonal => _p(const [
        'Shaxsiy murojaat qabuli',
        'Личный приём граждан',
        'In-person reception',
      ]);
  String get jadvalMobile => _p(const ['Sayyor qabul', 'Выездной приём', 'Mobile reception']);
  String get shaxsiyDesc => _p(const [
        "Hokim va hokim o'rinbosarlari qabul jadvali",
        'График приёма хокима и заместителей',
        'Governor and deputies reception schedule',
      ]);
  String get chooseOrg => _p(const [
        'Tashkilotni tanlang',
        'Выберите организацию',
        'Choose an organisation',
      ]);
  String get shaxsiyIntro => _p(const [
        "Toshkent viloyati hokimi va hokim o'rinbosarlari tomonidan Xalq qabulxonasi binosida jismoniy va yuridik shaxslarni qabul qilish jadvali",
        'График приёма физических и юридических лиц хокимом Ташкентской области и заместителями хокима в здании Народной приёмной',
        "Schedule of reception of individuals and legal entities by the governor and deputy governors at the People's Reception building",
      ]);
  String get shaxsiyNote => _p(const [
        "Qabullar har haftaning belgilangan kuni va vaqtida o'tkaziladi. Murojaat uchun telefonlar: (71) 230-24-30, (71) 230-24-31.",
        'Приёмы проводятся каждую неделю в установленные день и время. Телефоны для обращений: (71) 230-24-30, (71) 230-24-31.',
        'Receptions are held weekly on the designated day and time. Phones for appeals: (71) 230-24-30, (71) 230-24-31.',
      ]);
  String get shaxsiyQabulTitle => _p(const [
        'Shaxsiy qabul (rahbariyat)',
        'Личный приём (руководство)',
        'In-person reception (leadership)',
      ]);
  String get sayyorQabulTitle => _p(const ['Sayyor qabul', 'Выездной приём', 'Mobile reception']);
  String get visitsCount => _p(const ['ta chiqish', 'выездов', 'visits']);
  String get workHoursTitle => _p(const ['Ish vaqti', 'Часы работы', 'Working hours']);
  String get receptionTitle => _p(const ['Qabul jadvali', 'График приёма', 'Reception schedule']);
  String get colPosition => _p(const ['Lavozim', 'Должность', 'Position']);
  String get colDay => _p(const ['Kun', 'День', 'Day']);
  String get colTime => _p(const ['Vaqt', 'Время', 'Time']);

  // ── Bo'limlar ───────────────────────────────────────────────────
  String get colName => _p(const ["Bo'lim", 'Отдел', 'Department']);
  String get colResp => _p(const ["Mas'ul", 'Ответственный', 'Responsible']);
  String get colRoom => _p(const ['Xona', 'Кабинет', 'Room']);
  String get colPhone => _p(const ['Telefon', 'Телефон', 'Phone']);

  // ── Contact ─────────────────────────────────────────────────────
  String get addressLabel => _p(const ['Manzil', 'Адрес', 'Address']);
  String get phoneLabel2 => _p(const ['Telefon', 'Телефон', 'Phone']);
  String get trustPhoneLabel => _p(const ['Ishonch telefoni', 'Телефон доверия', 'Trust line']);
  String get emailLabel => _p(const ['Elektron pochta', 'Эл. почта', 'Email']);
  String get workHoursLabel => _p(const ['Ish vaqti', 'Часы работы', 'Working hours']);

  // ── AI chat ─────────────────────────────────────────────────────
  String get aiTitle => _p(const ['AI maslahatchi', 'AI консультант', 'AI assistant']);
  String get aiGreeting => _p(const [
        "Assalomu alaykum! Men Xalq qabulxonasi yordamchisiman. Savolingizni yozing yoki quyidagilardan tanlang.",
        'Здравствуйте! Я помощник Народной приёмной. Напишите вопрос или выберите ниже.',
        "Hello! I'm the Public Reception assistant. Type your question or pick one below.",
      ]);
  String get aiInputHint => _p(const ['Savolingizni yozing…', 'Введите вопрос…', 'Type your question…']);
  String get aiThinking => _p(const ["O'ylayapti…", 'Думает…', 'Thinking…']);
  String get aiSuggestions => _p(const ['Tayyor savollar', 'Готовые вопросы', 'Suggested questions']);
  String get aiTapToSpeak => _p(const ['Gapirish uchun sharni bosing', 'Нажмите на сферу, чтобы говорить', 'Tap the orb to speak']);
  String get aiTapToStop => _p(const ['Tugatish uchun bosing', 'Нажмите, чтобы завершить', 'Tap to stop']);
  // ⚠️ Oqim sof ovozli — matn kiritish yo'q, shuning uchun «yozing» taklifi
  // ham olib tashlandi.
  String get aiOrbIntro => _p(const [
        'Savolingizni ovoz bilan bering — murojaat, ariza, navbat va davlat xizmatlari bo\'yicha yordam beraman',
        'Задайте вопрос голосом — помогу по обращениям, заявлениям, очереди и госуслугам',
        'Ask by voice — I help with appeals, applications, queue and public services',
      ]);
  String get aiOffline => _p(const [
        "Kechirasiz, bu savolga aniq javobim yo'q. Iltimos, boshqacha so'rang yoki ishonch telefoni 1000 ga qo'ng'iroq qiling.",
        'Извините, у меня нет точного ответа. Переформулируйте вопрос или позвоните на 1000.',
        "Sorry, I don't have a precise answer. Try rephrasing or call the trust line 1000.",
      ]);

  // ── Ovozli suhbat (Gemini Live) ─────────────────────────────────
  String get voiceTitle => _p(const ['Ovozli suhbat', 'Голосовой разговор', 'Voice chat']);
  String get voiceStart => _p(const ['Gapirish', 'Говорить', 'Talk']);
  String get voiceConnecting => _p(const ['Ulanmoqda…', 'Подключение…', 'Connecting…']);
  String get voiceListening => _p(const ['Eshityapman…', 'Слушаю…', 'Listening…']);
  String get voiceSpeaking => _p(const ['Javob beryapti…', 'Отвечает…', 'Speaking…']);
  String get voiceEnded => _p(const ['Suhbat tugadi', 'Разговор завершён', 'Call ended']);
  String get voiceEnd => _p(const ['Suhbatni tugatish', 'Завершить разговор', 'End call']);
  String get voiceError => _p(const ['Xatolik', 'Ошибка', 'Error']);
  String get voiceRetry => _p(const ['Qayta urinish', 'Повторить', 'Retry']);
  String get voiceHint => _p(const [
        "Shunchaki gapiring — men eshitib turibman. Gapingizni tugatganingizda o'zim javob beraman.",
        'Просто говорите — я слушаю. Отвечу, как только вы закончите.',
        "Just speak — I'm listening. I'll answer when you finish.",
      ]);
  String get voiceTextModeHint => _p(const [
        "Server hozir matn rejimida (TEXT). Gemini o'z ovozida gapirishi uchun serverda AUDIO rejimi yoqilishi kerak.",
        'Сервер в текстовом режиме (TEXT). Для голоса Gemini нужно включить режим AUDIO на сервере.',
        'The server is in TEXT mode. Enable AUDIO mode on the server for Gemini’s own voice.',
      ]);
  String get voiceMicDenied => _p(const [
        'Mikrofonga ruxsat berilmadi. Sozlamalardan ruxsat bering.',
        'Доступ к микрофону запрещён. Разрешите его в настройках.',
        'Microphone permission denied. Allow it in settings.',
      ]);
  String get voiceUnavailable => _p(const [
        "Ovozli suhbat hozircha mavjud emas. Iltimos, matnli suhbatdan foydalaning.",
        'Голосовой разговор сейчас недоступен. Пожалуйста, используйте текстовый чат.',
        'Voice chat is currently unavailable. Please use the text chat.',
      ]);
  String get voiceAuthError => _p(const [
        "Ovoz sessiyasi ochilmadi (token yaroqsiz). Birozdan so'ng qayta urining.",
        'Не удалось открыть голосовую сессию (недействительный токен). Повторите позже.',
        'Could not open the voice session (invalid token). Try again shortly.',
      ]);

  // ── Navbat olish (get ticket) ───────────────────────────────────
  String get getTitle => _p(const ['Onlayn navbat olish', 'Онлайн запись', 'Get a ticket online']);
  String get getSubtitle => _p(const [
        "Yo'nalishni tanlang va navbat raqamini oling",
        'Выберите направление и получите талон',
        'Choose a direction and get your ticket',
      ]);
  // ── Parol (ilova qulfi — lokal) ─────────────────────────────────
  String get passwordTooShort => _p(const [
        'Parol kamida 6 ta belgidan iborat bo\'lsin',
        'Пароль должен содержать минимум 6 символов',
        'The password must be at least 6 characters',
      ]);
  String get passwordWrong => _p(const ['Parol noto\'g\'ri', 'Неверный пароль', 'Incorrect password']);
  String get passwordRepeat => _p(const ['Parolni takrorlang', 'Повторите пароль', 'Repeat password']);
  String get passwordMismatch => _p(const [
        'Parollar mos kelmadi',
        'Пароли не совпадают',
        'The passwords do not match',
      ]);
  String get passwordCurrent => _p(const ['Joriy parol', 'Текущий пароль', 'Current password']);
  String get passwordNew => _p(const ['Yangi parol', 'Новый пароль', 'New password']);
  String get passwordChanged => _p(const ['Parol o\'zgartirildi', 'Пароль изменён', 'Password changed']);
  String get passwordHintLocal => _p(const [
        'Parol bilan istalgan qurilmadan hisobingizga kirasiz',
        'С паролем вы войдёте в аккаунт с любого устройства',
        'With this password you can sign in from any device',
      ]);

  // ── Profil ──────────────────────────────────────────────────────
  String get profileTitle => _p(const ['Profil', 'Профиль', 'Profile']);
  String get profileSubtitle => _p(const [
        'Shaxsiy ma\'lumotlar, hudud va parol',
        'Личные данные, регион и пароль',
        'Personal details, region and password',
      ]);
  String get profilePhoto => _p(const ['Profil rasmi', 'Фото профиля', 'Profile photo']);
  String get profilePhotoRemove => _p(const ['Rasmni olib tashlash', 'Удалить фото', 'Remove photo']);
  String get profileSaved => _p(const ['Saqlandi', 'Сохранено', 'Saved']);
  String get changePassword => _p(const ['Parolni o\'zgartirish', 'Изменить пароль', 'Change password']);
  String get save => _p(const ['Saqlash', 'Сохранить', 'Save']);
  String get saved => _p(const ['Saqlandi', 'Сохранено', 'Saved']);
  String get connectionSlow => _p(const [
        'Internet sekin — biroz kuting va qayta urining',
        'Медленный интернет — подождите и повторите',
        'Slow connection — please wait and try again',
      ]);

  // ── Fayl biriktirish ────────────────────────────────────────────
  String get attachCamera => _p(const ['Kameradan olish', 'Снять камерой', 'Take a photo']);
  String get attachGallery => _p(const ['Galereyadan tanlash', 'Выбрать из галереи', 'Choose from gallery']);
  String get fileTooLarge => _p(const [
        'Fayl hajmi 10 MB dan oshmasin',
        'Размер файла не должен превышать 10 МБ',
        'The file must not exceed 10 MB',
      ]);
  String get fileFailed => _p(const [
        'Faylni tanlab bo\'lmadi',
        'Не удалось выбрать файл',
        'Could not select the file',
      ]);

  // ── Xatolar (fuqaroga tushunarli) ───────────────────────────────
  String get titleTooShort => _p(const [
        'Sarlavha kamida 3 ta belgidan iborat bo\'lsin',
        'Заголовок должен содержать минимум 3 символа',
        'The title must be at least 3 characters',
      ]);
  String get bodyTooShort => _p(const [
        'Murojaat matni kamida 5 ta belgidan iborat bo\'lsin',
        'Текст обращения должен содержать минимум 5 символов',
        'The appeal text must be at least 5 characters',
      ]);
  String get validationFailed => _p(const [
        'Ma\'lumotlar to\'liq yoki to\'g\'ri emas — tekshirib qayta yuboring',
        'Данные неполные или некорректны — проверьте и отправьте снова',
        'The data is incomplete or invalid — check it and try again',
      ]);
  String get serverError => _p(const [
        'Serverda xatolik yuz berdi. Birozdan so\'ng qayta urinib ko\'ring',
        'Произошла ошибка на сервере. Повторите попытку позже',
        'A server error occurred. Please try again later',
      ]);
  String get sessionExpired => _p(const [
        'Sessiya muddati tugadi — qaytadan kiring',
        'Сессия истекла — войдите заново',
        'Your session has expired — please sign in again',
      ]);

  // ── Ariza (online murojaat) ─────────────────────────────────────
  String get arizaTargetLabel => _p(const ['Kimga murojaat', 'Кому обращение', 'Addressed to']);

  /// `reception_target` qiymatining o'qiladigan nomi.
  String receptionTargetName(String? target) => switch (target) {
        'prezident' => _p(const [
            'Prezident Xalq qabulxonasi',
            'Народная приёмная Президента',
            'Presidential People\'s Reception',
          ]),
        'hokim' => _p(const ['Hokim qabuli', 'Приём хокима', 'Governor\'s reception']),
        _ => '',
      };

  /// Murojaatga biriktirilgan fayllar (faqat ko'rish).
  String get attachedFilesLabel => _p(const [
        'Biriktirilgan fayllar',
        'Прикреплённые файлы',
        'Attached files',
      ]);
  String get arizaTargetTitle => _p(const ['Kimga murojaat qilasiz?', 'Кому вы обращаетесь?', 'Who are you addressing?']);
  String get arizaTargetHint => _p(const [
        'Hokim yoki Prezident Xalq qabulxonasi',
        'Хоким или Народная приёмная Президента',
        'The governor or the Presidential Public Reception',
      ]);
  /// Ariza formasi tepasidagi eslatma sarlavhasi — fuqaro qabul manzilini
  /// tanlamaydi, shuning uchun murojaat qayerga ketishi shu yerda aytiladi.
  String get arizaGoesToHokim => _p(const [
        'Sizning arizangiz hokim qabuliga boradi',
        'Ваше обращение направляется на приём хокима',
        "Your application goes to the governor's reception",
      ]);

  String get arizaRoutingNote => _p(const [
        'Murojaatingiz ro\'yxatdan o\'tishda tanlangan yashash tumaningizga — mas\'ul xodimga yuboriladi',
        'Ваше обращение будет направлено в район проживания, указанный при регистрации, — ответственному сотруднику',
        'Your appeal is routed to the district you selected at registration — to the responsible officer',
      ]);

  String get queueBoardEmpty => _p(const [
        'Hozircha navbatda hech kim yo\'q',
        'Сейчас в очереди никого нет',
        'No one is in the queue right now',
      ]);
  String get selectReceptionPoint => _p(const ['Kim qabuliga kirasiz?', 'К кому на приём?', 'Whose reception?']);
  String get selectReceptionHint => _p(const [
        'Avval qaysi qabulxonaga murojaat qilishingizni tanlang',
        'Сначала выберите, в какую приёмную вы обращаетесь',
        'First choose which reception you are applying to',
      ]);
  String get selectDirection => _p(const ["Yo'nalishni tanlang", 'Выберите направление', 'Select a direction']);
  String get selectIssue => _p(const ['Masalangizni tanlang', 'Выберите ваш вопрос', 'Select your issue']);
  String get otherIssue => _p(const ["Boshqa masala (ro'yxatda yo'q)", 'Другой вопрос (нет в списке)', 'Other issue (not listed)']);
  String get change => _p(const ["O'zgartirish", 'Изменить', 'Change']);
  String get getTicketBtn => _p(const ['Navbat olish', 'Получить талон', 'Get ticket']);
  // Navbat olish — tanlov maydonlari (qisqa yorliqlar)
  String get receptionLabel => _p(const ['Qabul manzili', 'Место приёма', 'Reception point']);
  String get directionLabel => _p(const ["Yo'nalish", 'Направление', 'Direction']);
  String get issueLabel => _p(const ['Masala', 'Вопрос', 'Issue']);
  String get queueFlowHint => _p(const [
        'Uch qadamni to\'ldiring — talon darhol beriladi',
        'Заполните три шага — талон выдаётся сразу',
        'Complete three steps — the ticket is issued instantly',
      ]);
  // ── Hokim qabuli — navbat oynasi (shaxsiy qabul jadvalidan) ─────
  /// Sarlavha: navbat faqat belgilangan kun va soatda beriladi.
  String get queueWindowTitle => _p(const [
        'Hokim qabuliga navbat belgilangan vaqtda beriladi',
        'Талон на приём хокима выдаётся в установленное время',
        "Governor's reception tickets are issued at the scheduled time",
      ]);

  /// Jadvalning o'zi — kun va soat serverdagi shaxsiy qabul jadvalidan olinadi.
  String queueWindowSchedule(String day, String time) => _p([
        'Qabul vaqti: $day, $time',
        'Время приёма: $day, $time',
        'Reception time: $day, $time',
      ]);

  /// Hozir yopiq — keyingi qabul qachonligini aytadi.
  String queueWindowClosed(String when) => _p([
        'Hozir navbat olish mumkin emas. Keyingi qabul: $when',
        'Сейчас получить талон нельзя. Следующий приём: $when',
        'Tickets are closed right now. Next reception: $when',
      ]);

  /// Ochiq — fuqaro navbat olishi mumkin.
  String get queueWindowOpen => _p(const [
        'Qabul hozir ochiq — navbat olishingiz mumkin',
        'Приём сейчас открыт — вы можете получить талон',
        'The reception is open now — you can get a ticket',
      ]);

  /// «Chorshanba, 10:00» ko'rinishidagi qisqa sana (keyingi qabul uchun).
  String weekdayName(int weekday) => switch (weekday) {
        DateTime.monday => _p(const ['dushanba', 'понедельник', 'Monday']),
        DateTime.tuesday => _p(const ['seshanba', 'вторник', 'Tuesday']),
        DateTime.wednesday => _p(const ['chorshanba', 'среда', 'Wednesday']),
        DateTime.thursday => _p(const ['payshanba', 'четверг', 'Thursday']),
        DateTime.friday => _p(const ['juma', 'пятница', 'Friday']),
        DateTime.saturday => _p(const ['shanba', 'суббота', 'Saturday']),
        _ => _p(const ['yakshanba', 'воскресенье', 'Sunday']),
      };

  String get yourTicket => _p(const ['Sizning taloningiz', 'Ваш талон', 'Your ticket']);
  String get ticketNumber => _p(const ['Navbat raqami', 'Номер талона', 'Ticket number']);
  String get direction => _p(const ["Yo'nalish", 'Направление', 'Direction']);
  String get peopleAhead => _p(const ['Oldingizda', 'Перед вами', 'People ahead']);
  String get people => _p(const ['kishi', 'чел.', 'people']);
  String get estimatedTime => _p(const ['Taxminiy vaqt', 'Примерное время', 'Estimated time']);
  String get room => _p(const ['Xona', 'Кабинет', 'Room']);
  String get responsible => _p(const ["Mas'ul", 'Ответственный', 'Responsible']);
  String get newTicket => _p(const ['Yangi navbat olish', 'Взять новый талон', 'Get a new ticket']);
  String get ticketSaved => _p(const [
        'Talon saqlandi. "Navbat holati" bo\'limida kuzatib boring.',
        'Талон сохранён. Следите в разделе «Статус очереди».',
        'Ticket saved. Track it in "Queue status".',
      ]);
  String get trackTicket => _p(const ['Holatni kuzatish', 'Отслеживать', 'Track status']);

  // ── Navbat holati (queue status) ────────────────────────────────
  String get statusTitle => _p(const ['Navbat holati', 'Статус очереди', 'Queue status']);
  String get statusSubtitle => _p(const [
        'Navbatingizni jonli kuzatib boring',
        'Следите за своей очередью в реальном времени',
        'Track your queue live',
      ]);
  String get yourNumber => _p(const ['Navbat raqamingiz', 'Ваш номер', 'Your number']);
  String get noActiveTicket => _p(const [
        "Faol taloningiz yo'q",
        'Нет активного талона',
        'No active ticket',
      ]);
  String get noActiveTicketHint => _p(const [
        '"Navbat olish" bo\'limidan navbat raqami oling',
        'Возьмите талон в разделе «Взять талон»',
        'Get a ticket from the "Get ticket" section',
      ]);
  String get goGetTicket => _p(const ['Navbat olish', 'Взять талон', 'Get ticket']);
  String get statusWaiting => _p(const ['Navbatda kutilmoqda', 'Ожидает в очереди', 'Waiting in queue']);
  String get statusServing => _p(const ['Hozir qabulda', 'Идёт приём', 'Being served']);
  String get statusDone => _p(const ['Qabul tugadi', 'Приём завершён', 'Completed']);
  String get statusCalling => _p(const ['Sizni chaqirishmoqda!', 'Вас вызывают!', 'You are being called!']);
  String get statusCheckedIn => _p(const ['Ro\'yxatdan o\'tdi', 'Зарегистрирован', 'Checked in']);
  String get statusCancelled => _p(const ['Bekor qilindi', 'Отменён', 'Cancelled']);
  String get statusSkipped => _p(const ['O\'tkazib yuborildi', 'Пропущен', 'Skipped']);
  String get remainingQueues => _p(const ['Boshqa navbatlar', 'Другие очереди', 'Other queues']);
  String get liveNow => _p(const ['Jonli', 'В эфире', 'Live']);
  String get pleaseWait => _p(const [
        'Iltimos, chaqirilishini kuting',
        'Пожалуйста, ожидайте вызова',
        'Please wait to be called',
      ]);
  String get goToRoom => _p(const ['xonaga marhamat', 'пройдите в кабинет', 'please go to room']);
  String get qrHint => _p(const [
        'Bu QR kodni zaldagi skanerga ko\'rsating',
        'Покажите этот QR-код сканеру в зале',
        'Show this QR code to the scanner in the hall',
      ]);
  String get waitMinutes => _p(const ['daqiqa', 'мин', 'min']);
  String get offlineDemo => _p(const [
        'Demo rejimi (server bilan aloqa yo\'q)',
        'Демо-режим (нет связи с сервером)',
        'Demo mode (no server connection)',
      ]);

  // ── Dashboard ───────────────────────────────────────────────────
  String get hello => _p(const ['Assalomu alaykum', 'Здравствуйте', 'Hello']);
  String get citizen => _p(const ['Fuqaro', 'Гражданин', 'Citizen']);
  String get activeTicketTitle => _p(const ['Faol taloningiz', 'Ваш активный талон', 'Your active ticket']);
  String get viewStatusBtn => _p(const ['Holatni ko\'rish', 'Смотреть статус', 'View status']);
  String get noActiveShort => _p(const ['Faol talon yo\'q', 'Нет активного талона', 'No active ticket']);

  // ── AI qo'shimcha ───────────────────────────────────────────────
  String get aiSources => _p(const ['Manbalar', 'Источники', 'Sources']);
  String get aiRouteBtn => _p(const ['Ariza yuborish', 'Отправить заявление', 'Submit an appeal']);
  String get aiRouteHint => _p(const [
        'Bu masala mas\'ul xodimga yo\'naltiriladi',
        'Этот вопрос будет направлен ответственному',
        'This matter will be routed to a responsible officer',
      ]);
  String get aiDisclaimer => _p(const [
        'Bu — umumiy maslahat, rasmiy qaror emas',
        'Это — общая консультация, не официальное решение',
        'This is general advice, not an official decision',
      ]);

  // ── Murojaatlarim ───────────────────────────────────────────────
  String get murojaatTitle => _p(const ['Murojaatlarim', 'Мои обращения', 'My appeals']);
  String get murojaatSubtitle => _p(const [
        'Barcha murojaatlaringiz va ularning holati',
        'Все ваши обращения и их статус',
        'All your appeals and their status',
      ]);
  String get noMurojaat => _p(const ['Hali murojaat yo\'q', 'Обращений пока нет', 'No appeals yet']);

  // TZ §4.2 — 12 status
  String get mStNew => _p(const ['Yangi', 'Новое', 'New']);
  String get mStUnassigned => _p(const ['Biriktirilmagan', 'Не назначено', 'Unassigned']);
  String get mStAssigned => _p(const ['Biriktirildi', 'Назначено', 'Assigned']);
  String get mStInReview => _p(const ['Ko\'rib chiqilmoqda', 'На рассмотрении', 'In review']);
  String get mStInProgress => _p(const ['Jarayonda', 'В процессе', 'In progress']);
  String get mStPendingInfo => _p(const ['Ma\'lumot kutilmoqda', 'Ожидает информации', 'Awaiting info']);
  String get mStForwarded => _p(const ['Yo\'naltirildi', 'Перенаправлено', 'Forwarded']);
  String get mStCompleted => _p(const ['Tasdiq kutilmoqda', 'Ожидает подтверждения', 'Awaiting confirmation']);
  String get mStClosed => _p(const ['Yopildi', 'Закрыто', 'Closed']);
  String get mStReopened => _p(const ['Qayta ochildi', 'Возобновлено', 'Reopened']);
  String get mStRejected => _p(const ['Rad etildi', 'Отклонено', 'Rejected']);
  String get mStCancelled => _p(const ['Bekor qilindi', 'Отменено', 'Cancelled']);

  // Ariza yo'li (stepper) — 3 bosqichli soddalashtirilgan ko'rinish:
  // Jarayon · Biriktirilgan · Yakunlagan.
  String get responsibleOrg => _p(const ['Mas\'ul tashkilot', 'Ответственная организация', 'Responsible organization']);

  /// Banner ostidagi holat tushuntirishi — fuqaroga nima bo'layotgani aniq.
  String get bannerInProgress => _p(const [
        'Sizning murojaatingiz tegishli tashkilotga yo\'naltirilishi uchun ko\'rib chiqilmoqda',
        'Ваше обращение рассматривается для направления в соответствующую организацию',
        'Your application is being reviewed to be forwarded to the relevant organization',
      ]);
  String get bannerAssigned => _p(const [
        'Murojaatingiz mas\'ul tashkilotga biriktirildi va ko\'rib chiqilmoqda',
        'Ваше обращение прикреплено к ответственной организации и рассматривается',
        'Your application has been assigned to the responsible organization',
      ]);
  String get bannerDone => _p(const [
        'Murojaatingiz ko\'rib chiqildi',
        'Ваше обращение рассмотрено',
        'Your application has been reviewed',
      ]);
  String get pathTitle => _p(const ['Ariza yo\'li', 'Ход обращения', 'Application progress']);
  String get pathStep1 => _p(const ['Jarayon', 'В процессе', 'In progress']);
  String get pathStep2 => _p(const ['Biriktirilgan', 'Прикреплено', 'Assigned']);
  String get pathStep3 => _p(const ['Yakunlagan', 'Завершено', 'Completed']);

  // Ustuvorlik

  // Filtr + belgilar
  String get filterAll => _p(const ['Hammasi', 'Все', 'All']);
  String get filterActive => _p(const ['Faol', 'Активные', 'Active']);
  String get filterClosed => _p(const ['Yopilgan', 'Закрытые', 'Closed']);
  String get overdue => _p(const ['Muddati o\'tgan', 'Просрочено', 'Overdue']);

  // Tafsilot
  String get historyLabel => _p(const ['Holat tarixi', 'История статуса', 'Status history']);
  String get responseLabel => _p(const ['Mas\'ul javobi', 'Ответ ответственного', 'Officer\'s response']);
  String get deadlineLabel => _p(const ['Muddat', 'Срок', 'Deadline']);
  String get submittedLabel => _p(const ['Yuborildi', 'Отправлено', 'Submitted']);

  // Bekor qilish (TZ §5.1)
  String get cancelAppeal => _p(const ['Murojaatni bekor qilish', 'Отменить обращение', 'Cancel appeal']);
  String get cancelConfirmTitle => _p(const ['Murojaatni bekor qilasizmi?', 'Отменить обращение?', 'Cancel this appeal?']);
  String get cancelReasonLabel => _p(const ['Bekor qilish sababi', 'Причина отмены', 'Reason for cancellation']);
  String get cancelDone => _p(const [
        'Murojaat bekor qilindi.',
        'Обращение отменено.',
        'The appeal was cancelled.',
      ]);


  // Natijani tasdiqlash / rad (TZ §5.2)
  String get confirmQuestion => _p(const [
        'Masalangiz hal qilindimi?',
        'Ваш вопрос решён?',
        'Was your issue resolved?',
      ]);
  String get confirmDone => _p(const ['Hal etildi', 'Решено', 'Resolved']);
  String get confirmNotDone => _p(const ['Hal etilmadi', 'Не решено', 'Not resolved']);
  String get confirmHint => _p(const [
        '«Ha» — xizmatni baholaysiz · «Yo\'q» — sababini yozasiz',
        '«Да» — оцените услугу · «Нет» — укажите причину',
        '"Yes" — rate the service · "No" — state the reason',
      ]);

  /// `resolution_reason` bo'yicha «hal etildimi» oynasi tepasidagi kontekst.
  String get resolCompleted => _p(const [
        'Tashkilot javob berdi',
        'Организация ответила',
        'The organization responded',
      ]);
  String get resolDeadline => _p(const [
        'Belgilangan muddat tugadi',
        'Установленный срок истёк',
        'The deadline has passed',
      ]);

  /// Kioskda olingan navbat taloni.
  String get ticketLabel => _p(const ['Navbat taloni', 'Талон очереди', 'Queue ticket']);
  String get rateTitle => _p(const ['Xizmatni baholang', 'Оцените услугу', 'Rate the service']);
  String get rateCommentHint => _p(const ['Izoh (ixtiyoriy)', 'Комментарий (необязательно)', 'Comment (optional)']);
  String get rejectReasonHint => _p(const [
        'Nega hal etilmadi? (majburiy)',
        'Почему не решено? (обязательно)',
        'Why was it not resolved? (required)',
      ]);
  String get reopenLimitReached => _p(const [
        'Qayta ochish limiti (2) tugadi — tuman rahbariga eskalatsiya qilinadi.',
        'Лимит возобновления (2) исчерпан — эскалация районному руководителю.',
        'Reopen limit (2) reached — escalated to the district head.',
      ]);
  String get notDoneSent => _p(const [
        '"Hal etilmadi" belgilandi — murojaat qayta ochildi.',
        'Отмечено «Не решено» — обращение возобновлено.',
        'Marked "Not resolved" — the appeal was reopened.',
      ]);
  String get doneThanks => _p(const [
        'Rahmat! Murojaat yopildi.',
        'Спасибо! Обращение закрыто.',
        'Thank you! The appeal is closed.',
      ]);

  // ── Ariza ───────────────────────────────────────────────────────
  String get arizaTitle => _p(const ['Ariza yuborish', 'Отправить заявление', 'Submit an appeal']);
  String get arizaSubtitle => _p(const [
        'Ma\'lumotlaringizni to\'ldiring — mas\'ul xodim ko\'radi',
        'Заполните данные — их увидит ответственный',
        'Fill in your details — a responsible officer will review it',
      ]);
  String get firstName => _p(const ['Ism', 'Имя', 'First name']);
  String get lastName => _p(const ['Familiya', 'Фамилия', 'Last name']);
  String get queueNumberOptional => _p(const ['Navbat raqami (ixtiyoriy)', 'Номер талона (необязательно)', 'Ticket number (optional)']);
  String get problemLabel => _p(const ['Muammo / savolingiz', 'Проблема / вопрос', 'Your issue / question']);
  String get submitBtn => _p(const ['Yuborish', 'Отправить', 'Submit']);
  String get fillRequired => _p(const ['Ism va familiyani to\'ldiring', 'Заполните имя и фамилию', 'Fill in first and last name']);
  String get arizaSuccess => _p(const [
        'Arizangiz qabul qilindi. Navbatingizda mas\'ul ko\'radi.',
        'Ваше заявление принято. Ответственный сотрудник рассмотрит его в порядке очереди.',
        'Your appeal was received. The officer will see it at your turn.',
      ]);
  String get drawerAriza => _p(const ['Ariza yuborish', 'Отправить заявление', 'Submit an appeal']);

  // ── Ariza — TZ §10 oqimi ────────────────────────────────────────
  String get selectCategory => _p(const ['Kategoriyani tanlang', 'Выберите категорию', 'Select a category']);
  String get regionLabel => _p(const ['Viloyat', 'Область', 'Region']);
  String get districtLabel => _p(const ['Tuman / shahar', 'Район / город', 'District / city']);
  String get mahallaLabel => _p(const ['Mahalla (MFY)', 'Махалля (СГ)', 'Neighborhood']);
  String get selectHint => _p(const ['Tanlang', 'Выберите', 'Select']);

  /// `StepCard` da hali tanlanmagan qiymat o'rnida turadi (o'ng chetdagi
  /// «Tanlang» beji esa `selectHint` dan olinadi).
  String get notSelected => _p(const ['Tanlanmagan', 'Не выбрано', 'Not selected']);

  /// Bo'lim sarlavhasidagi «1 / 2 **to'ldirilgan**» hisobi.
  String get filledSuffix => _p(const ["to'ldirilgan", 'заполнено', 'filled']);
  String get subjectLabel => _p(const ['Mavzu', 'Тема', 'Subject']);
  String get subjectHint => _p(const ['Qisqa sarlavha', 'Краткий заголовок', 'Short title']);
  String get detailsLabel => _p(const ['Murojaat matni', 'Текст обращения', 'Appeal text']);
  String get detailsHint => _p(const ['Muammoni batafsil yozing…', 'Опишите проблему подробно…', 'Describe the issue in detail…']);
  String get attachLabel => _p(const ['Fayl biriktirish', 'Прикрепить файл', 'Attach file']);
  String get attachAdd => _p(const ['Fayl qo\'shish', 'Добавить файл', 'Add file']);
  String get attachDemo => _p(const ['(demo — backend keyin ulanadi)', '(демо — бэкенд позже)', '(demo — backend later)']);
  String get fillAllRequired => _p(const ['Majburiy maydonlarni to\'ldiring', 'Заполните обязательные поля', 'Fill in the required fields']);
  String get yourAppealNumber => _p(const ['Murojaat raqamingiz', 'Номер вашего обращения', 'Your appeal number']);
  String get receiptHint => _p(const [
        'Bu raqam orqali holatni kuzatishingiz mumkin',
        'По этому номеру вы можете отслеживать статус',
        'You can track the status by this number',
      ]);

  // ── Holat tekshirish (TZ §10 — raqam orqali, ro'yxatsiz) ────────
  String get statusCheckTitle => _p(const ['Holat tekshirish', 'Проверка статуса', 'Check status']);
  String get statusCheckSubtitle => _p(const [
        'Murojaat raqami orqali (ro\'yxatdan o\'tmasdan)',
        'По номеру обращения (без регистрации)',
        'By appeal number (no registration)',
      ]);
  String get statusCheckHint => _p(const ['XQ-2026-000000', 'XQ-2026-000000', 'XQ-2026-000000']);
  String get statusCheckBtn => _p(const ['Tekshirish', 'Проверить', 'Check']);
  String get statusCheckNotFound => _p(const [
        'Bunday raqamli murojaat topilmadi',
        'Обращение с таким номером не найдено',
        'No appeal found with this number',
      ]);
  String get statusCheckInvalid => _p(const [
        'Raqamni to\'g\'ri kiriting (XQ-2026-…)',
        'Введите номер правильно (XQ-2026-…)',
        'Enter a valid number (XQ-2026-…)',
      ]);
  String get drawerStatusCheck => _p(const ['Holat tekshirish', 'Проверка статуса', 'Check status']);

  // ── Deadline sanog'i (ADR-018 — SLA daqiqalarda) ─────────────────
  String get deadlineTitle => _p(const ['Muddatgacha qoldi', 'До срока осталось', 'Time remaining']);
  String get overdueTitle => _p(const ['Muddati o\'tgan', 'Срок истёк', 'Overdue']);
  String get timeLeftLabel => _p(const ['Qoldi', 'Осталось', 'Left']);
  String get overdueBy => _p(const ['Kechikdi', 'Просрочено', 'Overdue by']);
  String get unitDay => _p(const ['kun', 'дн', 'd']);
  String get unitHour => _p(const ['soat', 'ч', 'h']);
  String get unitMin => _p(const ['daq', 'мин', 'm']);
  String get unitSec => _p(const ['son', 'сек', 's']);

  // ── Dedup / "+1 tasdiq" (ADR-018) ────────────────────────────────
  String get dupTitle => _p(const [
        'Shu muammo allaqachon yuborilgan',
        'Эта проблема уже отправлена',
        'This issue was already reported',
      ]);
  String get dupBody => _p(const [
        'Sizning mahallangizda shu turdagi ochiq murojaat bor. Yangi murojaat yaratish o\'rniga uni tasdiqlashingiz mumkin — bu murojaat ustuvorligini oshiradi.',
        'В вашей махалле есть открытое обращение того же типа. Вместо нового обращения вы можете подтвердить его — это повысит приоритет.',
        'There is an open appeal of the same type in your mahalla. Instead of creating a new one, you can confirm it — this raises its priority.',
      ]);
  String get dupConfirmBtn => _p(const ['+1 Tasdiqlayman', '+1 Подтверждаю', '+1 Confirm']);
  String get dupCreateAnyway => _p(const [
        'Baribir yangi yuborish',
        'Всё равно отправить новое',
        'Submit new anyway',
      ]);
  String get dupConfirmed => _p(const [
        'Tasdiqingiz qabul qilindi',
        'Ваше подтверждение принято',
        'Your confirmation was accepted',
      ]);
  String get dupAlready => _p(const [
        'Siz bu murojaatni allaqachon tasdiqlagansiz',
        'Вы уже подтвердили это обращение',
        'You have already confirmed this appeal',
      ]);
  String get confirmationsLabel => _p(const ['Tasdiqlar', 'Подтверждения', 'Confirmations']);

  // ── Auth xatolari (passport seriya, 2026-07-30) ──────────────────
  String get networkError => _p(const [
        'Tarmoq xatosi. Qayta urinib ko\'ring.',
        'Ошибка сети. Попробуйте ещё раз.',
        'Network error. Please try again.',
      ]);
  String get rateLimited => _p(const [
        'Juda ko\'p urinish. Biroz kutib qayta urining.',
        'Слишком много попыток. Подождите немного.',
        'Too many attempts. Please wait a moment.',
      ]);
  String get notRegistered => _p(const [
        'Bu passport seriyasi ro\'yxatdan o\'tmagan. Avval ro\'yxatdan o\'ting.',
        'Эта серия паспорта не зарегистрирована. Сначала зарегистрируйтесь.',
        'This passport series is not registered. Please register first.',
      ]);
  String get alreadyRegistered => _p(const [
        'Bu passport seriyasi allaqachon ro\'yxatda — tizimga kiring.',
        'Эта серия паспорта уже зарегистрирована — войдите.',
        'This passport series is already registered — please log in.',
      ]);
}
