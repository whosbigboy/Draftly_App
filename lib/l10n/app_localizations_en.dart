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
  String get constructor => 'Constructor';

  @override
  String get modes => 'Team modes';

  @override
  String get enterPlayers => 'Enter players';

  @override
  String get enterPlayersDescription =>
      'Enter names manually or import a .txt list.';

  @override
  String get tierListConstructorTitle => 'Tier list';

  @override
  String get tierListDescription => 'Create and store player tier lists.';

  @override
  String get teamsFromTierList => 'Teams from tier list';

  @override
  String get teamsFromTierListDescription =>
      'Split players using a saved or imported tier list.';

  @override
  String get loadTierListFile => 'Load from file (.tiers)';

  @override
  String get teamCountLabel => 'Number of teams';

  @override
  String get balancePlayerCountLabel => 'Balance player count';

  @override
  String get splitByStrength => 'Split by strength';

  @override
  String get noActivePlayers => 'Add present players to at least one tier.';

  @override
  String get invalidTierWeight =>
      'Each tier must have a non-negative numeric weight.';

  @override
  String get saveToMyTierLists => 'Save to my tier lists';

  @override
  String get anotherTiersFile => 'Choose another tier list';

  @override
  String get replaceTierSessionMessage =>
      'Current changes will be lost. Load another file?';

  @override
  String get load => 'Load';

  @override
  String changeTeamColor(String teamName) {
    return 'Change color of team $teamName';
  }

  @override
  String get confirmSwapColorsTitle => 'Swap team colors?';

  @override
  String confirmSwapColorsMessage(String teamA, String teamB) {
    return '“$teamA” and “$teamB” will swap colors.';
  }

  @override
  String get swapColors => 'Swap';

  @override
  String get tierListSaved => 'Tier list saved';

  @override
  String get tierListLibraryTitle => 'Tier lists';

  @override
  String get tierListLibraryEmptyTitle => 'No tier lists yet';

  @override
  String get tierListLibraryEmptyHint =>
      'Create a tier list or import a .tiers file.';

  @override
  String get createTierList => 'Create tier list';

  @override
  String get importTierList => 'Import .tiers';

  @override
  String get tierListName => 'Tier-list name';

  @override
  String get tierListTemplate => 'Template';

  @override
  String get fiveTierTemplate => '1–5 for team splitting';

  @override
  String get emptyTierTemplate => 'Empty';

  @override
  String tierListStats(int items, int tiers) {
    return '$items players · $tiers tiers';
  }

  @override
  String get tierListSaveError => 'Could not save tier list';

  @override
  String get tierListImportError => 'Could not read this .tiers file';

  @override
  String get tierListLimitReached =>
      'You can save up to 30 tier lists. Delete one to add another.';

  @override
  String get openTierList => 'Open';

  @override
  String get duplicateTierList => 'Duplicate';

  @override
  String get exportTierList => 'Export';

  @override
  String get renameTierList => 'Rename tier list';

  @override
  String get deleteTierList => 'Delete tier list';

  @override
  String get confirmDeleteTierListTitle => 'Delete tier list?';

  @override
  String get confirmDeleteTierListMessage => 'This action cannot be undone.';

  @override
  String get tierListDeleted => 'Tier list deleted';

  @override
  String get tierListTitle => 'Tier-list title';

  @override
  String get addTier => 'Add tier';

  @override
  String get tierName => 'Tier name';

  @override
  String get tierColor => 'Tier color';

  @override
  String get editTier => 'Edit tier';

  @override
  String get insertTierAbove => 'Insert tier above';

  @override
  String get insertTierBelow => 'Insert tier below';

  @override
  String get moveTierUp => 'Move up';

  @override
  String get moveTierDown => 'Move down';

  @override
  String get clearTier => 'Clear tier';

  @override
  String get deleteTier => 'Delete tier';

  @override
  String get confirmDeleteTierTitle => 'Delete tier?';

  @override
  String get confirmDeleteTierMessage => 'Its players will move to Unranked.';

  @override
  String get unranked => 'Unranked';

  @override
  String get addItems => 'Add to list';

  @override
  String get addItemsTitle => 'Add players';

  @override
  String get addItemsHint => 'Enter one player per line (1–30 characters).';

  @override
  String get duplicateItemsAllowed => 'Duplicate names are allowed.';

  @override
  String get editItem => 'Edit text';

  @override
  String get moveItemToTier => 'Move to tier…';

  @override
  String get deleteItem => 'Delete player';

  @override
  String get confirmDeleteItemTitle => 'Delete player?';

  @override
  String tierListPlacedCount(int placed, int total) {
    return 'Placed $placed of $total';
  }

  @override
  String get gridColumns => 'Grid columns';

  @override
  String get shareFile => 'Share…';

  @override
  String get saveFile => 'Save to file…';

  @override
  String get savedIndicator => 'Saved';

  @override
  String get savingIndicator => 'Saving…';

  @override
  String get tierLimitReached => 'A tier list can contain up to 12 tiers.';

  @override
  String get itemLimitReached => 'A tier list can contain up to 200 players.';

  @override
  String get invalidTierData => 'Check the tier name, text, or color value.';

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

  @override
  String get teamWeightsTitle => 'Tier weights';

  @override
  String get resetWeights => 'Reset weights';

  @override
  String get finishEditingTier => 'Finish editing';

  @override
  String get removePlayerFromTier => 'Remove player from tier';

  @override
  String get newPlayerNameHint => 'New player name';

  @override
  String get addPlayer => 'Add player';

  @override
  String teamCountRangeError(int max) {
    return 'Team count must be from 2 to $max.';
  }

  @override
  String get duplicatePlayerNamesError => 'Player names must be unique.';

  @override
  String get tierModeNoList => 'Choose a tier list or load a .tiers file.';

  @override
  String get renameTeamTitle => 'Rename team';

  @override
  String get reset => 'Reset';

  @override
  String get teamNameEmpty => 'Team name cannot be empty';

  @override
  String teamNameTooLong(int max) {
    return 'Use $max characters or fewer';
  }

  @override
  String get teamNameDuplicate => 'This name is already in use';

  @override
  String get teamNameInvalidChar => 'Unsupported character';

  @override
  String get playersTitle => 'Players';

  @override
  String get playersListLabel => 'Player list';

  @override
  String get playersListHint =>
      'One player per line\nCommas and semicolons are also allowed';

  @override
  String get loadFromFile => 'Load from file';

  @override
  String get loading => 'Loading...';

  @override
  String get split => 'Split';

  @override
  String get fileReadError => 'The file could not be read.';

  @override
  String get textFileLoadError =>
      'The file could not be loaded. Choose a UTF-8 text file.';

  @override
  String get noPlayersError => 'Add at least one player.';

  @override
  String duplicatePlayersError(String names) {
    return 'Duplicate names: $names';
  }

  @override
  String get resultTitle => 'Result';

  @override
  String get resultCopied => 'Result copied';

  @override
  String get nameTeamsByColor => 'Name teams by color';

  @override
  String get reshuffleTeams => 'Shuffle again';

  @override
  String get createSchedule => 'Create schedule';

  @override
  String get copyError => 'Could not copy';

  @override
  String get shareError => 'Could not share';

  @override
  String get rename => 'Rename';

  @override
  String get chooseTeamColor => 'Choose team color';

  @override
  String get redoAction => 'Redo';

  @override
  String get tierListCopied => 'Tier list copied';

  @override
  String get leaveWithoutSaving => 'Close without saving';

  @override
  String get leaveWithoutSavingMessage =>
      'The changes were not saved. Close the editor anyway?';
}
