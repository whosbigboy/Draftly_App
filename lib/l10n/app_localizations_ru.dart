// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get language => 'Язык';

  @override
  String get theme => 'Тема';

  @override
  String get systemDefault => 'Как в системе';

  @override
  String get lightTheme => 'Светлая';

  @override
  String get darkTheme => 'Тёмная';

  @override
  String get homeTitle => 'Честно делите игроков на команды';

  @override
  String get homeSubtitle =>
      'Выберите режим, добавьте игроков и получите случайные команды.';

  @override
  String get constructor => 'Конструктор';

  @override
  String get modes => 'Режимы деления';

  @override
  String get enterPlayers => 'Ввести игроков';

  @override
  String get enterPlayersDescription =>
      'Введите имена вручную или загрузите список из .txt.';

  @override
  String get tierListConstructorTitle => 'Тир-лист';

  @override
  String get tierListDescription => 'Создавай и храни тир-листы игроков.';

  @override
  String get teamsFromTierList => 'Команды по тир-листу';

  @override
  String get teamsFromTierListDescription =>
      'Разделите игроков на команды по сохранённому или загруженному тир-листу.';

  @override
  String get loadTierListFile => 'Загрузить из файла (.tiers)';

  @override
  String get teamCountLabel => 'Количество команд';

  @override
  String get balancePlayerCountLabel => 'Выровнять количество игроков';

  @override
  String get splitByStrength => 'Разделить по силе';

  @override
  String get noActivePlayers =>
      'Добавьте присутствующих игроков хотя бы в один тир.';

  @override
  String get invalidTierWeight =>
      'Вес каждого тира должен быть неотрицательным числом.';

  @override
  String get saveToMyTierLists => 'Сохранить в мои тир-листы';

  @override
  String get anotherTiersFile => 'Другой тир-лист';

  @override
  String get replaceTierSessionMessage =>
      'Текущие изменения будут потеряны. Загрузить другой файл?';

  @override
  String get load => 'Загрузить';

  @override
  String changeTeamColor(String teamName) {
    return 'Изменить цвет команды $teamName';
  }

  @override
  String get confirmSwapColorsTitle => 'Поменять цвета местами?';

  @override
  String confirmSwapColorsMessage(String teamA, String teamB) {
    return 'Команды «$teamA» и «$teamB» поменяются цветами.';
  }

  @override
  String get swapColors => 'Поменять';

  @override
  String get tierListSaved => 'Тир-лист сохранён';

  @override
  String get tierListLibraryTitle => 'Тир-листы';

  @override
  String get tierListLibraryEmptyTitle => 'Пока нет тир-листов';

  @override
  String get tierListLibraryEmptyHint =>
      'Создайте тир-лист или загрузите файл .tiers.';

  @override
  String get createTierList => 'Создать тир-лист';

  @override
  String get importTierList => 'Импортировать .tiers';

  @override
  String get tierListName => 'Название тир-листа';

  @override
  String get tierListTemplate => 'Шаблон';

  @override
  String get fiveTierTemplate => '1–5 для деления на команды';

  @override
  String get emptyTierTemplate => 'Пустой';

  @override
  String tierListStats(int items, int tiers) {
    return '$items игроков · $tiers тиров';
  }

  @override
  String get tierListSaveError => 'Не удалось сохранить тир-лист';

  @override
  String get tierListImportError => 'Не удалось прочитать файл .tiers';

  @override
  String get tierListLimitReached =>
      'Можно сохранить не более 30 тир-листов. Удалите один, чтобы добавить новый.';

  @override
  String get openTierList => 'Открыть';

  @override
  String get duplicateTierList => 'Дублировать';

  @override
  String get exportTierList => 'Экспортировать';

  @override
  String get renameTierList => 'Переименовать тир-лист';

  @override
  String get deleteTierList => 'Удалить тир-лист';

  @override
  String get confirmDeleteTierListTitle => 'Удалить тир-лист?';

  @override
  String get confirmDeleteTierListMessage => 'Это действие нельзя отменить.';

  @override
  String get tierListDeleted => 'Тир-лист удалён';

  @override
  String get tierListTitle => 'Название тир-листа';

  @override
  String get addTier => 'Добавить тир';

  @override
  String get tierName => 'Название тира';

  @override
  String get tierColor => 'Цвет тира';

  @override
  String get editTier => 'Изменить тир';

  @override
  String get insertTierAbove => 'Вставить тир выше';

  @override
  String get insertTierBelow => 'Вставить тир ниже';

  @override
  String get moveTierUp => 'Переместить выше';

  @override
  String get moveTierDown => 'Переместить ниже';

  @override
  String get clearTier => 'Очистить тир';

  @override
  String get deleteTier => 'Удалить тир';

  @override
  String get confirmDeleteTierTitle => 'Удалить тир?';

  @override
  String get confirmDeleteTierMessage =>
      'Игроки переместятся в раздел «Без тира».';

  @override
  String get unranked => 'Без тира';

  @override
  String get addItems => 'Добавить в список';

  @override
  String get addItemsTitle => 'Добавить игроков';

  @override
  String get addItemsHint => 'Один игрок на строку (1–30 символов).';

  @override
  String get duplicateItemsAllowed => 'Повторяющиеся имена разрешены.';

  @override
  String get editItem => 'Изменить текст';

  @override
  String get moveItemToTier => 'Переместить в тир…';

  @override
  String get deleteItem => 'Удалить игрока';

  @override
  String get confirmDeleteItemTitle => 'Удалить игрока?';

  @override
  String tierListPlacedCount(int placed, int total) {
    return 'Расставлено $placed из $total';
  }

  @override
  String get gridColumns => 'Колонки в сетке';

  @override
  String get shareFile => 'Поделиться…';

  @override
  String get saveFile => 'Сохранить в файл…';

  @override
  String get savedIndicator => 'Сохранено';

  @override
  String get savingIndicator => 'Сохранение…';

  @override
  String get tierLimitReached =>
      'В одном тир-листе может быть не более 12 тиров.';

  @override
  String get itemLimitReached =>
      'В одном тир-листе может быть не более 200 игроков.';

  @override
  String get invalidTierData => 'Проверьте название тира, текст или цвет.';

  @override
  String get addPlayersToTiers => 'Добавьте игроков в соответствующие тиры.';

  @override
  String presentPlayers(int present, int total) {
    return 'Присутствуют: $present из $total';
  }

  @override
  String get renamePlayer => 'Переименовать игрока';

  @override
  String get playerName => 'Имя игрока';

  @override
  String get playerNameRequired => 'Введите имя игрока';

  @override
  String get playerNameTooLong => 'Не более 30 символов';

  @override
  String get playerNameDuplicate => 'Игрок с таким именем уже есть';

  @override
  String get playerNameChanged => 'Имя изменено';

  @override
  String get movePlayerToTeam => 'Переместить в команду…';

  @override
  String get chooseTeam => 'Выберите команду';

  @override
  String get manualRosterChanged => 'Состав изменён вручную';

  @override
  String get resetToOriginal => 'Сбросить к исходному';

  @override
  String get resetTeamsTitle => 'Сбросить составы?';

  @override
  String get resetTeamsMessage => 'Все ручные перемещения будут отменены.';

  @override
  String get emptyTeamMoveDenied =>
      'В команде должен остаться хотя бы один игрок';

  @override
  String playerMovedToTeam(String player, String team) {
    return '$player перемещён(а) в $team';
  }

  @override
  String get teamsReset => 'Составы восстановлены';

  @override
  String get reshuffleManualChangesTitle => 'Перемешать команды заново?';

  @override
  String get reshuffleManualChangesMessage =>
      'Ручные изменения составов будут потеряны.';

  @override
  String get draftScheduleResetTitle => 'Сбросить текущее расписание?';

  @override
  String get draftScheduleResetMessage =>
      'Текущее расписание будет сброшено. После перемещения игроков его нужно будет составить заново.';

  @override
  String playerCountLabel(int count) {
    return 'Игроков: $count';
  }

  @override
  String teamStrengthLabel(int strength) {
    return 'Сумма силы: $strength';
  }

  @override
  String playerCountDifference(int difference) {
    return 'Разница в количестве игроков: $difference';
  }

  @override
  String strengthDifference(int difference) {
    return 'Разница сил: $difference';
  }

  @override
  String get deletePlayerTitle => 'Удалить игрока?';

  @override
  String deleteTierPlayerMessage(String name) {
    return 'Удалить «$name» из этого тира?';
  }

  @override
  String get delete => 'Удалить';

  @override
  String get team => 'Команда';

  @override
  String get save => 'Сохранить';

  @override
  String get cancel => 'Отмена';

  @override
  String get scheduleSettings => 'Настройки расписания';

  @override
  String get schedule => 'Расписание';

  @override
  String get rounds => 'Туры';

  @override
  String get fields => 'Поля';

  @override
  String get requiredValue => 'Необходимо ввести значение';

  @override
  String get roundsRange => 'От 1 до 10';

  @override
  String get rangePrefix => 'От';

  @override
  String get maxFields => 'Максимум';

  @override
  String get create => 'Создать';

  @override
  String get mixSchedule => 'Перемешать расписание';

  @override
  String get copy => 'Копировать';

  @override
  String get share => 'Поделиться';

  @override
  String get game => 'Игра';

  @override
  String get field => 'Поле';

  @override
  String get games => 'Игры';

  @override
  String get standings => 'Таблица';

  @override
  String get rosters => 'Составы';

  @override
  String playersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '# игрока',
      many: '# игроков',
      few: '# игрока',
      one: '# игрок',
    );
    return '$_temp0';
  }

  @override
  String playerTier(int tier) {
    return 'Тир $tier';
  }

  @override
  String get player => 'Игрок';

  @override
  String get goals => 'Голы';

  @override
  String get assists => 'Ассисты';

  @override
  String get gamesPlayed => 'Игр';

  @override
  String get topScorers => 'Топ-5 бомбардиров';

  @override
  String get topAssisters => 'Топ-5 ассистентов';

  @override
  String get showAll => 'Показать всех';

  @override
  String get close => 'Закрыть';

  @override
  String get noPlayerStatistics => 'Пока нет статистики игроков';

  @override
  String get whoAssisted => 'Кто ассистировал';

  @override
  String get noAssistant => 'Без ассистента';

  @override
  String get ownGoal => 'Автогол';

  @override
  String get ownGoalShort => 'АГ';

  @override
  String goalNumber(int number) {
    return 'Гол $number';
  }

  @override
  String get submit => 'Подтвердить';

  @override
  String get saved => 'Сохранено';

  @override
  String get savedSchedules => 'Сохранённые расписания';

  @override
  String get moreOptions => 'Дополнительные действия';

  @override
  String savedSchedulesCount(int count) {
    return 'Сохранённые расписания ($count)';
  }

  @override
  String get noSavedSchedules => 'Пока нет сохранённых расписаний';

  @override
  String get scheduleName => 'Название расписания';

  @override
  String defaultScheduleName(String date) {
    return 'Расписание $date';
  }

  @override
  String get nameRequired => 'Введите название';

  @override
  String get nameTooLong => 'Не более 40 символов';

  @override
  String get nameAlreadyExists => 'Расписание с таким названием уже есть';

  @override
  String get scheduleSaved => 'Расписание сохранено';

  @override
  String get scheduleSaveError => 'Не удалось сохранить расписание';

  @override
  String get scheduleLimitReached =>
      'Сохранено уже 50 расписаний. Удалите старое, чтобы добавить новое.';

  @override
  String get partialSchedulesLoad => 'Не удалось загрузить часть расписаний';

  @override
  String get newerSchedulesVersion =>
      'Есть расписания из более новой версии приложения. Они сохранены без изменений.';

  @override
  String get renameSchedule => 'Переименовать';

  @override
  String get deleteSchedule => 'Удалить';

  @override
  String get confirmDeleteScheduleTitle => 'Удалить расписание?';

  @override
  String get confirmDeleteScheduleMessage => 'Это действие нельзя отменить.';

  @override
  String get scheduleDeleted => 'Расписание удалено';

  @override
  String savedScheduleStats(int teams, int games) {
    return '$teams команд · $games игр';
  }

  @override
  String playedProgress(int played, int total) {
    return 'Сыграно $played из $total';
  }

  @override
  String get saveScheduleQuestion => 'Сохранить расписание?';

  @override
  String get dontSave => 'Не сохранять';

  @override
  String get replaceSavedScheduleTitle => 'Заменить сохранённое расписание?';

  @override
  String get replaceSavedScheduleMessage =>
      'Сохранённое расписание и результаты будут заменены.';

  @override
  String get scheduleLoadError => 'Не удалось загрузить расписания';

  @override
  String get retry => 'Повторить';

  @override
  String get resetResultsTitle => 'Сбросить результаты?';

  @override
  String get resetResultsMessage => 'Результаты и таблица будут сброшены.';

  @override
  String addGoalTeam(String teamName) {
    return 'Добавить гол команде $teamName';
  }

  @override
  String removeGoalTeam(String teamName) {
    return 'Убрать гол команды $teamName';
  }

  @override
  String teamNumber(int number) {
    return 'Команда $number';
  }

  @override
  String get playedZeroZero => 'Сыграно 0:0';

  @override
  String get resetPlayed => 'Сброс';

  @override
  String get whoScoredTitle => 'Кто забил?';

  @override
  String get skip => 'Пропустить';

  @override
  String get deleteGoal => 'Удалить гол';

  @override
  String get goalRemoved => 'Гол удалён';

  @override
  String get undo => 'Отменить';

  @override
  String get authorNotSpecified => 'Автор не указан';

  @override
  String assistLine(String name) {
    return 'Ассист: $name';
  }

  @override
  String gameScoreShare(
    String game,
    int number,
    String teamA,
    int scoreA,
    int scoreB,
    String teamB,
  ) {
    return '$game $number: $teamA $scoreA:$scoreB $teamB';
  }

  @override
  String goalShareLine(String scorer, String team) {
    return '⚽ $scorer — $team';
  }

  @override
  String goalShareWithAssist(String scorer, String assistant, String team) {
    return '⚽ $scorer (ассист: $assistant) — $team';
  }

  @override
  String standingShareLine(
    int place,
    String team,
    int played,
    int wins,
    int draws,
    int losses,
    int goalDifference,
    int points,
  ) {
    return '$place. $team · И $played, В $wins, Н $draws, П $losses, РМ $goalDifference, Очки $points';
  }

  @override
  String get draw => 'Ничья';

  @override
  String winner(String team) {
    return 'Победитель: $team';
  }

  @override
  String get teamWeightsTitle => 'Вес тиров';

  @override
  String get resetWeights => 'Сбросить веса';

  @override
  String get finishEditingTier => 'Завершить редактирование';

  @override
  String get removePlayerFromTier => 'Удалить игрока из тира';

  @override
  String get newPlayerNameHint => 'Имя нового игрока';

  @override
  String get addPlayer => 'Добавить игрока';

  @override
  String teamCountRangeError(int max) {
    return 'Число команд должно быть от 2 до $max.';
  }

  @override
  String get duplicatePlayerNamesError =>
      'Имена игроков должны быть уникальными.';

  @override
  String get tierModeNoList => 'Выберите тир-лист или загрузите файл .tiers.';

  @override
  String get renameTeamTitle => 'Переименовать команду';

  @override
  String get reset => 'Сбросить';

  @override
  String get teamNameEmpty => 'Название не может быть пустым';

  @override
  String teamNameTooLong(int max) {
    return 'Не более $max символов';
  }

  @override
  String get teamNameDuplicate => 'Название уже используется';

  @override
  String get teamNameInvalidChar => 'Недопустимый символ';

  @override
  String get playersTitle => 'Игроки';

  @override
  String get playersListLabel => 'Список игроков';

  @override
  String get playersListHint =>
      'Один игрок на строку\nМожно использовать запятые и точку с запятой';

  @override
  String get loadFromFile => 'Загрузить из файла';

  @override
  String get loading => 'Загрузка...';

  @override
  String get split => 'Разделить';

  @override
  String get fileReadError => 'Не удалось прочитать файл.';

  @override
  String get textFileLoadError =>
      'Не удалось загрузить файл. Выберите текстовый файл UTF-8.';

  @override
  String get noPlayersError => 'Добавьте хотя бы одного игрока.';

  @override
  String duplicatePlayersError(String names) {
    return 'Повторяются имена: $names';
  }

  @override
  String get resultTitle => 'Результат';

  @override
  String get resultCopied => 'Результат скопирован';

  @override
  String get nameTeamsByColor => 'Называть команды по цвету';

  @override
  String get reshuffleTeams => 'Перемешать заново';

  @override
  String get createSchedule => 'Составить расписание';

  @override
  String get copyError => 'Не удалось скопировать';

  @override
  String get shareError => 'Не удалось поделиться';

  @override
  String get rename => 'Переименовать';

  @override
  String get chooseTeamColor => 'Выбрать цвет команды';

  @override
  String get redoAction => 'Повторить действие';

  @override
  String get tierListCopied => 'Тир-лист скопирован';

  @override
  String get leaveWithoutSaving => 'Закрыть без сохранения';

  @override
  String get leaveWithoutSavingMessage =>
      'Изменения не сохранены. Закрыть редактор всё равно?';
}
