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
  String get remainingQueues => _p(const ['Boshqa navbatlar', 'Другие очереди', 'Other queues']);
  String get liveNow => _p(const ['Jonli', 'В эфире', 'Live']);
  String get pleaseWait => _p(const [
        'Iltimos, chaqirilishini kuting',
        'Пожалуйста, ожидайте вызова',
        'Please wait to be called',
      ]);
  String get goToRoom => _p(const ['xonaga marhamat', 'пройдите в кабинет', 'please go to room']);
}
