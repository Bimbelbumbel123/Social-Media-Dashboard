const compact = new Intl.NumberFormat('en', { notation: 'compact', maximumFractionDigits: 1 });
const full = new Intl.NumberFormat('en');

/** 12.4K style numbers for tiles, full numbers for tooltips and tables. */
export function compactNumber(value: number | null | undefined): string {
  return value == null ? '–' : compact.format(value);
}

export function fullNumber(value: number | null | undefined): string {
  return value == null ? '–' : full.format(value);
}

export function platformIcon(key: string): string {
  return `https://cdn.simpleicons.org/${key}`;
}

/** What "posts" means on each platform. */
export const POSTS_LABEL: Record<string, string> = {
  youtube: 'Videos',
  instagram: 'Posts',
  tiktok: 'Videos',
  twitch: 'VODs',
  github: 'Repos',
};
