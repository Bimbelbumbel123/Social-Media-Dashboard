/**
 * The OAuth "Connect" links go straight to the Rails backend (the browser is
 * redirected to the platform and back). API calls use relative /api URLs,
 * which the dev server proxies to the backend (see proxy.conf.json).
 */
export const BACKEND_URL = 'http://localhost:3001';
