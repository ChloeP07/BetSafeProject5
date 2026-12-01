// The leagues BetSafe follows. Each has two outcomes per game (no draws), which
// is what the two-team pick screen supports.
export const LEAGUES = {
  nfl: { name: 'NFL', espnPath: 'football/nfl' },
  nba: { name: 'NBA', espnPath: 'basketball/nba' },
  nhl: { name: 'NHL', espnPath: 'hockey/nhl' },
  mlb: { name: 'MLB', espnPath: 'baseball/mlb' },
};

export const LEAGUE_IDS = Object.keys(LEAGUES);
