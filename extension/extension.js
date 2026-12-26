const vscode = require('vscode');
const fs = require('fs');
const path = require('path');
const os = require('os');
const { execFile, execFileSync } = require('child_process');

const CHAT_HEADER = [
  '# Journal de l\'equipe',
  '',
  'Format d\'une ligne : - `AAAA-MM-JJ HH:MM` **Nom** [MSG|AVANCEMENT] : texte',
  '',
  '---',
  ''
].join('\n');

function workspaceRoot() {
  const f = vscode.workspace.workspaceFolders;
  return (f && f.length) ? f[0].uri.fsPath : null;
}

function teamDir() {
  const r = workspaceRoot();
  return r ? path.join(r, 'team') : null;
}

function chatPath() {
  const d = teamDir();
  return d ? path.join(d, 'TEAM_CHAT.md') : null;
}

function contextPath() {
  const r = workspaceRoot();
  return r ? path.join(r, 'team', 'CONTEXT.md') : null;
}

function run(cmd, args, cwd) {
  return new Promise((resolve) => {
    execFile(cmd, args, { cwd, windowsHide: true, maxBuffer: 4 * 1024 * 1024 }, (err, stdout, stderr) => {
      resolve({ ok: !err, out: (((stdout || '') + (stderr || '')) || '').trim() });
    });
  });
}

function gitName() {
  try {
    const n = execFileSync('git', ['config', 'user.name'], { windowsHide: true }).toString().trim();
    if (n) return n;
  } catch (e) { /* pas de git / pas de nom */ }
  try { return os.userInfo().username; } catch (e) { return 'Moi'; }
}

function stamp() {
  const d = new Date();
  const p = (n) => String(n).padStart(2, '0');
  return `${d.getFullYear()}-${p(d.getMonth() + 1)}-${p(d.getDate())} ${p(d.getHours())}:${p(d.getMinutes())}`;
}

function ensureChat() {
  const p = chatPath();
  if (!p) return null;
  const d = path.dirname(p);
  if (!fs.existsSync(d)) fs.mkdirSync(d, { recursive: true });
  if (!fs.existsSync(p)) fs.writeFileSync(p, CHAT_HEADER, 'utf8');
  return p;
}

function readChat() {
  const p = chatPath();
  if (!p || !fs.existsSync(p)) return [];
  return fs.readFileSync(p, 'utf8').split(/\r?\n/).filter((l) => l.trim().startsWith('- '));
}

function appendLine(kind, text) {
  const p = ensureChat();
  if (!p) return;
  const tag = kind === 'progress' ? '[AVANCEMENT]' : '[MSG]';
  fs.appendFileSync(p, `- \`${stamp()}\` **${gitName()}** ${tag} : ${text}\n`, 'utf8');
}

async function syncRepo() {
  const cwd = workspaceRoot();
  if (!cwd) return { ok: false, out: 'Aucun dossier de projet ouvert.' };
  const inside = await run('git', ['rev-parse', '--is-inside-work-tree'], cwd);
  if (!inside.ok) return { ok: false, out: 'Ce dossier n\'est pas relie a GitHub (pas encore de depot Git).' };
  let log = '';
  log += (await run('git', ['pull', '--rebase', '--autostash'], cwd)).out + '\n';
  await run('git', ['add', '-A'], cwd);
  log += (await run('git', ['commit', '-m', `sync equipe ${stamp()}`], cwd)).out + '\n';
  log += (await run('git', ['push'], cwd)).out;
  return { ok: true, out: log.trim() };
}

class SidebarProvider {
  constructor(context) {
    this.context = context;
    this.view = null;
  }

  resolveWebviewView(view) {
    this.view = view;
    view.webview.options = { enableScripts: true, localResourceRoots: [this.context.extensionUri] };
    view.webview.html = this.html(view.webview);

    view.webview.onDidReceiveMessage(async (msg) => {
      if (msg.type === 'ready') {
        this.refresh();
      } else if (msg.type === 'send') {
        const text = (msg.text || '').trim();
        if (!text) return;
        appendLine('msg', text);
        const r = await syncRepo();
        this.refresh(r.ok ? 'Synchronise.' : r.out);
      } else if (msg.type === 'publish') {
        const text = await vscode.window.showInputBox({
          prompt: 'Qu\'est-ce que tu as fait ?',
          placeHolder: 'Ex : j\'ai ajoute le saut du personnage'
        });
        if (text) {
          appendLine('progress', text);
          const r = await syncRepo();
          this.refresh(r.ok ? 'Avancement publie et synchronise.' : r.out);
        }
      } else if (msg.type === 'sync') {
        const r = await syncRepo();
        this.refresh(r.ok ? 'Synchronise.' : r.out);
      } else if (msg.type === 'copyContext') {
        const parts = [];
        const c = contextPath();
        if (c && fs.existsSync(c)) parts.push(fs.readFileSync(c, 'utf8'));
        const p = chatPath();
        if (p && fs.existsSync(p)) parts.push(fs.readFileSync(p, 'utf8'));
        await vscode.env.clipboard.writeText(parts.join('\n\n'));
        vscode.window.showInformationMessage('Contexte copie. Colle-le dans le chat de l\'IA.');
      }
    });
  }

  refresh(status) {
    if (!this.view) return;
    this.view.webview.postMessage({ type: 'render', items: readChat(), status: status || '' });
  }

  html(webview) {
    const uri = (f) => webview.asWebviewUri(vscode.Uri.joinPath(this.context.extensionUri, 'media', f));
    return `<!DOCTYPE html>
<html lang="fr">
<head>
<meta charset="utf-8">
<meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src ${webview.cspSource}; script-src ${webview.cspSource};">
<link rel="stylesheet" href="${uri('sidebar.css')}">
</head>
<body>
<div class="bar">
  <button id="publish" title="Dire a l'IA des autres ce que tu as fait">Publier mon avancement</button>
  <button id="sync" title="Recuperer et envoyer les changements">Synchroniser</button>
  <button id="copy" title="Copier le contexte a coller dans l'IA">Contexte IA</button>
</div>
<div id="list"></div>
<div id="status"></div>
<div class="inputbar">
  <input id="input" placeholder="Message a l'equipe..." />
  <button id="send">Envoyer</button>
</div>
<script src="${uri('sidebar.js')}"></script>
</body>
</html>`;
  }
}

function activate(context) {
  const provider = new SidebarProvider(context);

  context.subscriptions.push(
    vscode.window.registerWebviewViewProvider('antigravityTeam.sidebar', provider)
  );

  context.subscriptions.push(
    vscode.commands.registerCommand('antigravityTeam.sync', async () => {
      const r = await syncRepo();
      vscode.window.showInformationMessage(r.ok ? 'Synchronise.' : ('Echec : ' + r.out));
      provider.refresh(r.ok ? 'Synchronise.' : r.out);
    })
  );

  context.subscriptions.push(
    vscode.commands.registerCommand('antigravityTeam.publish', async () => {
      const text = await vscode.window.showInputBox({ prompt: 'Qu\'est-ce que tu as fait ?' });
      if (text) {
        appendLine('progress', text);
        await syncRepo();
        provider.refresh('Avancement publie.');
      }
    })
  );

  context.subscriptions.push(
    vscode.commands.registerCommand('antigravityTeam.openLog', () => {
      const p = ensureChat();
      if (p) vscode.window.showTextDocument(vscode.Uri.file(p));
    })
  );

  const watcher = vscode.workspace.createFileSystemWatcher('**/team/TEAM_CHAT.md');
  watcher.onDidChange(() => provider.refresh());
  watcher.onDidCreate(() => provider.refresh());
  context.subscriptions.push(watcher);
}

function deactivate() { }

exports.activate = activate;
exports.deactivate = deactivate;
