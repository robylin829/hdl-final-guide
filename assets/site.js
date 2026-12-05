if (navigator.clipboard) {
  for (const button of document.querySelectorAll('[data-copy]')) {
    const { copy: codeId } = button.dataset;
    const code = document.getElementById(codeId);
    const status = document.getElementById(`${codeId}-status`);
    button.hidden = false;
    button.addEventListener('click', async () => {
      try {
        await navigator.clipboard.writeText(code.textContent);
        button.textContent = '已複製';
        status.textContent = '已將程式碼複製到剪貼簿。';
      } catch {
        button.textContent = '無法複製';
        status.textContent = '無法存取剪貼簿，可使用下載按鈕。';
      }
    });
  }
}
