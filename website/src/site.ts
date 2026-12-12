/**
 * Site-wide constants shared by the app (src/config.ts) and the build
 * (vite.config.ts). Keep this file free of `import.meta.env` and DOM access
 * so it can be imported from both.
 */

/** Public origin of the website. Override with VITE_SITE_URL when the domain changes. */
export const DEFAULT_SITE_URL = 'https://eyebreak2.web.app'

/** Latest released app version. Override with VITE_APP_VERSION. */
export const DEFAULT_APP_VERSION = '2.5.1'

/** Publish date of the latest release (YYYY-MM-DD). */
export const LATEST_RELEASE_DATE = '2026-12-12'
