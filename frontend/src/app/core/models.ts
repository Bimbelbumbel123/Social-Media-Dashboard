export type PlatformKey = 'youtube' | 'instagram' | 'tiktok' | 'twitch' | 'github';

export interface User {
  id: number;
  name: string | null;
  email: string;
}

export interface PlatformInfo {
  key: PlatformKey;
  name: string;
  color: string;
  connect_path: string;
  configured: boolean;
  connected_accounts: number;
}

export interface HistoryPoint {
  date: string;
  followers: number | null;
  likes: number | null;
  views: number | null;
  posts: number | null;
}

export interface DashboardAccount {
  id: number;
  platform: PlatformKey;
  platform_name: string;
  color: string;
  username: string;
  display_name: string | null;
  avatar_url: string | null;
  profile_url: string | null;
  followers: number | null;
  likes: number | null;
  views: number | null;
  posts: number | null;
  growth: number | null;
  last_synced_at: string | null;
  last_sync_error: string | null;
  history: HistoryPoint[];
}

export interface DashboardTotals {
  accounts: number;
  followers: number;
  likes: number;
  views: number;
  posts: number;
  average_growth: number | null;
}

export interface DashboardData {
  user: User;
  days: number;
  platforms: PlatformInfo[];
  accounts: DashboardAccount[];
  totals: DashboardTotals;
}

export interface SyncResult {
  synced: number;
  failed: number;
}
