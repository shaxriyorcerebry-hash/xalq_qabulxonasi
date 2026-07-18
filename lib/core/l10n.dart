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
  String get pinflLabel => _p(const ['PINFL (JSHSHIR)', 'ПИНФЛ (ЖШШИР)', 'PINFL']);
  String get pinflHint => _p(const ['14 xonali raqam', '14-значный номер', '14-digit number']);
  String get pinflInvalid => _p(const ['PINFL 14 raqamdan iborat bo\'lishi kerak', 'ПИНФЛ должен содержать 14 цифр', 'PINFL must be 14 digits']);
  String get passwordLabel => _p(const ['Parol', 'Пароль', 'Password']);
  String get passwordHint => _p(const ['••••••••', '••••••••', '••••••••']);
  String get rememberMe => _p(const ['Meni eslab qol', 'Запомнить меня', 'Remember me']);
  String get forgotPassword => _p(const ['Parolni unutdingizmi?', 'Забыли пароль?', 'Forgot password?']);
  String get loginBtn => _p(const ['Kirish', 'Войти', 'Sign in']);
  String get guestBtn => _p(const ['Mehmon sifatida davom etish', 'Продолжить как гость', 'Continue as guest']);
  String get noAccount => _p(const ["Hisobingiz yo'qmi?", 'Нет аккаунта?', "Don't have an account?"]);
  String get register => _p(const ["Ro'yxatdan o'tish", 'Регистрация', 'Register']);

  // ── Bottom navigation ───────────────────────────────────────────
  String get navInfo => _p(const ["Ma'lumot", 'Информация', 'Info']);
  String get navGetQueue => _p(const ['Navbat olish', 'Взять талон', 'Get ticket']);
  String get navQueueStatus => _p(const ['Navbat holati', 'Статус очереди', 'Queue status']);
  String get navAi => _p(const ['AI suhbat', 'AI чат', 'AI chat']);
  String get navHome => _p(const ['Asosiy', 'Главная', 'Home']);
  String get navMurojaat => _p(const ['Murojaatlarim', 'Обращения', 'My appeals']);

  // ── Drawer ──────────────────────────────────────────────────────
  String get menu => _p(const ['Menyu', 'Меню', 'Menu']);
  String get drawerHome => _p(const ['Bosh sahifa', 'Главная', 'Home']);
  String get drawerQabul => _p(const ['Qabul tartibi', 'Порядок приёма', 'Reception procedure']);
  String get drawerJadval => _p(const ['Ish vaqti va jadval', 'Часы работы', 'Schedule']);
  String get drawerBolimlar => _p(const ["Bo'limlar va xodimlar", 'Отделы и сотрудники', 'Departments']);
  String get drawerXizmatlar => _p(const ['Xizmatlar', 'Услуги', 'Services']);
  String get drawerFaq => _p(const ['Ko\'p beriladigan savollar', 'Частые вопросы', 'FAQ']);
  String get drawerContact => _p(const ["Bog'lanish", 'Контакты', 'Contact']);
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

  // ── Jadval ──────────────────────────────────────────────────────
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
  String get aiOffline => _p(const [
        "Kechirasiz, bu savolga aniq javobim yo'q. Iltimos, boshqacha so'rang yoki ishonch telefoni 1000 ga qo'ng'iroq qiling.",
        'Извините, у меня нет точного ответа. Переформулируйте вопрос или позвоните на 1000.',
        "Sorry, I don't have a precise answer. Try rephrasing or call the trust line 1000.",
      ]);

  // ── Navbat olish (get ticket) ───────────────────────────────────
  String get getTitle => _p(const ['Onlayn navbat olish', 'Онлайн запись', 'Get a ticket online']);
  String get getSubtitle => _p(const [
        "Yo'nalishni tanlang va navbat raqamini oling",
        'Выберите направление и получите талон',
        'Choose a direction and get your ticket',
      ]);
  String get selectDirection => _p(const ["Yo'nalishni tanlang", 'Выберите направление', 'Select a direction']);
  String get getTicketBtn => _p(const ['Navbat olish', 'Получить талон', 'Get ticket']);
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
  String get aiRouteBtn => _p(const ['Ariza yuborish', 'Отправить обращение', 'Submit an appeal']);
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
  String get mStatusYangi => _p(const ['Yangi', 'Новое', 'New']);
  String get mStatusJarayonda => _p(const ['Jarayonda', 'В процессе', 'In progress']);
  String get mStatusKutilmoqda => _p(const ['Tasdiq kutilmoqda', 'Ожидает подтверждения', 'Awaiting confirmation']);
  String get mStatusBajarildi => _p(const ['Bajarildi', 'Выполнено', 'Completed']);
  String get mStatusBajarilmadi => _p(const ['Bajarilmadi', 'Не выполнено', 'Not completed']);
  String get isbotLabel => _p(const ['Mas\'ul javobi (isbot)', 'Ответ ответственного', 'Officer\'s response']);
  String get confirmQuestion => _p(const [
        'Masalangiz hal qilindimi?',
        'Ваш вопрос решён?',
        'Was your issue resolved?',
      ]);
  String get confirmDone => _p(const ['Qilindi', 'Решено', 'Resolved']);
  String get confirmNotDone => _p(const ['Qilinmadi', 'Не решено', 'Not resolved']);
  String get deadlineLabel => _p(const ['Muddat', 'Срок', 'Deadline']);
  String get submittedLabel => _p(const ['Yuborildi', 'Отправлено', 'Submitted']);
  String get notDoneSent => _p(const [
        '"Qilinmadi" belgilandi — murojaat administratorga yuborildi',
        'Отмечено «Не решено» — обращение направлено администратору',
        'Marked "Not resolved" — the appeal was sent to an administrator',
      ]);
  String get doneThanks => _p(const [
        'Rahmat! Murojaat yopildi.',
        'Спасибо! Обращение закрыто.',
        'Thank you! The appeal is closed.',
      ]);

  // ── Ariza ───────────────────────────────────────────────────────
  String get arizaTitle => _p(const ['Ariza yuborish', 'Отправить обращение', 'Submit an appeal']);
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
        'Ваше обращение принято. Ответственный увидит его в вашу очередь.',
        'Your appeal was received. The officer will see it at your turn.',
      ]);
  String get drawerAriza => _p(const ['Ariza yuborish', 'Отправить обращение', 'Submit an appeal']);
}
