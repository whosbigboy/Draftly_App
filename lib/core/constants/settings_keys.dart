const settingsThemeModeKey = 'settings.themeMode';
const settingsLocaleKey = 'settings.locale';
const savedSchedulesKey = 'draftly_saved_schedules';
const tierListsKey = 'draftly_tier_lists';
const nameTeamsByColorKey = 'name_teams_by_color';
const scheduleRoundsKey = 'schedule_rounds';
const scheduleFieldsKey = 'schedule_fields';
const tierWeightKeyPrefix = 'tier_weight_';

String tierWeightKey(int tier) => '$tierWeightKeyPrefix$tier';
