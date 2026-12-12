import { mkdirSync, readFileSync, writeFileSync } from 'node:fs'
import { dirname, resolve } from 'node:path'
import { defineConfig, loadEnv, type Plugin } from 'vite'
import vue from '@vitejs/plugin-vue'
import {
  getIndexablePages,
  getNotFoundPage,
  getPageSeo,
  normalizeSiteUrl,
  renderHeadHtml,
  renderRobots,
  renderSitemap,
  type PageSeo,
  type SeoContext
} from './src/seo'
import { DEFAULT_APP_VERSION, DEFAULT_SITE_URL } from './src/site'

const SEO_MARKER = '<!--seo-head-->'
const SEO_BLOCK = /<!--seo:start-->[\s\S]*?<!--seo:end-->/

/**
 * Gives every page its own HTML file with the right <head>.
 *
 * The site is a single-page app, so without this every URL would be served the
 * home page's title, description and canonical URL - and link previews
 * (Telegram, Slack, Facebook), which do not run JavaScript, would show the
 * home page for every link. The page body is still rendered in the browser.
 *
 * Output, all derived from src/seo.ts:
 *   index.html               home
 *   <route>/index.html       one per indexable page
 *   404.html                 noindex shell; Firebase serves it with a real 404
 *   sitemap.xml, robots.txt
 */
const seo = (ctx: SeoContext): Plugin => {
  let outDir = ''

  const block = (page: PageSeo) => `<!--seo:start-->\n    ${renderHeadHtml(page, ctx)}\n    <!--seo:end-->`

  const write = (file: string, content: string) => {
    const target = resolve(outDir, file)
    mkdirSync(dirname(target), { recursive: true })
    writeFileSync(target, content)
  }

  return {
    name: 'eyebreak-seo',

    configResolved(config) {
      outDir = resolve(config.root, config.build.outDir)
    },

    transformIndexHtml(html) {
      if (!html.includes(SEO_MARKER)) {
        throw new Error(`index.html is missing the ${SEO_MARKER} marker`)
      }
      return html.replace(SEO_MARKER, () => block(getPageSeo('/', ctx)))
    },

    writeBundle() {
      const shell = readFileSync(resolve(outDir, 'index.html'), 'utf8')
      const pageHtml = (page: PageSeo) => shell.replace(SEO_BLOCK, () => block(page))

      for (const page of getIndexablePages(ctx)) {
        if (page.path !== '/') write(`${page.path.slice(1)}/index.html`, pageHtml(page))
      }

      write('404.html', pageHtml(getNotFoundPage()))
      write('sitemap.xml', renderSitemap(ctx))
      write('robots.txt', renderRobots(ctx))
    }
  }
}

// https://vite.dev/config/
export default defineConfig(({ mode }) => {
  const env = loadEnv(mode, process.cwd(), 'VITE_')

  return {
    plugins: [
      vue(),
      seo({
        siteUrl: normalizeSiteUrl(env.VITE_SITE_URL || DEFAULT_SITE_URL),
        appVersion: env.VITE_APP_VERSION || DEFAULT_APP_VERSION
      })
    ]
  }
})
