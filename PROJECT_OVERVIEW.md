# Draftly — обзор проекта

Документ составлен по фактическому коду репозитория (Flutter, `lib/`), без домыслов.
Версия приложения: `8.2.0+16` (`pubspec.yaml:19`).

---

## 1. Краткое описание приложения и стек

Draftly — мобильное приложение (Flutter) для быстрого и «честного» деления футболистов на команды: игроков можно ввести текстом или взять из тир-листа, распределение балансируется по силе (веса тиров) и по количеству игроков, после чего можно вручную править составы, генерировать расписание матчей (туры × поля) и вести счёт с авторами голов, ассистами, турнирной таблицей и статистикой игроков. Всё хранится локально на устройстве, есть импорт/экспорт тир-листов в формате `.tiers` (ZIP + `manifest.json`), две локали (ru/en) и светлая/тёмная темы.

Стек:

- Flutter (Material 3), Dart SDK `^3.9.2`; `flutter_localizations` + ARB (`l10n.yaml`, `lib/l10n/app_en.arb`, `app_ru.arb`).
- Управление состоянием: `flutter_riverpod ^3.3.2` (`NotifierProvider`, `AsyncNotifierProvider`, `FutureProvider`).
- Хранение: `shared_preferences ^2.5.5` (JSON-строки + отдельные ключи настроек). БД/сети нет.
- Файлы и обмен: `file_picker ^11.0.3`, `share_plus ^12.0.2`, `archive ^4.7.1` (ZIP для `.tiers`).
- Прочее: `intl 0.20.2` (даты), `package_info_plus ^9.0.1` (версия в UI).
- Тесты: `flutter_test`, 28 файлов в `test/` (сервисы, парсеры, репозитории, виджет-тесты экранов).

---

## 2. Страницы

Ниже — все экраны (`lib/screens/`). Редактор тира `TierEditor` вынесен в `lib/widgets/tier_editor.dart` и экраном не является.

### 2.1. HomeScreen — `lib/screens/home_screen.dart`

Назначение: точка входа и меню выбора сценария (плюс переключатели языка и темы, версия приложения).

Функционал:

- AppBar `Draftly`; действие 1 — `PopupMenuButton<AppLocalePreference>` (ключ `home_language_button`, иконка `Icons.language`, tooltip «Язык»): «Системный», «Русский», «English»; выбранный отмечен галочкой; по выбору — `appSettingsProvider.notifier.setLocale(...)` с сохранением в prefs.
- AppBar действие 2 — `PopupMenuButton<AppThemePreference>` (ключ `home_theme_button`, иконка `brightness_auto`/`light_mode`/`dark_mode`): «Системный», «Светлая», «Тёмная» → `setTheme(...)` + сохранение.
- Заголовок и подзаголовок (l10n `homeTitle`, `homeSubtitle`).
- Кнопка `FilledButton.tonalIcon` «Сохранённые расписания» (с количеством: `savedSchedulesCount(n)` при загруженных данных) → `SavedSchedulesScreen`.
- Блок «Конструктор» → карточка «Тир-лист» → `TierListsScreen` (обычный режим библиотеки).
- Блок «Режимы» → карточки «Ввести игроков» → `TextModeScreen` и «Команды по тир-листу» → `_openTierMode()`: `TierListsScreen(selecting: true)`, при возврате документа — `TierModeScreen(initialDocument: document)`. При ширине ≥ 600 карточки выводятся в `GridView.count(crossAxisCount: 2)`, иначе списком.
- Внизу — «Draftly vX.Y» из `appVersionProvider` (в `loading`/`error` не показывается).

Данные: читает настройки, количество сохранённых расписаний, версию. Сохраняет только тему/локаль (через провайдер настроек).

### 2.2. TextModeScreen — `lib/screens/text_mode_screen.dart`

Назначение: ручной ввод списка игроков текстом (или из `.txt`) и запуск деления на команды.

Функционал:

- Многострочное поле «Список игроков» (`minLines: 8`, `maxLines: 14`, подсказка про построчный ввод и запятые), на каждый ввод — пересчёт счётчика «Игроков: N» (`TextPlayersParser` режет по `\n`, `\r`, `,`, `;` и тримит).
- Кнопка «Загрузить из файла» (`OutlinedButton.icon`, во время выбора заблокирована и показывает «Загрузка...»): `TextPlayersFileService.pick()` — `FilePicker.pickFiles(custom, ['txt'], withData: true)`, строгое UTF-8-декодирование, снятие BOM, нормализация переводов строк. Ошибки: `FormatException` → «Не удалось прочитать файл.», любая другая → «Не удалось загрузить файл. Выберите текстовый файл UTF-8.» (снекбар).
- Поле «Количество команд» (числовая клавиатура, по умолчанию `2`).
- Кнопка «Разделить» → валидации: нет игроков → «Добавьте хотя бы одного игрока.»; число команд не число/`< 2`/`> числа игроков` → «Число команд должно быть от 2 до N.»; имена-дубликаты без учёта регистра → «Повторяются имена: …»; успех → `ResultScreen(players, teamCount)` (равномерное случайное деление).

Данные: файл читается через сервис, ничего не сохраняет; передаёт `List<Player>` (без id и тиров).

### 2.3. ResultScreen — `lib/screens/result_screen.dart`

Назначение: показ результата деления и ручная правка составов; стартовая точка для составления расписания.

Параметры: `players`, `teamCount`, `weights` (если заданы — `TierSplitter`, иначе `TeamSplitter`), `balancePlayerCount`.

Функционал:

- `initState`: однократное деление; чтение prefs `name_teams_by_color`; в `didChangeDependencies` (post-frame) — `manualTeamsProvider.initialize(...)` с применением цветов/названий. До инициализации — спиннер.
- AppBar «Результат» + «Копировать» (буфер обмена, снекбар «Результат скопирован»; при ошибке — «Не удалось скопировать») и «Поделиться» (`SharePlus`, при ошибке — «Не удалось поделиться»).
- `SwitchListTile` «Называть команды по цвету»: сохраняет флаг, переименовывает команды без пользовательского имени.
- Если есть ручные изменения — подпись «Состав изменён вручную» и кнопка «Сбросить к исходному» (подтверждение «Сбросить составы?», при наличии черновика расписания — дополнительное подтверждение).
- Карточки команд (`ResultTeamCard`):
  - тап по кружку цвета → нижний лист `TeamColorPicker`: сетка 11 цветов, занятый цвет помечен «swap» и номером команды, при занятом цвете — диалог «Поменять цвета местами?»; обмен меняет цвета и пересчитывает названия не-пользовательских команд;
  - карандаш → `TeamRenameDialog` (правила `TeamNameValidator`, можно сбросить к имени по умолчанию);
  - список игроков: `LongPressDraggable` в другую команду, для доступности — `CustomSemanticsAction` «Переместить в команду…» → диалог выбора команды;
  - перенос: при наличии черновика расписания — подтверждение; запрет опустошать команду (снекбар); после переноса — снекбар с «Отменить»;
  - автоскролл у верхней/нижней кромки при перетаскивании (таймер 50 мс, шаг 14 px).
- Внизу: строка разницы, «Перемешать заново» (при ручных правках — подтверждение «Перемешать команды заново?»), «Составить расписание»:
  - недоступна при `< 2` команд;
  - открывает `ScheduleSettingsDialog` (туры 1–10, поля 1…`teams ~/ 2`, значения из prefs), сохраняет выбор, помечает черновик и открывает `ScheduleScreen(...)`.

Данные: читает/пишет prefs `name_teams_by_color`; читает и меняет `manualTeamsProvider`; сам результат деления не сохраняется.

### 2.4. ScheduleScreen — `lib/screens/schedule_screen.dart`

Назначение: генерация/просмотр расписания, ввод счёта и голов, турнирная таблица, статистика, составы; сохранение и автосохранение.

Параметры: `teams`, `initialSettings`, `savedSchedule`, колбэки `onScheduleSubmitted`, `onUnsavedScheduleDiscarded`, `onTeamPresentationChanged`.

Функционал:

- `initState`: команды из `savedSchedule` или параметра; расписание — `savedSchedule.toSchedule()` либо `ScheduleGenerator.generate(...)`; настройки `_settings` = из сохранённого расписания или параметра; `TabController(3)`; в post-frame — очистка `matchScoresProvider` и восстановление сыгранных матчей сохранённого расписания; наблюдатель жизненного цикла (`AppLifecycleState.inactive/paused/detached` → досохранить очередь).
- AppBar: заголовок — имя сохранённого расписания или «Расписание»; действия: «Настройки расписания» (диалог с текущими турами/полями, после смены — подтверждение и перегенерация с очисткой счёта), «Копировать», «Поделиться» (ошибки буфера/шаринга → снекбар).
- Вкладка «Игры»:
  - кнопка «Перемешать расписание» (`_shuffle`): подтверждение при сохранённом расписании или введённых результатах, перегенерация с текущими `_settings`;
  - `ScheduleMatchCard`: номер игры, номер поля (если полей > 1), команды с маркерами цвета, степперы счёта «−/+» (0…99), «Сыграно 0:0»/«Сброс»;
  - «+» добавляет гол и открывает `GoalEditorSheet` (автор, «Автогол», ассист, «Пропустить»/«Сохранить»; у существующего гола — ещё «Удалить гол»);
  - «−» удаляет последний гол команды; снекбар «Гол удалён» с «Отменить» для любого удалённого гола;
  - список голов (автор, «Ассист: …», автоголы) и подпись победителя/ничьей;
  - если матчей нет — только кнопка перемешивания.
- Вкладка «Таблица»: `TeamStandingsTable` (3/1/0, сортировка и деление мест, подсветка лидера, переименование/цвет по тапу) и `PlayerStatisticsTables` (топ-5 бомбардиров и ассистентов, «Показать всех» → полноэкранный диалог с живым пересчётом).
- Вкладка «Составы»: `TeamRosterCard` на команду (имя, цвет, количество игроков, состав, тир при наличии; переименование и цвет).
- Нижняя кнопка «Подтвердить» → `SaveScheduleDialog` (имя ≤ 40, уникальное) → сохранение; после сохранения — «Сохранено» (неактивна).
- Автосохранение: дебаунс 600 мс + последовательная очередь `_saveQueue`; ошибки — снекбар (для лимита 50 — отдельный текст).
- Выход: `PopScope`. Сохранённое расписание — досохранить и выйти; иначе диалог «Сохранить расписание?» («Сохранить» / «Не сохранять» / «Отмена»).

Данные: читает/пишет `draftly_saved_schedules` (через `savedSchedulesProvider`), читает `name_teams_by_color`, использует `matchScoresProvider` и `ScheduleSettingsDialog` (prefs `schedule_rounds`/`schedule_fields`).

### 2.5. SavedSchedulesScreen — `lib/screens/saved_schedules_screen.dart`

Назначение: список сохранённых расписаний, открытие/переименование/удаление.

Функционал:

- Состояния: загрузка, ошибка с «Повторить», пустое состояние, баннеры о повреждённых записях и о данных из более новой версии.
- Плитка: имя, дата обновления, «N команд · M игр», «Сыграно x из y», точки цветов; тап — `ScheduleScreen` (после возврата `refresh()`).
- Свайп влево: подтверждение → удаление (удаление выполняется внутри `confirmDismiss`, поэтому при ошибке плитка остаётся на месте) + снекбар.
- Меню «⋮»: «Переименовать» (`SaveScheduleDialog`) и «Удалить» (с подтверждением).

Данные: читает/удаляет/переименовывает записи `draftly_saved_schedules`.

### 2.6. TierListsScreen — `lib/screens/tier_lists_screen.dart`

Назначение: библиотека тир-листов. Параметр `selecting`: тап по карточке возвращает документ вызывающему экрану; меню «⋮» и свайп-удаление отключены.

Функционал:

- Загрузка/ошибка с «Повторить»/пустое состояние с кнопками «Создать» и «Импорт».
- Список: баннер о повреждённых записях, кнопки «Импорт» и «Создать», карточки (название, «N игроков · M тиров», дата, полоса цветов) с меню «⋮» (открыть/переименовать/дублировать/экспортировать/удалить).
- Создание: диалог с названием (≤ 40) и шаблоном («1–5 для деления на команды» / «Пустой»); открывает редактор.
- Импорт `.tiers`: `pickAndParse()` → проверки лимитов 12 тиров / 200 игроков, обрезка названия до 40, сохранение, открытие; `FormatException` показывается с текстом ошибки.
- Переименование, дублирование (лимит 30), удаление (меню — подтверждение; свайп — сразу со снекбаром «Отменить»), экспорт (нижний лист «Поделиться…»/«Сохранить в файл…»).

Данные: `draftly_tier_lists`, файлы `.tiers`.

### 2.7. TierListEditorScreen — `lib/screens/tier_list_editor_screen.dart`

Назначение: редактирование тир-листа (доска + пул «Без тира») с undo/redo и автосохранением.

Функционал:

- AppBar: «назад» (сохраняет; если сохранение не удалось — диалог «Закрыть без сохранения»), заголовок-кнопка (переименование ≤ 40) с индикатором «Сохранено»/«Сохранение…», undo/redo (до 50 шагов), экспорт, меню «⋮» (переименовать, дублировать, колонки, удалить список).
- Доска: строка тира (подпись с автоподбором шрифта, цвет тира, тап → лист управления тиром), плитки позиций (перетаскивание, тап → лист: изменить текст 1…30, переместить в тир/пул, удалить), «Добавить тир», пул «Без тира» с экспортом.
- Нижняя панель: «Добавить игроков» (диалог, 1…30 символов на строку, всего ≤ 200), счётчик «Расставлено X из Y», выбор колонок 3…8.
- Диалог тира: название ≤ 24, палитра из 16 цветов или HEX `#RRGGBB`.
- Автосохранение с дебаунсом 500 мс и сериализацией; досохраняется при уходе приложения в фон; ошибка — снекбар и пометка «не сохранено».
- Удаление списка — с подтверждением.

Данные: `draftly_tier_lists` (документ целиком: название, тиры, позиции, пул, `view`).

### 2.8. TierModeScreen — `lib/screens/tier_mode_screen.dart`

Назначение: подготовка игроков по выбранному тир-листу (присутствие, веса тиров, правка состава) и запуск деления по силе.

Функционал:

- `initState` → `_initialize`: чтение весов `tier_weight_1…5` из prefs, затем `tierModeSessionProvider.replaceFromDocument(document, weightOverrides: …)` и `_applySession()`. Если документ не передан — показывается экран-заглушка с кнопками «Загрузить из файла (.tiers)» и «Другой тир-лист».
- AppBar: заголовок «Команды по тир-листу»; действия:
  - «Сохранить в мои тир-листы» (закладка) — видна, если документ открыт из файла или сессия изменена; собирает документ из текущего состава (`TierModeSessionController.buildDocument`), сохраняет в библиотеку и помечает сессию сохранённой;
  - «Загрузить из файла (.tiers)» — выбор файла через `pickFile()`; при изменённой сессии предварительно подтверждение; источник помечается как файл;
  - «Другой тир-лист» — `TierListsScreen(selecting: true)`, при изменённой сессии подтверждение.
- Тело: подсказка, название документа, счётчик «Присутствуют N из M», `TierEditor`, `TierSplitControls`.
- `TierEditor` (5 тиров): `Chip` «Тир N» с цветом, кнопка редактирования; в обычном режиме — `CheckboxListTile` присутствия (клик отмечает/снимает), в режиме редактирования — переименование (с отменой) и удаление игрока с подтверждением, поле «Имя нового игрока» + «Добавить игрока» (правила `PlayerNameValidator`, дубликаты запрещены).
- `TierSplitControls`: 5 полей весов (целые ≥ 0), «Сбросить веса», поле «Количество команд», переключатель «Выровнять количество игроков», «Разделить по силе».
- Валидации `_split()`: вес каждого тира ≥ 0; есть присутствующие игроки; число команд 2…N; имена уникальны. Веса сохраняются в prefs, затем `ResultScreen(players, teamCount, weights, balancePlayerCount)`.

Данные: prefs `tier_weight_1…5`; глобальные `tierModeSessionProvider` и `tierPresenceProvider`; библиотека меняется только по кнопке сохранения.

### 2.9. Диалоги и нижние листы

| Виджет | Файл | Назначение и поведение |
|---|---|---|
| `SaveScheduleDialog` | `lib/widgets/save_schedule_dialog.dart` | Имя расписания (≤ 40), проверка пустоты/длины/уникальности |
| `ScheduleSettingsDialog` | `lib/widgets/schedule_settings_dialog.dart` | Туры 1–10, поля 1…`teams ~/ 2`; без `initialSettings` берёт значения из prefs, с ним — редактирует переданные; кнопка «Создать» или «Сохранить» |
| `TeamRenameDialog` | `lib/widgets/team_rename_dialog.dart` | Имя команды (≤ 24), ошибки по кодам валидатора локализуются, кнопки «Отмена»/«Сбросить»/«Сохранить» |
| `PlayerRenameDialog` | `lib/widgets/player_rename_dialog.dart` | Имя игрока (≤ 30), пустота/длина/дубликат — ошибка, дубликат блокирует сохранение |
| `TeamColorPicker` | `lib/widgets/team_color_picker.dart` | Сетка 11 цветов, занятые цвета с «swap», подтверждение обмена |
| `GoalEditorSheet` | `lib/widgets/goal_editor_sheet.dart` | Автор, «Автогол», ассистент, «Удалить гол»/«Пропустить», «Сохранить» |
| Диалоги редактора/библиотеки тир-листов | `lib/screens/tier_lists_screen.dart`, `lib/screens/tier_list_editor_screen.dart` | Название (≤ 40), шаблон, текст позиций, колонки 3…8, подтверждения удаления |

---

## 3. Карта навигации

Роутинга как таблицы маршрутов нет: `MaterialApp(home: HomeScreen)` (`lib/app.dart`), все переходы — `Navigator.push(MaterialPageRoute(...))`, результат возвращается через `Navigator.pop(value)`.

### 3.1. Диаграмма

```mermaid
flowchart TD
    Home["HomeScreen<br/>(/)"]
    Saved["SavedSchedulesScreen"]
    Sched["ScheduleScreen"]
    Text["TextModeScreen"]
    Res["ResultScreen"]
    LibSel["TierListsScreen<br/>selecting: true"]
    Lib["TierListsScreen<br/>(библиотека)"]
    Editor["TierListEditorScreen"]
    TierMode["TierModeScreen"]

    Home -->|"Сохранённые расписания"| Saved
    Saved -->|"Тап по расписанию"| Sched
    Home -->|"Режим: Ввести игроков"| Text
    Text -->|"Разделить (валидно)"| Res
    Home -->|"Конструктор: Тир-лист"| Lib
    Lib -->|"Тап по карточке / создание / импорт"| Editor
    Home -->|"Режим: Команды по тир-листу"| LibSel
    LibSel -->|"Тап по карточке (возврат документа)"| TierMode
    TierMode -->|"Другой список тиров"| LibSel
    TierMode -->|"Разделить по силе (валидно)"| Res
    Res -->|"Составить расписание"| Sched

    Text -.->|"Назад"| Home
    Res -.->|"Назад"| Text
    Res -.->|"Назад"| TierMode
    Sched -.->|"Назад (с сохранением/подтверждением)"| Res
    Sched -.->|"Назад"| Saved
    Saved -.->|"Назад"| Home
    Editor -.->|"Назад (автосохранение)"| Lib
    Lib -.->|"Назад"| Home
    LibSel -.->|"Назад (без выбора)"| Home
    TierMode -.->|"Назад"| Home
```

### 3.2. Таблица переходов

| Откуда | Куда | По какому действию | При каких условиях |
|---|---|---|---|
| HomeScreen | SavedSchedulesScreen | Кнопка «Сохранённые расписания (N)» | Всегда |
| HomeScreen | TextModeScreen | Карточка «Ввести игроков» | Всегда |
| HomeScreen | TierListsScreen (библиотека) | Карточка «Тир-лист» | Всегда |
| HomeScreen | TierListsScreen (`selecting: true`) | Карточка «Команды по тир-листу» | Всегда |
| TierListsScreen (selecting) | TierModeScreen | Тап по карточке | Документ выбран и экран открыт из HomeScreen |
| TierListsScreen (selecting) | — (возврат документа) | «Создать»/«Импорт» | Документ сохраняется и возвращается вызывающему, редактор не открывается |
| TierModeScreen | TierListsScreen (selecting) | Кнопка «Другой тир-лист» | Если сессия изменена — сначала подтверждение после выбора |
| TierListsScreen (selecting, повторно) | TierModeScreen | Тап по карточке | Заменяет сессию в уже открытом TierModeScreen |
| TierListsScreen (библиотека) | TierListEditorScreen | Тап по карточке, «Открыть», после «Создать»/«Импорт» | Только при `selecting == false` |
| TierListEditorScreen | — (назад) | Кнопка «назад» / системный жест | Сначала сохранение; при ошибке — диалог «Закрыть без сохранения» |
| TextModeScreen | ResultScreen | «Разделить» | Есть ≥ 1 игрок; число команд 2…N; имена уникальны |
| TierModeScreen | ResultScreen | «Разделить по силе» | Веса ≥ 0; есть присутствующие игроки; число команд 2…N; имена уникальны |
| ResultScreen | ScheduleScreen | «Составить расписание» → `ScheduleSettingsDialog` → «Создать» | Команд ≥ 2; настройки валидны |
| SavedSchedulesScreen | ScheduleScreen | Тап по плитке | Расписание успешно прочитано |
| ScheduleScreen | — (назад) | Системный «назад» | Сохранённое — досохранить и выйти; иначе диалог «Сохранить/Не сохранять/Отмена» |

### 3.3. Переходы «назад» и особенности

- «Назад» есть у всех экранов (`AppBar`), кроме `TierListEditorScreen` (своя кнопка с сохранением) и `ScheduleScreen` (выход перехвачен `PopScope`).
- Диалоги/нижние листы (счёт, голы, цвета, переименование, настройки расписания, экспорт) — модальные окна, а не переходы.
- Возврат из `ScheduleScreen` в `ResultScreen` не сбрасывает состав: `manualTeamsProvider` живёт глобально, флаг черновика снимается колбэками.
- Автосохранение редактора тир-листа досохраняется при уходе приложения в фон; `ScheduleScreen` — тоже.

### 3.4. Экраны и ветки, доступные только при условиях

1. **`TierListsScreen(selecting: true)`** — только из HomeScreen и из `TierModeScreen`; в этом режиме скрыто меню «⋮» и отключён свайп-удаление.
2. **`TierModeScreen` без `initialDocument`** — экран-заглушка с выбором файла `.tiers` или списка из библиотеки (в обычном потоке документ всегда передаётся из библиотеки).
3. **`TierListEditorScreen`** — только из библиотеки, прямого маршрута/deep link нет.
4. **Кнопка «Сохранить в мои тир-листы»** — только если документ открыт из файла или сессия изменена.
5. **Роутинга/deep links нет** — навигация полностью императивная.

---

## 4. Модели данных и ключевые сервисы

### 4.1. Модели (`lib/models/`)

| Модель | Файл | Ключевые поля и поведение |
|---|---|---|
| `Player` | `player.dart` | `name`, `tier`, `id`; JSON `{id, name, tier}` |
| `Team` | `team.dart` | `number`, `players`, `strength`, `id`, `name`, `color`, `isCustomName`; `playerIdAt()` генерирует `team:<id>:player:<i>` при отсутствии id |
| `TeamColor` (`TeamColorData`) | `team_color.dart` | 11 цветов, `id`, `argb`, `isDark`, `localizedName(ru/en)`, `defaultOrder`, `fromId` |
| `SplitResult` | `split_result.dart` | Команды и разницы численностей/сил |
| `Goal` (`MatchGoal`) | `match.dart` | `teamId`, `scorerPlayerId`, `assistPlayerId`, `order`, `isOwnGoal`; читает устаревшее `assistantPlayerId` |
| `Match` | `match.dart` | `id`, `teamA`, `teamB`, `goals`, `isPlayed`; счёт вычисляется; устаревшие `scoreA/scoreB` конвертируются в голы (лимит 99) |
| `Schedule` / `ScheduleSlot` | `schedule.dart`, `schedule_slot.dart` | Слоты/туры и матчи |
| `ScheduleSettings` | `schedule_settings.dart` | `rounds` (1…10), `fieldCount` |
| `SavedSchedule` / `SavedMatch` | `saved_schedule.dart` | `id`, `name`, `createdAt`, `updatedAt`, `settings`, `teams`, `matches`, `schemaVersion` 2; `toSchedule()`, `matchesFromSchedule()`, `createId()` |
| `StandingRow` | `standing_row.dart` | Место, игры, W/D/L, голы, очки, разница |
| `TierList` | `tier_list.dart` | Тиры `Map<int, List<Player>>`, пул, веса, `rankedPlayers` |
| `TierListDocument` / `TierDefinition` / `TierItem` | `tier_list_document.dart` | Документ библиотеки: `title`, тиры (`label`, `#RRGGBB`, высота, `itemIds`), позиции (`id` → текст), пул, `view`, версии схемы/формата; лимиты 12 тиров / 200 позиций; неизвестные поля сохраняются в `extra` |

### 4.2. Ключевые сервисы (`lib/services/`)

| Сервис | Файл | Роль |
|---|---|---|
| `TeamSplitter` | `team_splitter.dart` | Равномерное случайное деление (разница ≤ 1) |
| `TierSplitter` | `tier_splitter.dart` | Деление по силе: жадное распределение по минимальной сумме/размеру и до 500 обменов для минимизации разницы |
| `ScheduleGenerator` | `schedule_generator.dart` | Круговая система; для всех туров сразу жадная раскладка по полям и локальный поиск обменов матчей между слотами (стоимость — штраф за матчи подряд + равномерность пауз); несколько рестартов и бюджет работы на больших расписаниях |
| `StandingsCalculator` | `standings_calculator.dart` | 3/1/0, сортировка, деление мест |
| `PlayerStatisticsCalculator` | `player_statistics_calculator.dart` | Игры/голы/ассисты, исключение автоголов и некорректных ассистов |
| `SavedScheduleRepository` | `saved_schedule_repository.dart` | CRUD `draftly_saved_schedules` (schema 2, лимит 50), кэш декодированного документа, очередь операций, обработка повреждённых/новых схем |
| `TierListRepository` | `tier_list_repository.dart` | CRUD `draftly_tier_lists` (schema 1, лимит 30), кэш, очередь, дублирование с перенумерацией id |
| `TiersFileParser` / `TiersFileWriter` | `tiers_file_parser.dart`, `tiers_file_writer.dart` | `.tiers` (ZIP + `manifest.json`); ограничения размера файла (2 МБ) и манифеста (1 МБ), обрезка подписей (24/30 символов), высота тира 48…160 |
| `TierListImportService` / `TierListExportService` | `tier_list_import_service.dart`, `tier_list_export_service.dart` | Выбор `.tiers`, шаринг/сохранение файла (безопасное имя файла) |
| `TierModeFileService` | `tier_mode_file_service.dart` | Разбор `.tiers` для режима команд (выбор файла через `pickAndParse`, `parseBytes`) |
| `TierListOperations` + `TierListEditorHistory` | `tier_list_operations.dart` | Чистые операции над документом и история undo/redo (50 шагов) |
| `TextPlayersFileService` | `text_players_file_service.dart` | Выбор `.txt`, строгое UTF-8-декодирование, снятие BOM, нормализация переводов строк |
| Валидаторы | `player_name_validator.dart`, `team_name_validator.dart`, `schedule_name_validator.dart`, `schedule_settings_validator.dart` | Правила имён/настроек; `TeamNameValidator` возвращает коды ошибок (`empty`, `tooLong`, `duplicate`, `invalidCharacter`) и допускает `- . , ' ( ) & _ №` |
| `team_presentation.dart` | `team_presentation.dart` | Имена команд по номеру или цвету |

### 4.3. Состояние (`lib/state/`) и утилиты

| Провайдер / файл | Что хранит |
|---|---|
| `appSettingsProvider` (`app_settings_provider.dart`) | Тема и локаль, запись в prefs |
| `appVersionProvider` (`app_version_provider.dart`) | Версия из `package_info_plus` |
| `manualTeamsProvider` (`manual_teams_provider.dart`) | Исходный/текущий `SplitResult`, журнал перемещений, веса, флаг черновика расписания |
| `matchScoresProvider` (`match_scores_provider.dart`) | `Map<int, Match>` со счётом/голами по id матча |
| `savedSchedulesProvider` (`saved_schedules_provider.dart`) | Снапшот сохранённых расписаний и флаги схемы |
| `tierListsProvider` (`tier_lists_provider.dart`) | Снапшот библиотеки и операции с ней |
| `tierModeSessionProvider` (`tier_mode_session_provider.dart`) | Сессия режима команд: документ, тиры, веса, источник, признак изменений, `buildDocument()`, `markSaved()` |
| `tierPresenceProvider` (`tier_presence_provider.dart`) | Множество id присутствующих игроков |
| `core/constants/settings_keys.dart` | Константы всех ключей `SharedPreferences` |
| `core/utils/color_utils.dart` | `parseHexColor`, `contrastColor` |
| `widgets/team_color_fill.dart` | `teamColorFill`, `teamColorGradient`, `multicolorGradient` |

### 4.4. Локальные ключи `SharedPreferences`

| Ключ | Кто пишет | Кто читает |
|---|---|---|
| `draftly_saved_schedules` | `SharedPreferencesSavedScheduleRepository` | он же |
| `draftly_tier_lists` | `SharedPreferencesTierListRepository` | он же |
| `settings.themeMode`, `settings.locale` | `AppSettingsController` | `AppSettings.load()` |
| `name_teams_by_color` | `ResultScreen`, `ScheduleScreen` | `ResultScreen`, `ScheduleScreen` |
| `schedule_rounds`, `schedule_fields` | `ScheduleSettingsDialog` | `ScheduleSettingsDialog` |
| `tier_weight_1` … `tier_weight_5` | `TierModeScreen` | `TierModeScreen` |
