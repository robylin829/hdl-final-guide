const button = document.querySelector('[data-copy]');
if (button && navigator.clipboard) {
  button.hidden = false;
  button.addEventListener('click', async () => {
    const code = document.getElementById(button.dataset.copy);
    const status = document.getElementById('copy-status');
    try {
      await navigator.clipboard.writeText(code.textContent);
      button.textContent = '已複製';
      status.textContent = '已將程式碼複製到剪貼簿。';
    } catch {
      button.textContent = '無法複製';
      status.textContent = '無法存取剪貼簿，可使用下載模板按鈕。';
    }
  });
}
