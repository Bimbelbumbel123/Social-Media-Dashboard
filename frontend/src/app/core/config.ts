/**
 * The OAuth "Connect" links and the API calls both use relative URLs
 * (/auth/..., /api/...), which the dev server proxies to the Rails backend
 * (see proxy.conf.json). Everything runs on one origin, so the login cookie
 * and the OAuth state also work behind an HTTPS tunnel (ngrok etc.), which
 * Instagram and TikTok require.
 */
export const BACKEND_URL = '';
