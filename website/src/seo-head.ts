import { config } from './config'
import { buildHeadTags, getPageSeo } from './seo'

/**
 * Points <head> at the page for `path`: title, description, canonical URL,
 * social tags and structured data. Called on every route change.
 *
 * Route-specific tags carry a `data-seo` attribute (the prerendered HTML
 * ships with them too), so swapping pages is "remove those, add the new set".
 */
export const applySeo = (path: string): void => {
  const ctx = { siteUrl: config.site.url, appVersion: config.app.version }
  const page = getPageSeo(path, ctx)

  document.title = page.title
  document.head.querySelectorAll('[data-seo]').forEach((element) => element.remove())

  for (const { tag, attrs, text } of buildHeadTags(page, ctx)) {
    const element = document.createElement(tag)
    for (const [name, value] of Object.entries(attrs)) element.setAttribute(name, value)
    element.setAttribute('data-seo', '')
    if (text) element.textContent = text
    document.head.appendChild(element)
  }
}
