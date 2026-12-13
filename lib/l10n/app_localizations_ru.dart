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
  String get enterPlayers => 'Ввести игроков';

  @override
  String get enterPlayersDescription =>
      'Введите имена вручную или загрузите список из .txt.';

  @override
  String get tierList => 'Тир-лист';

  @override
  String get tierListDescription =>
      'Балансируйте команды с учётом силы игроков.';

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
}
