const fs = require('node:fs');
const tmp = process.env.RUNTIME_DIRECTORY;
if (!tmp) throw Error('Use lab-browser');
process.env.TMPDIR = tmp;
const { chromium } = require('playwright-core');

async function run(target = '-', size = '1280x800', output) {
  if (!/^\d{1,4}x\d{1,4}$/.test(size)) throw Error('Expected WIDTHxHEIGHT');
  const [width, height] = size.split('x').map(Number);
  const mobile = width <= 600;
  const script = target === '-' ? fs.readFileSync(0, 'utf8') : null;
  const browser = await chromium.launch({
    executablePath: '/usr/bin/google-chrome', chromiumSandbox: true,
    env: { HOME: tmp, TMPDIR: tmp, PATH: '/usr/bin:/bin', LANG: 'C.UTF-8' }
  });
  try {
    const context = await browser.newContext({
      viewport: { width, height }, isMobile: mobile, hasTouch: mobile,
      ...(mobile && { userAgent:
        `Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/${browser.version().split('.')[0]}.0.0.0 Mobile Safari/537.36` })
    });
    context.setDefaultTimeout(15000);
    let count = 0;
    function report(...fields) {
      if (++count <= 30) console.error(...fields);
      if (count === 31) console.error('Further diagnostics suppressed');
    }
    context.on('console', msg => {
      if (msg.type() === 'error') report('console.error', 'line', msg.location().lineNumber);
    });
    context.on('weberror', e => report('page error', e.error().name));
    context.on('response', r => {
      if (r.status() >= 400) report('HTTP', r.status(), r.request().resourceType());
    });
    context.on('requestfailed', r => report('failed', r.resourceType(), r.failure()?.errorText));
    const page = await context.newPage();
    const shot = path => page.screenshot({ path });
    if (script !== null) {
      const AsyncFunction = (async () => {}).constructor;
      await new AsyncFunction('page', 'context', 'browser', 'shot', script)(page, context, browser, shot);
    } else {
      const response = await page.goto(target);
      console.log(response?.status(), size);
      if (output) await shot(output);
    }
    await context.close();
  } finally {
    await browser.close();
  }
}
run(...process.argv.slice(2)).catch(error => {
  console.error(error.message.split('\n')[0].replace(/https?:\/\/\S+/g, '[URL]'));
  process.exitCode = 1;
});
