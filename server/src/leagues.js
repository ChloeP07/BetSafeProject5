// The leagues BetSafe follows. Each has two outcomes per game (no draws), which
// is what the two-team pick screen supports.
export const LEAGUES = {
  nfl: { name: 'NFL', espnPath: 'football/nfl' },
  nba: { name: 'NBA', espnPath: 'basketball/nba' },
  nhl: { name: 'NHL', espnPath: 'hockey/nhl' },
  mlb: { name: 'MLB', espnPath: 'baseball/mlb' },
  ncaaf: { name: 'College football', espnPath: 'football/college-football', group: '80' },
  ncaam: { name: 'College men’s basketball', espnPath: 'basketball/mens-college-basketball', group: '50' },
  ncaaw: { name: 'College women’s basketball', espnPath: 'basketball/womens-college-basketball', group: '50' },
};

export const LEAGUE_IDS = Object.keys(LEAGUES);
