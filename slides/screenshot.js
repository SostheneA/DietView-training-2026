// Headless Chromium screenshot of a local HTML file (used by make_figures.R).
// Usage: node screenshot.js <html> <out.png> <width> <height> [js-to-run] [selector] [wait_ms]
// Needs the Playwright Node module (NODE_PATH pointing at the global modules)
// and a Chromium build (PLAYWRIGHT_BROWSERS_PATH).
const { chromium } = require('playwright');
(async () => {
  const [html, out, w, h, js, sel, wait] = process.argv.slice(2);
  // CHROME_PATH: use an installed Chrome/Chromium instead of Playwright's own build
  const browser = await chromium.launch(process.env.CHROME_PATH ? { executablePath: process.env.CHROME_PATH } : {});
  const page = await browser.newPage({ viewport: { width: +w, height: +h }, deviceScaleFactor: 2 });
  const url = html.startsWith('http') ? html : 'file://' + require('path').resolve(html);
  await page.goto(url, { waitUntil: 'load', timeout: 120000 });
  await page.waitForTimeout(+(wait || 2500));
  if (js && js !== '-') { await page.evaluate(js); await page.waitForTimeout(+(wait || 2500)); }
  if (sel && sel !== '-') {
    await page.locator(sel).first().screenshot({ path: out });
  } else {
    await page.screenshot({ path: out });
  }
  await browser.close();
})().catch(e => { console.error(e); process.exit(1); });
