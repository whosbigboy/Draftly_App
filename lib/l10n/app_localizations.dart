import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ru'),
  ];

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @systemDefault.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get systemDefault;

  /// No description provided for @lightTheme.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get lightTheme;

  /// No description provided for @darkTheme.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get darkTheme;

  /// No description provided for @homeTitle.
  ///
  /// In en, this message translates to:
  /// **'Fairly split players into teams'**
  String get homeTitle;

  /// No description provided for @homeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a mode, add players, and get randomized teams.'**
  String get homeSubtitle;

  /// No description provided for @constructor.
  ///
  /// In en, this message translates to:
  /// **'Constructor'**
  String get constructor;

  /// No description provided for @modes.
  ///
  /// In en, this message translates to:
  /// **'Team modes'**
  String get modes;

  /// No description provided for @enterPlayers.
  ///
  /// In en, this message translates to:
  /// **'Enter players'**
  String get enterPlayers;

  /// No description provided for @enterPlayersDescription.
  ///
  /// In en, this message translates to:
  /// **'Enter names manually or import a .txt list.'**
  String get enterPlayersDescription;

  /// No description provided for @tierListConstructorTitle.
  ///
  /// In en, this message translates to:
  /// **'Tier list'**
  String get tierListConstructorTitle;

  /// No description provided for @tierListDescription.
  ///
  /// In en, this message translates to:
  /// **'Create and store player tier lists.'**
  String get tierListDescription;

  /// No description provided for @teamsFromTierList.
  ///
  /// In en, this message translates to:
  /// **'Teams from tier list'**
  String get teamsFromTierList;

  /// No description provided for @teamsFromTierListDescription.
  ///
  /// In en, this message translates to:
  /// **'Split players using a saved or imported tier list.'**
  String get teamsFromTierListDescription;

  /// No description provided for @loadTierListFile.
  ///
  /// In en, this message translates to:
  /// **'Load from file (.tiers)'**
  String get loadTierListFile;

  /// No description provided for @teamCountLabel.
  ///
  /// In en, this message translates to:
  /// **'Number of teams'**
  String get teamCountLabel;

  /// No description provided for @balancePlayerCountLabel.
  ///
  /// In en, this message translates to:
  /// **'Balance player count'**
  String get balancePlayerCountLabel;

  /// No description provided for @splitByStrength.
  ///
  /// In en, this message translates to:
  /// **'Split by strength'**
  String get splitByStrength;

  /// No description provided for @noActivePlayers.
  ///
  /// In en, this message translates to:
  /// **'Add present players to at least one tier.'**
  String get noActivePlayers;

  /// No description provided for @invalidTierWeight.
  ///
  /// In en, this message translates to:
  /// **'Each tier must have a non-negative numeric weight.'**
  String get invalidTierWeight;

  /// No description provided for @saveToMyTierLists.
  ///
  /// In en, this message translates to:
  /// **'Save to my tier lists'**
  String get saveToMyTierLists;

  /// No description provided for @anotherTiersFile.
  ///
  /// In en, this message translates to:
  /// **'Choose another tier list'**
  String get anotherTiersFile;

  /// No description provided for @replaceTierSessionMessage.
  ///
  /// In en, this message translates to:
  /// **'Current changes will be lost. Load another file?'**
  String get replaceTierSessionMessage;

  /// No description provided for @load.
  ///
  /// In en, this message translates to:
  /// **'Load'**
  String get load;

  /// No description provided for @changeTeamColor.
  ///
  /// In en, this message translates to:
  /// **'Change color of team {teamName}'**
  String changeTeamColor(String teamName);

  /// No description provided for @confirmSwapColorsTitle.
  ///
  /// In en, this message translates to:
  /// **'Swap team colors?'**
  String get confirmSwapColorsTitle;

  /// No description provided for @confirmSwapColorsMessage.
  ///
  /// In en, this message translates to:
  /// **'“{teamA}” and “{teamB}” will swap colors.'**
  String confirmSwapColorsMessage(String teamA, String teamB);

  /// No description provided for @swapColors.
  ///
  /// In en, this message translates to:
  /// **'Swap'**
  String get swapColors;

  /// No description provided for @tierListSaved.
  ///
  /// In en, this message translates to:
  /// **'Tier list saved'**
  String get tierListSaved;

  /// No description provided for @tierListLibraryTitle.
  ///
  /// In en, this message translates to:
  /// **'Tier lists'**
  String get tierListLibraryTitle;

  /// No description provided for @tierListLibraryEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No tier lists yet'**
  String get tierListLibraryEmptyTitle;

  /// No description provided for @tierListLibraryEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Create a tier list or import a .tiers file.'**
  String get tierListLibraryEmptyHint;

  /// No description provided for @createTierList.
  ///
  /// In en, this message translates to:
  /// **'Create tier list'**
  String get createTierList;

  /// No description provided for @importTierList.
  ///
  /// In en, this message translates to:
  /// **'Import .tiers'**
  String get importTierList;

  /// No description provided for @tierListName.
  ///
  /// In en, this message translates to:
  /// **'Tier-list name'**
  String get tierListName;

  /// No description provided for @tierListTemplate.
  ///
  /// In en, this message translates to:
  /// **'Template'**
  String get tierListTemplate;

  /// No description provided for @fiveTierTemplate.
  ///
  /// In en, this message translates to:
  /// **'1–5 for team splitting'**
  String get fiveTierTemplate;

  /// No description provided for @emptyTierTemplate.
  ///
  /// In en, this message translates to:
  /// **'Empty'**
  String get emptyTierTemplate;

  /// No description provided for @tierListStats.
  ///
  /// In en, this message translates to:
  /// **'{items} players · {tiers} tiers'**
  String tierListStats(int items, int tiers);

  /// No description provided for @tierListSaveError.
  ///
  /// In en, this message translates to:
  /// **'Could not save tier list'**
  String get tierListSaveError;

  /// No description provided for @tierListImportError.
  ///
  /// In en, this message translates to:
  /// **'Could not read this .tiers file'**
  String get tierListImportError;

  /// No description provided for @tierListLimitReached.
  ///
  /// In en, this message translates to:
  /// **'You can save up to 30 tier lists. Delete one to add another.'**
  String get tierListLimitReached;

  /// No description provided for @openTierList.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get openTierList;

  /// No description provided for @duplicateTierList.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get duplicateTierList;

  /// No description provided for @exportTierList.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get exportTierList;

  /// No description provided for @renameTierList.
  ///
  /// In en, this message translates to:
  /// **'Rename tier list'**
  String get renameTierList;

  /// No description provided for @deleteTierList.
  ///
  /// In en, this message translates to:
  /// **'Delete tier list'**
  String get deleteTierList;

  /// No description provided for @confirmDeleteTierListTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete tier list?'**
  String get confirmDeleteTierListTitle;

  /// No description provided for @confirmDeleteTierListMessage.
  ///
  /// In en, this message translates to:
  /// **'This action cannot be undone.'**
  String get confirmDeleteTierListMessage;

  /// No description provided for @tierListDeleted.
  ///
  /// In en, this message translates to:
  /// **'Tier list deleted'**
  String get tierListDeleted;

  /// No description provided for @tierListTitle.
  ///
  /// In en, this message translates to:
  /// **'Tier-list title'**
  String get tierListTitle;

  /// No description provided for @addTier.
  ///
  /// In en, this message translates to:
  /// **'Add tier'**
  String get addTier;

  /// No description provided for @tierName.
  ///
  /// In en, this message translates to:
  /// **'Tier name'**
  String get tierName;

  /// No description provided for @tierColor.
  ///
  /// In en, this message translates to:
  /// **'Tier color'**
  String get tierColor;

  /// No description provided for @editTier.
  ///
  /// In en, this message translates to:
  /// **'Edit tier'**
  String get editTier;

  /// No description provided for @insertTierAbove.
  ///
  /// In en, this message translates to:
  /// **'Insert tier above'**
  String get insertTierAbove;

  /// No description provided for @insertTierBelow.
  ///
  /// In en, this message translates to:
  /// **'Insert tier below'**
  String get insertTierBelow;

  /// No description provided for @moveTierUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get moveTierUp;

  /// No description provided for @moveTierDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get moveTierDown;

  /// No description provided for @clearTier.
  ///
  /// In en, this message translates to:
  /// **'Clear tier'**
  String get clearTier;

  /// No description provided for @deleteTier.
  ///
  /// In en, this message translates to:
  /// **'Delete tier'**
  String get deleteTier;

  /// No description provided for @confirmDeleteTierTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete tier?'**
  String get confirmDeleteTierTitle;

  /// No description provided for @confirmDeleteTierMessage.
  ///
  /// In en, this message translates to:
  /// **'Its players will move to Unranked.'**
  String get confirmDeleteTierMessage;

  /// No description provided for @unranked.
  ///
  /// In en, this message translates to:
  /// **'Unranked'**
  String get unranked;

  /// No description provided for @addItems.
  ///
  /// In en, this message translates to:
  /// **'Add to list'**
  String get addItems;

  /// No description provided for @addItemsTitle.
  ///
  /// In en, this message translates to:
  /// **'Add players'**
  String get addItemsTitle;

  /// No description provided for @addItemsHint.
  ///
  /// In en, this message translates to:
  /// **'Enter one player per line (1–30 characters).'**
  String get addItemsHint;

  /// No description provided for @duplicateItemsAllowed.
  ///
  /// In en, this message translates to:
  /// **'Duplicate names are allowed.'**
  String get duplicateItemsAllowed;

  /// No description provided for @editItem.
  ///
  /// In en, this message translates to:
  /// **'Edit text'**
  String get editItem;

  /// No description provided for @moveItemToTier.
  ///
  /// In en, this message translates to:
  /// **'Move to tier…'**
  String get moveItemToTier;

  /// No description provided for @deleteItem.
  ///
  /// In en, this message translates to:
  /// **'Delete player'**
  String get deleteItem;

  /// No description provided for @confirmDeleteItemTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete player?'**
  String get confirmDeleteItemTitle;

  /// No description provided for @tierListPlacedCount.
  ///
  /// In en, this message translates to:
  /// **'Placed {placed} of {total}'**
  String tierListPlacedCount(int placed, int total);

  /// No description provided for @gridColumns.
  ///
  /// In en, this message translates to:
  /// **'Grid columns'**
  String get gridColumns;

  /// No description provided for @shareFile.
  ///
  /// In en, this message translates to:
  /// **'Share…'**
  String get shareFile;

  /// No description provided for @saveFile.
  ///
  /// In en, this message translates to:
  /// **'Save to file…'**
  String get saveFile;

  /// No description provided for @savedIndicator.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get savedIndicator;

  /// No description provided for @savingIndicator.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get savingIndicator;

  /// No description provided for @tierLimitReached.
  ///
  /// In en, this message translates to:
  /// **'A tier list can contain up to 12 tiers.'**
  String get tierLimitReached;

  /// No description provided for @itemLimitReached.
  ///
  /// In en, this message translates to:
  /// **'A tier list can contain up to 200 players.'**
  String get itemLimitReached;

  /// No description provided for @invalidTierData.
  ///
  /// In en, this message translates to:
  /// **'Check the tier name, text, or color value.'**
  String get invalidTierData;

  /// No description provided for @addPlayersToTiers.
  ///
  /// In en, this message translates to:
  /// **'Add players to the appropriate tiers.'**
  String get addPlayersToTiers;

  /// No description provided for @presentPlayers.
  ///
  /// In en, this message translates to:
  /// **'Present: {present} of {total}'**
  String presentPlayers(int present, int total);

  /// No description provided for @renamePlayer.
  ///
  /// In en, this message translates to:
  /// **'Rename player'**
  String get renamePlayer;

  /// No description provided for @playerName.
  ///
  /// In en, this message translates to:
  /// **'Player name'**
  String get playerName;

  /// No description provided for @playerNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a player name'**
  String get playerNameRequired;

  /// No description provided for @playerNameTooLong.
  ///
  /// In en, this message translates to:
  /// **'Use 30 characters or fewer'**
  String get playerNameTooLong;

  /// No description provided for @playerNameDuplicate.
  ///
  /// In en, this message translates to:
  /// **'A player with this name already exists'**
  String get playerNameDuplicate;

  /// No description provided for @playerNameChanged.
  ///
  /// In en, this message translates to:
  /// **'Name changed'**
  String get playerNameChanged;

  /// No description provided for @movePlayerToTeam.
  ///
  /// In en, this message translates to:
  /// **'Move to team…'**
  String get movePlayerToTeam;

  /// No description provided for @chooseTeam.
  ///
  /// In en, this message translates to:
  /// **'Choose a team'**
  String get chooseTeam;

  /// No description provided for @manualRosterChanged.
  ///
  /// In en, this message translates to:
  /// **'Roster changed manually'**
  String get manualRosterChanged;

  /// No description provided for @resetToOriginal.
  ///
  /// In en, this message translates to:
  /// **'Reset to original'**
  String get resetToOriginal;

  /// No description provided for @resetTeamsTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset team rosters?'**
  String get resetTeamsTitle;

  /// No description provided for @resetTeamsMessage.
  ///
  /// In en, this message translates to:
  /// **'All manual player moves will be undone.'**
  String get resetTeamsMessage;

  /// No description provided for @emptyTeamMoveDenied.
  ///
  /// In en, this message translates to:
  /// **'Each team must keep at least one player'**
  String get emptyTeamMoveDenied;

  /// No description provided for @playerMovedToTeam.
  ///
  /// In en, this message translates to:
  /// **'{player} moved to {team}'**
  String playerMovedToTeam(String player, String team);

  /// No description provided for @teamsReset.
  ///
  /// In en, this message translates to:
  /// **'Team rosters restored'**
  String get teamsReset;

  /// No description provided for @reshuffleManualChangesTitle.
  ///
  /// In en, this message translates to:
  /// **'Shuffle teams again?'**
  String get reshuffleManualChangesTitle;

  /// No description provided for @reshuffleManualChangesMessage.
  ///
  /// In en, this message translates to:
  /// **'Manual roster changes will be lost.'**
  String get reshuffleManualChangesMessage;

  /// No description provided for @draftScheduleResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset the current schedule?'**
  String get draftScheduleResetTitle;

  /// No description provided for @draftScheduleResetMessage.
  ///
  /// In en, this message translates to:
  /// **'The current schedule will be reset. Create it again after moving players.'**
  String get draftScheduleResetMessage;

  /// No description provided for @playerCountLabel.
  ///
  /// In en, this message translates to:
  /// **'Players: {count}'**
  String playerCountLabel(int count);

  /// No description provided for @teamStrengthLabel.
  ///
  /// In en, this message translates to:
  /// **'Strength total: {strength}'**
  String teamStrengthLabel(int strength);

  /// No description provided for @playerCountDifference.
  ///
  /// In en, this message translates to:
  /// **'Player count difference: {difference}'**
  String playerCountDifference(int difference);

  /// No description provided for @strengthDifference.
  ///
  /// In en, this message translates to:
  /// **'Strength difference: {difference}'**
  String strengthDifference(int difference);

  /// No description provided for @deletePlayerTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete player?'**
  String get deletePlayerTitle;

  /// No description provided for @deleteTierPlayerMessage.
  ///
  /// In en, this message translates to:
  /// **'Remove “{name}” from this tier?'**
  String deleteTierPlayerMessage(String name);

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @team.
  ///
  /// In en, this message translates to:
  /// **'Team'**
  String get team;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @scheduleSettings.
  ///
  /// In en, this message translates to:
  /// **'Schedule settings'**
  String get scheduleSettings;

  /// No description provided for @schedule.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get schedule;

  /// No description provided for @rounds.
  ///
  /// In en, this message translates to:
  /// **'Rounds'**
  String get rounds;

  /// No description provided for @fields.
  ///
  /// In en, this message translates to:
  /// **'Fields'**
  String get fields;

  /// No description provided for @requiredValue.
  ///
  /// In en, this message translates to:
  /// **'A value is required'**
  String get requiredValue;

  /// No description provided for @roundsRange.
  ///
  /// In en, this message translates to:
  /// **'From 1 to 10'**
  String get roundsRange;

  /// No description provided for @rangePrefix.
  ///
  /// In en, this message translates to:
  /// **'Range'**
  String get rangePrefix;

  /// No description provided for @maxFields.
  ///
  /// In en, this message translates to:
  /// **'Maximum'**
  String get maxFields;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @mixSchedule.
  ///
  /// In en, this message translates to:
  /// **'Shuffle schedule'**
  String get mixSchedule;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @game.
  ///
  /// In en, this message translates to:
  /// **'Game'**
  String get game;

  /// No description provided for @field.
  ///
  /// In en, this message translates to:
  /// **'Field'**
  String get field;

  /// No description provided for @games.
  ///
  /// In en, this message translates to:
  /// **'Games'**
  String get games;

  /// No description provided for @standings.
  ///
  /// In en, this message translates to:
  /// **'Standings'**
  String get standings;

  /// No description provided for @rosters.
  ///
  /// In en, this message translates to:
  /// **'Rosters'**
  String get rosters;

  /// No description provided for @playersCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{# player} other{# players}}'**
  String playersCount(int count);

  /// No description provided for @playerTier.
  ///
  /// In en, this message translates to:
  /// **'Tier {tier}'**
  String playerTier(int tier);

  /// No description provided for @player.
  ///
  /// In en, this message translates to:
  /// **'Player'**
  String get player;

  /// No description provided for @goals.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get goals;

  /// No description provided for @assists.
  ///
  /// In en, this message translates to:
  /// **'Assists'**
  String get assists;

  /// No description provided for @gamesPlayed.
  ///
  /// In en, this message translates to:
  /// **'GP'**
  String get gamesPlayed;

  /// No description provided for @topScorers.
  ///
  /// In en, this message translates to:
  /// **'Top 5 scorers'**
  String get topScorers;

  /// No description provided for @topAssisters.
  ///
  /// In en, this message translates to:
  /// **'Top 5 assisters'**
  String get topAssisters;

  /// No description provided for @showAll.
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get showAll;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @noPlayerStatistics.
  ///
  /// In en, this message translates to:
  /// **'No player statistics yet'**
  String get noPlayerStatistics;

  /// No description provided for @whoAssisted.
  ///
  /// In en, this message translates to:
  /// **'Assisted by'**
  String get whoAssisted;

  /// No description provided for @noAssistant.
  ///
  /// In en, this message translates to:
  /// **'No assist'**
  String get noAssistant;

  /// No description provided for @ownGoal.
  ///
  /// In en, this message translates to:
  /// **'Own goal'**
  String get ownGoal;

  /// No description provided for @ownGoalShort.
  ///
  /// In en, this message translates to:
  /// **'OG'**
  String get ownGoalShort;

  /// No description provided for @goalNumber.
  ///
  /// In en, this message translates to:
  /// **'Goal {number}'**
  String goalNumber(int number);

  /// No description provided for @submit.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get submit;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// No description provided for @savedSchedules.
  ///
  /// In en, this message translates to:
  /// **'Saved schedules'**
  String get savedSchedules;

  /// No description provided for @moreOptions.
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get moreOptions;

  /// No description provided for @savedSchedulesCount.
  ///
  /// In en, this message translates to:
  /// **'Saved schedules ({count})'**
  String savedSchedulesCount(int count);

  /// No description provided for @noSavedSchedules.
  ///
  /// In en, this message translates to:
  /// **'No saved schedules yet'**
  String get noSavedSchedules;

  /// No description provided for @scheduleName.
  ///
  /// In en, this message translates to:
  /// **'Schedule name'**
  String get scheduleName;

  /// No description provided for @defaultScheduleName.
  ///
  /// In en, this message translates to:
  /// **'Schedule {date}'**
  String defaultScheduleName(String date);

  /// No description provided for @nameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name'**
  String get nameRequired;

  /// No description provided for @nameTooLong.
  ///
  /// In en, this message translates to:
  /// **'Use 40 characters or fewer'**
  String get nameTooLong;

  /// No description provided for @nameAlreadyExists.
  ///
  /// In en, this message translates to:
  /// **'A schedule with this name already exists'**
  String get nameAlreadyExists;

  /// No description provided for @scheduleSaved.
  ///
  /// In en, this message translates to:
  /// **'Schedule saved'**
  String get scheduleSaved;

  /// No description provided for @scheduleSaveError.
  ///
  /// In en, this message translates to:
  /// **'Could not save schedule'**
  String get scheduleSaveError;

  /// No description provided for @scheduleLimitReached.
  ///
  /// In en, this message translates to:
  /// **'You have 50 saved schedules. Delete an older one to add another.'**
  String get scheduleLimitReached;

  /// No description provided for @partialSchedulesLoad.
  ///
  /// In en, this message translates to:
  /// **'Some schedules could not be loaded'**
  String get partialSchedulesLoad;

  /// No description provided for @newerSchedulesVersion.
  ///
  /// In en, this message translates to:
  /// **'Some schedules are from a newer app version and were kept unchanged.'**
  String get newerSchedulesVersion;

  /// No description provided for @renameSchedule.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get renameSchedule;

  /// No description provided for @deleteSchedule.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteSchedule;

  /// No description provided for @confirmDeleteScheduleTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete schedule?'**
  String get confirmDeleteScheduleTitle;

  /// No description provided for @confirmDeleteScheduleMessage.
  ///
  /// In en, this message translates to:
  /// **'This action cannot be undone.'**
  String get confirmDeleteScheduleMessage;

  /// No description provided for @scheduleDeleted.
  ///
  /// In en, this message translates to:
  /// **'Schedule deleted'**
  String get scheduleDeleted;

  /// No description provided for @savedScheduleStats.
  ///
  /// In en, this message translates to:
  /// **'{teams} teams · {games} games'**
  String savedScheduleStats(int teams, int games);

  /// No description provided for @playedProgress.
  ///
  /// In en, this message translates to:
  /// **'Played {played} of {total}'**
  String playedProgress(int played, int total);

  /// No description provided for @saveScheduleQuestion.
  ///
  /// In en, this message translates to:
  /// **'Save this schedule?'**
  String get saveScheduleQuestion;

  /// No description provided for @dontSave.
  ///
  /// In en, this message translates to:
  /// **'Don\'t save'**
  String get dontSave;

  /// No description provided for @replaceSavedScheduleTitle.
  ///
  /// In en, this message translates to:
  /// **'Replace saved schedule?'**
  String get replaceSavedScheduleTitle;

  /// No description provided for @replaceSavedScheduleMessage.
  ///
  /// In en, this message translates to:
  /// **'The saved schedule and its results will be replaced.'**
  String get replaceSavedScheduleMessage;

  /// No description provided for @scheduleLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load schedules'**
  String get scheduleLoadError;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @resetResultsTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset results?'**
  String get resetResultsTitle;

  /// No description provided for @resetResultsMessage.
  ///
  /// In en, this message translates to:
  /// **'Results and the standings table will be reset.'**
  String get resetResultsMessage;

  /// No description provided for @addGoalTeam.
  ///
  /// In en, this message translates to:
  /// **'Add a goal for {teamName}'**
  String addGoalTeam(String teamName);

  /// No description provided for @removeGoalTeam.
  ///
  /// In en, this message translates to:
  /// **'Remove a goal for {teamName}'**
  String removeGoalTeam(String teamName);

  /// No description provided for @teamNumber.
  ///
  /// In en, this message translates to:
  /// **'Team {number}'**
  String teamNumber(int number);

  /// No description provided for @playedZeroZero.
  ///
  /// In en, this message translates to:
  /// **'Played 0:0'**
  String get playedZeroZero;

  /// No description provided for @resetPlayed.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get resetPlayed;

  /// No description provided for @whoScoredTitle.
  ///
  /// In en, this message translates to:
  /// **'Who scored?'**
  String get whoScoredTitle;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @deleteGoal.
  ///
  /// In en, this message translates to:
  /// **'Delete goal'**
  String get deleteGoal;

  /// No description provided for @goalRemoved.
  ///
  /// In en, this message translates to:
  /// **'Goal removed'**
  String get goalRemoved;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @authorNotSpecified.
  ///
  /// In en, this message translates to:
  /// **'Author not specified'**
  String get authorNotSpecified;

  /// No description provided for @assistLine.
  ///
  /// In en, this message translates to:
  /// **'Assist: {name}'**
  String assistLine(String name);

  /// No description provided for @gameScoreShare.
  ///
  /// In en, this message translates to:
  /// **'{game} {number}: {teamA} {scoreA}:{scoreB} {teamB}'**
  String gameScoreShare(
    String game,
    int number,
    String teamA,
    int scoreA,
    int scoreB,
    String teamB,
  );

  /// No description provided for @goalShareLine.
  ///
  /// In en, this message translates to:
  /// **'⚽ {scorer} — {team}'**
  String goalShareLine(String scorer, String team);

  /// No description provided for @goalShareWithAssist.
  ///
  /// In en, this message translates to:
  /// **'⚽ {scorer} (assist: {assistant}) — {team}'**
  String goalShareWithAssist(String scorer, String assistant, String team);

  /// No description provided for @standingShareLine.
  ///
  /// In en, this message translates to:
  /// **'{place}. {team} · P {played}, W {wins}, D {draws}, L {losses}, GD {goalDifference}, Pts {points}'**
  String standingShareLine(
    int place,
    String team,
    int played,
    int wins,
    int draws,
    int losses,
    int goalDifference,
    int points,
  );

  /// No description provided for @draw.
  ///
  /// In en, this message translates to:
  /// **'Draw'**
  String get draw;

  /// No description provided for @winner.
  ///
  /// In en, this message translates to:
  /// **'Winner: {team}'**
  String winner(String team);

  /// No description provided for @teamWeightsTitle.
  ///
  /// In en, this message translates to:
  /// **'Tier weights'**
  String get teamWeightsTitle;

  /// No description provided for @resetWeights.
  ///
  /// In en, this message translates to:
  /// **'Reset weights'**
  String get resetWeights;

  /// No description provided for @finishEditingTier.
  ///
  /// In en, this message translates to:
  /// **'Finish editing'**
  String get finishEditingTier;

  /// No description provided for @removePlayerFromTier.
  ///
  /// In en, this message translates to:
  /// **'Remove player from tier'**
  String get removePlayerFromTier;

  /// No description provided for @newPlayerNameHint.
  ///
  /// In en, this message translates to:
  /// **'New player name'**
  String get newPlayerNameHint;

  /// No description provided for @addPlayer.
  ///
  /// In en, this message translates to:
  /// **'Add player'**
  String get addPlayer;

  /// No description provided for @teamCountRangeError.
  ///
  /// In en, this message translates to:
  /// **'Team count must be from 2 to {max}.'**
  String teamCountRangeError(int max);

  /// No description provided for @duplicatePlayerNamesError.
  ///
  /// In en, this message translates to:
  /// **'Player names must be unique.'**
  String get duplicatePlayerNamesError;

  /// No description provided for @tierModeNoList.
  ///
  /// In en, this message translates to:
  /// **'Choose a tier list or load a .tiers file.'**
  String get tierModeNoList;

  /// No description provided for @renameTeamTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename team'**
  String get renameTeamTitle;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @teamNameEmpty.
  ///
  /// In en, this message translates to:
  /// **'Team name cannot be empty'**
  String get teamNameEmpty;

  /// No description provided for @teamNameTooLong.
  ///
  /// In en, this message translates to:
  /// **'Use {max} characters or fewer'**
  String teamNameTooLong(int max);

  /// No description provided for @teamNameDuplicate.
  ///
  /// In en, this message translates to:
  /// **'This name is already in use'**
  String get teamNameDuplicate;

  /// No description provided for @teamNameInvalidChar.
  ///
  /// In en, this message translates to:
  /// **'Unsupported character'**
  String get teamNameInvalidChar;

  /// No description provided for @playersTitle.
  ///
  /// In en, this message translates to:
  /// **'Players'**
  String get playersTitle;

  /// No description provided for @playersListLabel.
  ///
  /// In en, this message translates to:
  /// **'Player list'**
  String get playersListLabel;

  /// No description provided for @playersListHint.
  ///
  /// In en, this message translates to:
  /// **'One player per line\nCommas and semicolons are also allowed'**
  String get playersListHint;

  /// No description provided for @loadFromFile.
  ///
  /// In en, this message translates to:
  /// **'Load from file'**
  String get loadFromFile;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get loading;

  /// No description provided for @split.
  ///
  /// In en, this message translates to:
  /// **'Split'**
  String get split;

  /// No description provided for @fileReadError.
  ///
  /// In en, this message translates to:
  /// **'The file could not be read.'**
  String get fileReadError;

  /// No description provided for @textFileLoadError.
  ///
  /// In en, this message translates to:
  /// **'The file could not be loaded. Choose a UTF-8 text file.'**
  String get textFileLoadError;

  /// No description provided for @noPlayersError.
  ///
  /// In en, this message translates to:
  /// **'Add at least one player.'**
  String get noPlayersError;

  /// No description provided for @duplicatePlayersError.
  ///
  /// In en, this message translates to:
  /// **'Duplicate names: {names}'**
  String duplicatePlayersError(String names);

  /// No description provided for @resultTitle.
  ///
  /// In en, this message translates to:
  /// **'Result'**
  String get resultTitle;

  /// No description provided for @resultCopied.
  ///
  /// In en, this message translates to:
  /// **'Result copied'**
  String get resultCopied;

  /// No description provided for @nameTeamsByColor.
  ///
  /// In en, this message translates to:
  /// **'Name teams by color'**
  String get nameTeamsByColor;

  /// No description provided for @reshuffleTeams.
  ///
  /// In en, this message translates to:
  /// **'Shuffle again'**
  String get reshuffleTeams;

  /// No description provided for @createSchedule.
  ///
  /// In en, this message translates to:
  /// **'Create schedule'**
  String get createSchedule;

  /// No description provided for @copyError.
  ///
  /// In en, this message translates to:
  /// **'Could not copy'**
  String get copyError;

  /// No description provided for @shareError.
  ///
  /// In en, this message translates to:
  /// **'Could not share'**
  String get shareError;

  /// No description provided for @rename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get rename;

  /// No description provided for @chooseTeamColor.
  ///
  /// In en, this message translates to:
  /// **'Choose team color'**
  String get chooseTeamColor;

  /// No description provided for @redoAction.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get redoAction;

  /// No description provided for @tierListCopied.
  ///
  /// In en, this message translates to:
  /// **'Tier list copied'**
  String get tierListCopied;

  /// No description provided for @leaveWithoutSaving.
  ///
  /// In en, this message translates to:
  /// **'Close without saving'**
  String get leaveWithoutSaving;

  /// No description provided for @leaveWithoutSavingMessage.
  ///
  /// In en, this message translates to:
  /// **'The changes were not saved. Close the editor anyway?'**
  String get leaveWithoutSavingMessage;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
