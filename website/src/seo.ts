/**
 * Per-page SEO data — the single source for titles, descriptions, canonical
 * URLs, social tags and structured data.
 *
 * Two consumers read it:
 *  - the browser (src/seo-head.ts) updates <head> on every route change
 *  - the build (vite.config.ts) writes one HTML file per page with these tags
 *    already in place, plus sitemap.xml and robots.txt
 *
 * Keep this file free of `import.meta.env` and DOM access so both can use it.
 */
import { blogPosts } from './data/blogPosts'
import { LATEST_RELEASE_DATE } from './site'

export interface SeoContext {
  /** Public origin, no trailing slash, e.g. https://eyebreak2.web.app */
  siteUrl: string
  appVersion: string
}

export interface PageSeo {
  /** Route path without trailing slash ('/' for home). */
  path: string
  title: string
  description: string
  /** Shorter copy for link previews; falls back to `description`. */
  socialDescription?: string
  type: 'website' | 'article'
  /** Pages that must stay out of search results (404). */
  noindex?: boolean
  /** Last meaningful content change, YYYY-MM-DD. Used in the sitemap. */
  lastmod?: string
  article?: { publishedTime: string; section: string }
  jsonLd?: Record<string, unknown>[]
}

export interface HeadTag {
  tag: 'meta' | 'link' | 'script'
  attrs: Record<string, string>
  text?: string
}

const SITE_NAME = 'EyeBreak'
const HOME_TITLE = 'EyeBreak - Your Eyes Deserve a Break | Free macOS Eye Care App'
const OG_IMAGE = { path: '/og-image.png', width: '1024', height: '1024', type: 'image/png' }
const INDEX_ROBOTS = 'index, follow, max-image-preview:large, max-snippet:-1, max-video-preview:-1'

export const normalizeSiteUrl = (url: string): string => url.trim().replace(/\/+$/, '')

/** '/blog/' -> '/blog', '/blog/index.html' -> '/blog', '' -> '/' */
export const normalizePath = (path: string): string => {
  const clean = (path.split(/[?#]/)[0] ?? '').replace(/\/index\.html$/, '').replace(/\/+$/, '')
  return clean === '' ? '/' : clean
}

export const pageUrl = (path: string, ctx: SeoContext): string =>
  `${normalizeSiteUrl(ctx.siteUrl)}${path === '/' ? '/' : path}`

const organization = (ctx: SeoContext) => ({
  '@type': 'Organization',
  name: SITE_NAME,
  url: pageUrl('/', ctx),
  logo: { '@type': 'ImageObject', url: pageUrl('/app-icon.png', ctx) }
})

const breadcrumbs = (ctx: SeoContext, trail: { name: string; path: string }[]) => ({
  '@context': 'https://schema.org',
  '@type': 'BreadcrumbList',
  itemListElement: trail.map((item, index) => ({
    '@type': 'ListItem',
    position: index + 1,
    name: item.name,
    item: pageUrl(item.path, ctx)
  }))
})

const homePage = (ctx: SeoContext): PageSeo => ({
  path: '/',
  title: HOME_TITLE,
  description:
    'Protect your eyes with EyeBreak - a free macOS app featuring the 20-20-20 rule, smart work schedules, water reminders, and beautiful themes. Reduce digital eye strain naturally. Open source & privacy-first.',
  socialDescription:
    'Protect your eyes with smart break reminders, hydration alerts, and beautiful themes. Free macOS app for healthier screen time. Works with your schedule automatically.',
  type: 'website',
  lastmod: LATEST_RELEASE_DATE,
  jsonLd: [
    {
      '@context': 'https://schema.org',
      '@type': 'WebSite',
      name: SITE_NAME,
      url: pageUrl('/', ctx)
    },
    {
      '@context': 'https://schema.org',
      '@type': 'SoftwareApplication',
      name: SITE_NAME,
      url: pageUrl('/', ctx),
      operatingSystem: 'macOS 14.0+',
      applicationCategory: 'HealthApplication',
      offers: { '@type': 'Offer', price: '0', priceCurrency: 'USD' },
      description:
        'A minimalistic macOS app that helps reduce digital eye strain with the 20-20-20 rule, smart hydration reminders, and beautiful customizable themes.',
      image: pageUrl(OG_IMAGE.path, ctx),
      softwareVersion: ctx.appVersion,
      datePublished: '2024-01-15',
      dateModified: LATEST_RELEASE_DATE,
      author: organization(ctx),
      downloadUrl: 'https://github.com/cheat2001/eyebreak/releases/latest',
      license: 'https://opensource.org/licenses/MIT'
    }
  ]
})

const releasesPage = (ctx: SeoContext): PageSeo => ({
  path: '/releases',
  title: `EyeBreak Release Notes - What's New in v${ctx.appVersion}`,
  description:
    'Release notes for every version of EyeBreak for macOS: new features, improvements and bug fixes, starting with the latest release.',
  type: 'website',
  lastmod: LATEST_RELEASE_DATE,
  jsonLd: [breadcrumbs(ctx, [{ name: 'Home', path: '/' }, { name: 'Releases', path: '/releases' }])]
})

const privacyPage = (ctx: SeoContext): PageSeo => ({
  path: '/privacy',
  title: 'Privacy Policy | EyeBreak',
  description:
    'How EyeBreak handles your data: the free, open-source macOS eye care app keeps your settings on your Mac and has no accounts, analytics or tracking.',
  type: 'website',
  lastmod: '2025-11-18',
  jsonLd: [breadcrumbs(ctx, [{ name: 'Home', path: '/' }, { name: 'Privacy Policy', path: '/privacy' }])]
})

const blogIndexPage = (ctx: SeoContext): PageSeo => ({
  path: '/blog',
  title: 'Eye Health Blog | EyeBreak - Tips for Healthier Screen Time',
  description:
    'Discover expert tips on eye health, the 20-20-20 rule, blue light protection, and digital wellness. Learn how to protect your eyes while working on screens.',
  type: 'website',
  lastmod: blogPosts.map((post) => post.dateISO).sort().pop(),
  jsonLd: [breadcrumbs(ctx, [{ name: 'Home', path: '/' }, { name: 'Blog', path: '/blog' }])]
})

const blogPostPages = (ctx: SeoContext): PageSeo[] =>
  blogPosts.map((post) => {
    const path = `/blog/${post.slug}`
    return {
      path,
      title: `${post.title} | EyeBreak Blog`,
      description: post.excerpt,
      type: 'article',
      lastmod: post.dateISO,
      article: { publishedTime: post.dateISO, section: post.category },
      jsonLd: [
        {
          '@context': 'https://schema.org',
          '@type': 'Article',
          headline: post.title,
          description: post.excerpt,
          datePublished: post.dateISO,
          dateModified: post.dateISO,
          author: organization(ctx),
          publisher: organization(ctx),
          mainEntityOfPage: { '@type': 'WebPage', '@id': pageUrl(path, ctx) },
          articleSection: post.category,
          image: pageUrl(OG_IMAGE.path, ctx)
        },
        breadcrumbs(ctx, [
          { name: 'Home', path: '/' },
          { name: 'Blog', path: '/blog' },
          { name: post.title, path }
        ])
      ]
    }
  })

/** Every page that should appear in search results (and in the sitemap). */
export const getIndexablePages = (ctx: SeoContext): PageSeo[] => [
  homePage(ctx),
  releasesPage(ctx),
  privacyPage(ctx),
  blogIndexPage(ctx),
  ...blogPostPages(ctx)
]

export const getNotFoundPage = (path = '/404'): PageSeo => ({
  path,
  title: 'Page Not Found | EyeBreak',
  description: 'The page you are looking for does not exist or has moved.',
  type: 'website',
  noindex: true
})

/** SEO data for a route path; unknown paths get the noindex 404 entry. */
export const getPageSeo = (path: string, ctx: SeoContext): PageSeo => {
  const normalized = normalizePath(path)
  return getIndexablePages(ctx).find((page) => page.path === normalized) ?? getNotFoundPage(normalized)
}

/** The route-specific <head> tags for a page (everything except <title>). */
export const buildHeadTags = (page: PageSeo, ctx: SeoContext): HeadTag[] => {
  const url = pageUrl(page.path, ctx)
  const image = pageUrl(OG_IMAGE.path, ctx)
  const social = page.socialDescription ?? page.description
  const meta = (name: string, content: string): HeadTag => ({ tag: 'meta', attrs: { name, content } })
  const property = (name: string, content: string): HeadTag => ({ tag: 'meta', attrs: { property: name, content } })

  const tags: HeadTag[] = [
    meta('description', page.description),
    meta('robots', page.noindex ? 'noindex, follow' : INDEX_ROBOTS)
  ]

  // A 404 has no canonical URL and nothing worth sharing.
  if (page.noindex) return tags

  tags.push(
    { tag: 'link', attrs: { rel: 'canonical', href: url } },
    property('og:type', page.type),
    property('og:url', url),
    property('og:site_name', SITE_NAME),
    property('og:title', page.title),
    property('og:description', social),
    property('og:image', image),
    property('og:image:type', OG_IMAGE.type),
    property('og:image:width', OG_IMAGE.width),
    property('og:image:height', OG_IMAGE.height),
    property('og:image:alt', 'EyeBreak App - Eye Care for macOS'),
    property('og:locale', 'en_US'),
    meta('twitter:card', 'summary_large_image'),
    meta('twitter:title', page.title),
    meta('twitter:description', social),
    meta('twitter:image', image),
    meta('twitter:image:alt', 'EyeBreak App - Eye Care for macOS')
  )

  if (page.article) {
    tags.push(
      property('article:published_time', page.article.publishedTime),
      property('article:section', page.article.section)
    )
  }

  for (const schema of page.jsonLd ?? []) {
    tags.push({ tag: 'script', attrs: { type: 'application/ld+json' }, text: JSON.stringify(schema) })
  }

  return tags
}

const escapeHtml = (value: string): string =>
  value.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;')

/** Serialises a page's <title> and head tags to HTML. Build-time only. */
export const renderHeadHtml = (page: PageSeo, ctx: SeoContext, indent = '    '): string => {
  const lines = [`<title>${escapeHtml(page.title)}</title>`]

  for (const { tag, attrs, text } of buildHeadTags(page, ctx)) {
    const attributes = Object.entries({ ...attrs, 'data-seo': '' })
      .map(([key, value]) => (value === '' ? key : `${key}="${escapeHtml(value)}"`))
      .join(' ')

    lines.push(
      tag === 'script'
        ? // "<" must not appear raw inside an inline script
          `<script ${attributes}>${(text ?? '').replace(/</g, '\\u003c')}</script>`
        : `<${tag} ${attributes} />`
    )
  }

  return lines.join(`\n${indent}`)
}

export const renderSitemap = (ctx: SeoContext): string => {
  const entries = getIndexablePages(ctx).map((page) =>
    [
      '  <url>',
      `    <loc>${escapeHtml(pageUrl(page.path, ctx))}</loc>`,
      ...(page.lastmod ? [`    <lastmod>${page.lastmod}</lastmod>`] : []),
      '  </url>'
    ].join('\n')
  )

  return [
    '<?xml version="1.0" encoding="UTF-8"?>',
    '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">',
    ...entries,
    '</urlset>',
    ''
  ].join('\n')
}

export const renderRobots = (ctx: SeoContext): string =>
  ['User-agent: *', 'Allow: /', '', `Sitemap: ${pageUrl('/sitemap.xml', ctx)}`, ''].join('\n')
