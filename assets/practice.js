const form = document.querySelector('[data-practice]');
const editor = form.querySelector('textarea');
const runButton = form.querySelector('[type="submit"]');
const stopButton = form.querySelector('[data-stop]');
const status = form.querySelector('[role="status"]');
const output = form.querySelector('[data-output]');
const failure = form.querySelector('[data-failure]');
const draftStatus = form.querySelector('[data-draft-status]');
const draftKey = `hdl-final-guide:draft:${form.dataset.practice}${form.dataset.template === 'starter.sv' ? '' : ':' + form.dataset.template}`;
const workerUrl = new URL('./simulator-worker.mjs' + new URL(import.meta.url).search, import.meta.url);
let worker;
let timeout;

function setStatus(label, kind = 'idle') {
  status.textContent = label;
  status.dataset.state = kind;
}

function display({ kind, failure: firstFailure, log }) {
  const labels = {
    passed: '通過 testbench',
    failed: '測試失敗',
    'compile-error': '編譯失敗',
    incomplete: '模擬結束，未收到 PASS',
    error: '模擬器無法完成',
    timeout: '執行逾時，已停止',
    stopped: '已停止執行',
  };
  setStatus(labels[kind], kind);
  failure.textContent = firstFailure ? `第一個失敗案例 · ${firstFailure}` : '';
  failure.hidden = !firstFailure;
  output.textContent = log || '';
  output.hidden = !log;
}

function finish(result) {
  worker?.terminate();
  worker = undefined;
  clearTimeout(timeout);
  runButton.disabled = false;
  stopButton.hidden = true;
  editor.readOnly = false;
  display(result);
}

try {
  const saved = localStorage.getItem(draftKey);
  if (saved !== null) editor.value = saved;
  draftStatus.textContent = saved === null ? '草稿儲存在此瀏覽器' : '已載入上次的草稿';
} catch {
  draftStatus.textContent = '此瀏覽器無法儲存草稿';
}

editor.addEventListener('input', () => {
  try {
    localStorage.setItem(draftKey, editor.value);
    draftStatus.textContent = '草稿已儲存';
  } catch {
    draftStatus.textContent = '此瀏覽器無法儲存草稿';
  }
  setStatus('程式碼已修改，等待執行');
  failure.hidden = true;
  output.hidden = true;
});

if (typeof Worker === 'function' && typeof WebAssembly === 'object') {
  runButton.disabled = false;
} else {
  setStatus('此瀏覽器不支援線上模擬，可使用下方 Vivado 指令。', 'error');
}

form.addEventListener('submit', (event) => {
  event.preventDefault();
  if (worker || runButton.disabled) return;
  if (!editor.value.trim()) {
    setStatus('請先輸入 SystemVerilog 程式碼。', 'compile-error');
    editor.focus();
    return;
  }
  runButton.disabled = true;
  stopButton.hidden = false;
  editor.readOnly = true;
  failure.hidden = true;
  output.hidden = true;
  setStatus('正在載入模擬器…', 'running');
  try {
    const job = new Worker(workerUrl, { type: 'module' });
    worker = job;
    timeout = setTimeout(() => {
      finish({ kind: 'timeout', log: '請檢查是否有一直等待的事件或無限迴圈，再重新執行。' });
    }, 30000);
    job.addEventListener('message', ({ data }) => {
      if (worker !== job) return;
      if (data.result) finish(data.result);
      if (data.phase === 'compiling') setStatus('正在編譯 SystemVerilog…', 'running');
      if (data.phase === 'simulating') setStatus('正在執行 testbench…', 'running');
    });
    job.addEventListener('error', (event) => {
      if (worker === job) finish({ kind: 'error', log: event.message || '無法載入模擬器，請再試一次。' });
    });
    const testbench = new URL(form.dataset.testbench, document.baseURI);
    testbench.searchParams.set('v', form.dataset.testRevision);
    job.postMessage({
      source: editor.value,
      sourceName: form.dataset.template,
      keyboard: form.dataset.keyboard ? new URL(form.dataset.keyboard, document.baseURI).href : null,
      testbench: testbench.href,
      passLine: 'PASS ' + form.dataset.practice.toUpperCase(),
    });
  } catch (error) {
    finish({ kind: 'error', log: error.message });
  }
});

stopButton.addEventListener('click', () => finish({ kind: 'stopped' }));
