// Dated per-model rates in USD per million tokens. Update the date with the rates.
// Cache write is the 5-minute rate (1.25x input).

export const PRICE_TABLE = {
  date: '2026-11-26',
  source: 'Anthropic Claude API pricing (claude-api skill, cached 2026-11-03)',
  models: {
    'claude-opus-5-5': { input: 4, cacheWrite: 5, cacheRead: 0.2, output: 20 },
    'claude-sonnet-5-5': { input: 2, cacheWrite: 2.5, cacheRead: 0.1, output: 10 },
    'claude-haiku-5-5': { input: 0.1, cacheWrite: 0.125, cacheRead: 0.01, output: 0.5 },
  },
};
