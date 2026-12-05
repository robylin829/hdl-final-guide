const revision = new URL(import.meta.url).search;
const supportUrl = new URL('./simulation-io.sv' + revision, import.meta.url);

async function readText(url) {
  const response = await fetch(url);
  if (!response.ok) throw new Error(`HTTP ${response.status} · ${url.pathname}`);
  return response.text();
}

self.addEventListener('message', async ({ data }) => {
  try {
    const [engine, support, testbench, keyboardSource] = await Promise.all([
      import('./simulator-engine.mjs' + revision),
      readText(supportUrl),
      readText(new URL(data.testbench)),
      data.keyboard ? readText(new URL(data.keyboard)) : '',
    ]);
    const result = await engine.runSimulation({ ...data, support, testbench, keyboardSource }, (phase) => {
      self.postMessage({ phase });
    });
    self.postMessage({ result });
  } catch (error) {
    self.postMessage({ result: { kind: 'error', log: error.message } });
  }
});
