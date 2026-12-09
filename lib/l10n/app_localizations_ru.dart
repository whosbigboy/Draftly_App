// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get team => 'Команда';

  @override
  String get colorBlue => 'Синий';

  @override
  String get colorGreen => 'Салатовый';

  @override
  String get colorOrange => 'Оранжевый';

  @override
  String get colorRed => 'Красный';

  @override
  String get colorYellow => 'Жёлтый';

  @override
  String get colorPurple => 'Фиолетовый';

  @override
  String get colorPink => 'Розовый';

  @override
  String get colorTurquoise => 'Бирюзовый';

  @override
  String get colorWhite => 'Белый';

  @override
  String get colorBlack => 'Чёрный';

  @override
  String get colorMulticolor => 'Разноцветные';

  @override
  String get save => 'Сохранить';

  @override
  String get cancel => 'Отмена';

  @override
  String get reset => 'Сбросить';

  @override
  String get renameTeam => 'Переименовать команду';

  @override
  String get chooseTeamColor => 'Выбрать цвет команды';

  @override
  String get nameByColor => 'Называть команды по цвету';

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
  String get goalsAndAssists => 'Голы и ассисты';

  @override
  String get whoScored => 'Кто забил';

  @override
  String get whoAssisted => 'Кто ассистировал';

  @override
  String get choosePlayer => 'Выберите игрока';

  @override
  String get noAssistant => 'Без ассистента';

  @override
  String get ownGoal => 'Автогол';

  @override
  String get ownGoalShort => 'АГ';

  @override
  String get assistAbbreviation => 'асс.';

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
