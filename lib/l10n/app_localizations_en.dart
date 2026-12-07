// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get team => 'Team';

  @override
  String get colorBlue => 'Blue';

  @override
  String get colorGreen => 'Light green';

  @override
  String get colorOrange => 'Orange';

  @override
  String get colorRed => 'Red';

  @override
  String get colorYellow => 'Yellow';

  @override
  String get colorPurple => 'Purple';

  @override
  String get colorPink => 'Pink';

  @override
  String get colorTurquoise => 'Turquoise';

  @override
  String get colorWhite => 'White';

  @override
  String get colorBlack => 'Black';

  @override
  String get colorMulticolor => 'Multicolor';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get reset => 'Reset';

  @override
  String get renameTeam => 'Rename team';

  @override
  String get chooseTeamColor => 'Choose team color';

  @override
  String get nameByColor => 'Name teams by color';

  @override
  String get scheduleSettings => 'Schedule settings';

  @override
  String get schedule => 'Schedule';

  @override
  String get rounds => 'Rounds';

  @override
  String get fields => 'Fields';

  @override
  String get requiredValue => 'A value is required';

  @override
  String get roundsRange => 'From 1 to 10';

  @override
  String get rangePrefix => 'Range';

  @override
  String get maxFields => 'Maximum';

  @override
  String get create => 'Create';

  @override
  String get mixSchedule => 'Shuffle schedule';

  @override
  String get copy => 'Copy';

  @override
  String get share => 'Share';

  @override
  String get game => 'Game';

  @override
  String get field => 'Field';

  @override
  String get resting => 'Resting';

  @override
  String get games => 'Games';

  @override
  String get standings => 'Standings';

  @override
  String get rosters => 'Rosters';

  @override
  String playersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '# players',
      one: '# player',
    );
    return '$_temp0';
  }

  @override
  String playerTier(int tier) {
    return 'Tier $tier';
  }

  @override
  String get player => 'Player';

  @override
  String get goals => 'Goals';

  @override
  String get assists => 'Assists';

  @override
  String get gamesPlayed => 'GP';

  @override
  String get topScorers => 'Top 5 scorers';

  @override
  String get topAssisters => 'Top 5 assisters';

  @override
  String get noPlayerStatistics => 'No player statistics yet';

  @override
  String get goalsAndAssists => 'Goals and assists';

  @override
  String get whoScored => 'Scorer';

  @override
  String get whoAssisted => 'Assisted by';

  @override
  String get choosePlayer => 'Choose a player';

  @override
  String get noAssistant => 'No assist';

  @override
  String get ownGoal => 'Own goal';

  @override
  String get ownGoalShort => 'OG';

  @override
  String get assistAbbreviation => 'ast.';

  @override
  String goalNumber(int number) {
    return 'Goal $number';
  }

  @override
  String get submit => 'Submit';

  @override
  String get saved => 'Saved';

  @override
  String get savedSchedules => 'Saved schedules';

  @override
  String get moreOptions => 'More actions';

  @override
  String savedSchedulesCount(int count) {
    return 'Saved schedules ($count)';
  }

  @override
  String get noSavedSchedules => 'No saved schedules yet';

  @override
  String get scheduleName => 'Schedule name';

  @override
  String defaultScheduleName(String date) {
    return 'Schedule $date';
  }

  @override
  String get nameRequired => 'Enter a name';

  @override
  String get nameTooLong => 'Use 40 characters or fewer';

  @override
  String get nameAlreadyExists => 'A schedule with this name already exists';

  @override
  String get scheduleSaved => 'Schedule saved';

  @override
  String get scheduleSaveError => 'Could not save schedule';

  @override
  String get scheduleLimitReached =>
      'You have 50 saved schedules. Delete an older one to add another.';

  @override
  String get partialSchedulesLoad => 'Some schedules could not be loaded';

  @override
  String get newerSchedulesVersion =>
      'Some schedules are from a newer app version and were kept unchanged.';

  @override
  String get renameSchedule => 'Rename';

  @override
  String get deleteSchedule => 'Delete';

  @override
  String get confirmDeleteScheduleTitle => 'Delete schedule?';

  @override
  String get confirmDeleteScheduleMessage => 'This action cannot be undone.';

  @override
  String get scheduleDeleted => 'Schedule deleted';

  @override
  String savedScheduleStats(int teams, int games) {
    return '$teams teams · $games games';
  }

  @override
  String playedProgress(int played, int total) {
    return 'Played $played of $total';
  }

  @override
  String get saveScheduleQuestion => 'Save this schedule?';

  @override
  String get dontSave => 'Don\'t save';

  @override
  String get replaceSavedScheduleTitle => 'Replace saved schedule?';

  @override
  String get replaceSavedScheduleMessage =>
      'The saved schedule and its results will be replaced.';

  @override
  String get scheduleLoadError => 'Could not load schedules';

  @override
  String get retry => 'Retry';

  @override
  String get resetResultsTitle => 'Reset results?';

  @override
  String get resetResultsMessage =>
      'Results and the standings table will be reset.';
}
