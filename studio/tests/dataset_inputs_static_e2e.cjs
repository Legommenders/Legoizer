// Optional Pages regression: STUDIO_URL, PLAYWRIGHT_CORE and CHROME_PATH.
const path = require('node:path');
const assert = require('node:assert/strict');
const { chromium } = require(process.env.PLAYWRIGHT_CORE || path.resolve(__dirname, '../frontend/node_modules/playwright'));
const url = process.env.STUDIO_URL || 'http://127.0.0.1:18763';
(async () => {
  const browser = await chromium.launch({ headless: true, executablePath: process.env.CHROME_PATH || undefined, args: ['--no-sandbox'] });
  try {
    const page = await browser.newPage({ viewport: { width: 1680, height: 1050 } });
    const errors = [];
    page.on('pageerror', error => errors.push(String(error)));
    const catalog = await (await page.request.get(`${url}/catalog.json`)).json();
    const graph = catalog.templates.find(t => t.graph?.nodes.some(n => n.component === 'item.cnn')).graph;
    const dataset = graph.nodes.find(n => n.component.startsWith('dataset.'));
    await page.addInitScript(graph => {
      localStorage.setItem('legommenders-studio:welcome-seen', 'true');
      localStorage.setItem('studio-language', 'en');
      if (!localStorage.getItem('legommenders-studio:graph:v1')) localStorage.setItem('legommenders-studio:graph:v1', JSON.stringify(graph));
    }, graph);
    await page.goto(url, { waitUntil: 'networkidle' });
    const selectDataset = async () => {
      const config = page.getByRole('button', { name: /Data flow.*Config/i });
      if (await config.count()) await config.click();
      await page.locator(`.react-flow__node[data-id="${dataset.id}"]`).click();
    };
    await selectDataset();
    const section = page.locator('aside [data-property-parameter="item_inputs"]');
    const add = section.getByRole('button', { name: 'Add column', exact: true });
    const save = section.getByRole('button', { name: 'Save inputs', exact: true });
    await add.waitFor();
    assert.equal(await add.isEnabled(), true);
    const count = await section.locator('select').count();
    await add.click();
    assert.equal(await section.locator('select').count(), count + 1);
    const column = await section.locator('select').last().inputValue();
    await section.locator('input[type="number"]').last().fill('17');
    assert.equal(await save.isEnabled(), true);
    await save.click();
    await page.locator('button[data-tip="Save (Ctrl+S)"]').click();
    await page.waitForFunction(({ id, column }) => {
      const graph = JSON.parse(localStorage.getItem('legommenders-studio:graph:v1'));
      return graph.nodes.find(n => n.id === id).params.item_inputs?.some(row => row.column === column && row.truncate === 17);
    }, { id: dataset.id, column });
    await page.reload({ waitUntil: 'networkidle' });
    await selectDataset();
    await section.locator('select').last().waitFor();
    assert.equal(await section.locator('select').count(), count + 1);
    assert.equal(await section.locator('select').last().inputValue(), column);
    assert.equal(await section.locator('input[type="number"]').last().inputValue(), '17');
    assert.deepEqual(errors, []);
    console.log('PASS static dataset: add column, save inputs, save project, reload and restore');
  } finally { await browser.close(); }
})().catch(error => { console.error(error); process.exitCode = 1; });
