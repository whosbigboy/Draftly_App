// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get language => 'Language';

  @override
  String get theme => 'Theme';

  @override
  String get systemDefault => 'System default';

  @override
  String get lightTheme => 'Light';

  @override
  String get darkTheme => 'Dark';

  @override
  String get homeTitle => 'Fairly split players into teams';

  @override
  String get homeSubtitle =>
      'Choose a mode, add players, and get randomized teams.';

  @override
  String get enterPlayers => 'Enter players';

  @override
  String get enterPlayersDescription =>
      'Enter names manually or import a .txt list.';

  @override
  String get tierList => 'Tier list';

  @override
  String get tierListDescription => 'Balance teams using player skill ratings.';

  @override
  String get addPlayersToTiers => 'Add players to the appropriate tiers.';

  @override
  String presentPlayers(int present, int total) {
    return 'Present: $present of $total';
  }

  @override
  String get renamePlayer => 'Rename player';

  @override
  String get playerName => 'Player name';

  @override
  String get playerNameRequired => 'Enter a player name';

  @override
  String get playerNameTooLong => 'Use 30 characters or fewer';

  @override
  String get playerNameDuplicate => 'A player with this name already exists';

  @override
  String get playerNameChanged => 'Name changed';

  @override
  String get movePlayerToTeam => 'Move to team…';

  @override
  String get chooseTeam => 'Choose a team';

  @override
  String get manualRosterChanged => 'Roster changed manually';

  @override
  String get resetToOriginal => 'Reset to original';

  @override
  String get resetTeamsTitle => 'Reset team rosters?';

  @override
  String get resetTeamsMessage => 'All manual player moves will be undone.';

  @override
  String get emptyTeamMoveDenied => 'Each team must keep at least one player';

  @override
  String playerMovedToTeam(String player, String team) {
    return '$player moved to $team';
  }

  @override
  String get teamsReset => 'Team rosters restored';

  @override
  String get reshuffleManualChangesTitle => 'Shuffle teams again?';

  @override
  String get reshuffleManualChangesMessage =>
      'Manual roster changes will be lost.';

  @override
  String get draftScheduleResetTitle => 'Reset the current schedule?';

  @override
  String get draftScheduleResetMessage =>
      'The current schedule will be reset. Create it again after moving players.';

  @override
  String playerCountLabel(int count) {
    return 'Players: $count';
  }

  @override
  String teamStrengthLabel(int strength) {
    return 'Strength total: $strength';
  }

  @override
  String playerCountDifference(int difference) {
    return 'Player count difference: $difference';
  }

  @override
  String strengthDifference(int difference) {
    return 'Strength difference: $difference';
  }

  @override
  String get deletePlayerTitle => 'Delete player?';

  @override
  String deleteTierPlayerMessage(String name) {
    return 'Remove “$name” from this tier?';
  }

  @override
  String get delete => 'Delete';

  @override
  String get team => 'Team';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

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
  String get showAll => 'Show all';

  @override
  String get close => 'Close';

  @override
  String get noPlayerStatistics => 'No player statistics yet';

  @override
  String get whoAssisted => 'Assisted by';

  @override
  String get noAssistant => 'No assist';

  @override
  String get ownGoal => 'Own goal';

  @override
  String get ownGoalShort => 'OG';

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

  @override
  String addGoalTeam(String teamName) {
    return 'Add a goal for $teamName';
  }

  @override
  String removeGoalTeam(String teamName) {
    return 'Remove a goal for $teamName';
  }

  @override
  String teamNumber(int number) {
    return 'Team $number';
  }

  @override
  String get playedZeroZero => 'Played 0:0';

  @override
  String get resetPlayed => 'Reset';

  @override
  String get whoScoredTitle => 'Who scored?';

  @override
  String get skip => 'Skip';

  @override
  String get deleteGoal => 'Delete goal';

  @override
  String get goalRemoved => 'Goal removed';

  @override
  String get undo => 'Undo';

  @override
  String get authorNotSpecified => 'Author not specified';

  @override
  String assistLine(String name) {
    return 'Assist: $name';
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
    return '⚽ $scorer (assist: $assistant) — $team';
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
    return '$place. $team · P $played, W $wins, D $draws, L $losses, GD $goalDifference, Pts $points';
  }

  @override
  String get draw => 'Draw';

  @override
  String winner(String team) {
    return 'Winner: $team';
  }
}
