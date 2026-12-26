(function () {
  const vscode = acquireVsCodeApi();
  const list = document.getElementById('list');
  const statusEl = document.getElementById('status');
  const input = document.getElementById('input');

  function esc(s) {
    return s.replace(/[&<>]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;' }[c]));
  }

  function fmt(line) {
    let t = esc(line.replace(/^- /, ''));
    t = t.replace(/`([^`]+)`/g, '<code>$1</code>');
    t = t.replace(/\*\*([^*]+)\*\*/g, '<strong>$1</strong>');
    return t;
  }

  function render(items) {
    list.innerHTML = items.map((l) => {
      const cls = l.indexOf('[AVANCEMENT]') !== -1 ? 'msg progress' : 'msg';
      return '<div class="' + cls + '">' + fmt(l) + '</div>';
    }).join('');
    list.scrollTop = list.scrollHeight;
  }

  document.getElementById('send').addEventListener('click', () => {
    const text = input.value.trim();
    if (!text) return;
    vscode.postMessage({ type: 'send', text: text });
    input.value = '';
  });

  input.addEventListener('keydown', (e) => {
    if (e.key === 'Enter') document.getElementById('send').click();
  });

  document.getElementById('publish').addEventListener('click', () => vscode.postMessage({ type: 'publish' }));
  document.getElementById('sync').addEventListener('click', () => vscode.postMessage({ type: 'sync' }));
  document.getElementById('copy').addEventListener('click', () => vscode.postMessage({ type: 'copyContext' }));

  window.addEventListener('message', (e) => {
    const msg = e.data;
    if (msg && msg.type === 'render') {
      render(msg.items || []);
      statusEl.textContent = msg.status || '';
    }
  });

  vscode.postMessage({ type: 'ready' });
})();
