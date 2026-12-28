'use strict';

const byId = id => document.getElementById(id);
const manual = byId('manual');
const displayHash = () => {
  if (location.hash === '#manual' || location.hash === '#install') {
    const item = byId(location.hash.slice(1));
    item.open = true;
    item.scrollIntoView({ block: 'start' });
  }
};
displayHash();
window.addEventListener('hashchange', displayHash);
byId('help').addEventListener('click', () => { manual.open = true; });

const copy = byId('copy');
let resetCopy;
copy.addEventListener('click', async () => {
  const url = new URL('./', location.href).href;
  try {
    await navigator.clipboard.writeText(url);
    copy.querySelector('span').textContent = '已复制';
    clearTimeout(resetCopy);
    resetCopy = setTimeout(() => { copy.querySelector('span').textContent = '复制链接'; }, 2500);
  } catch {
    window.prompt('复制游戏下载页链接', url);
  }
});
const shots = document.querySelectorAll('[data-image]');
shots.forEach(button => {
  button.addEventListener('click', () => {
    shots.forEach(item => item.setAttribute('aria-pressed', String(item === button)));
    byId('shot').src = 'images/' + button.dataset.image;
    byId('shot').alt = button.dataset.alt;
  });
});
const lightbox = byId('lightbox');
byId('enlarge').addEventListener('click', () => {
  byId('zoom').src = byId('shot').src;
  byId('zoom').alt = byId('shot').alt;
  lightbox.showModal();
});
lightbox.addEventListener('click', event => {
  if (event.target === lightbox) lightbox.close();
});

const transfer = byId('transfer');
const progress = byId('progress');
const state = byId('state');
const full = byId('full');
const save = byId('save');
const stop = byId('cancel');
const fallback = byId('help');
const cache = new Map();
let active = null;
let savedURL = null;
const distribution = 'https://raw.githubusercontent.com/Zerui24/Chaldea/b0781525370e6f9413a7995e54df0aee319f7b2e/';
const decode = text => Uint8Array.from(atob(text), c => c.charCodeAt(0));
const MiB = 1024 * 1024;

async function digest(buffer) {
  const result = await crypto.subtle.digest('SHA-256', buffer);
  return Array.from(new Uint8Array(result), n => n.toString(16).padStart(2, '0')).join('');
}

// Abort a stalled request, leaving the other verified parts available for retry.
async function fetchFile(source, part, signal, update) {
  const controller = new AbortController();
  const abort = () => controller.abort();
  let clock;
  const keepAlive = () => {
    clearTimeout(clock);
    clock = setTimeout(abort, 50000);
  };
  if (signal.aborted) throw new Error('cancelled');
  signal.addEventListener('abort', abort, {once:true});
  try {
    keepAlive();
    const response = await fetch(source, {signal: controller.signal, credentials:'omit', referrerPolicy:'no-referrer'});
    if (!response.ok) throw new Error('HTTP ' + response.status);
    const reader = response.body.getReader();
    const contents = new Uint8Array(part.size);
    let offset = 0;
    while (true) {
      const {value, done} = await reader.read();
      if (done) break;
      keepAlive();
      if (offset + value.byteLength > part.size) throw new Error('size');
      contents.set(value, offset);
      offset += value.byteLength;
      update(offset);
    }
    if (offset !== part.size || await digest(contents) !== part.sha) throw new Error('integrity');
    return new Blob([contents]);
  } finally {
    clearTimeout(clock);
    signal.removeEventListener('abort', abort);
    controller.abort();
  }
}
async function fetchChecked(part, signal, update) {
  const isUpdate = part.path.startsWith('downloads/');
  const sources = isUpdate
    ? [part.path, distribution + part.path]
    : [delivery.base + part.path, 'mirrors/' + part.path];
  for (const source of sources) {
    try {
      const blob = await fetchFile(source, part, signal, update);
      if (signal.aborted) throw new Error('cancelled');
      cache.set(part.path, blob);
      return;
    } catch (error) {
      update(0);
      if (signal.aborted) throw error;
    }
  }
  throw new Error('resource');
}
async function assemble() {
  if (active) return;
  if (savedURL) { save.click(); return; }
  transfer.hidden = false;
  fallback.hidden = true;
  progress.value = 0;
  if (!window.crypto?.subtle || typeof delivery === 'undefined' || !window.ReadableStream) {
    state.textContent = '当前浏览器暂时无法合并下载，请使用备用方法。';
    stop.hidden = progress.hidden = true;
    fallback.hidden = false;
    return;
  }
  const job = new AbortController();
  active = job;
  const signal = job.signal;
  const parts = [delivery.patch, delivery.prefix, ...delivery.parts];
  const sizes = parts.map(part => cache.get(part.path)?.size || 0);
  const total = parts.reduce((sum, p) => sum + p.size, 0);
  let lastPaint = 0;
  const paint = (force = false) => {
    if (job !== active || signal.aborted) return;
    const now = performance.now();
    if (!force && now - lastPaint < 140) return;
    lastPaint = now;
    const amount = sizes.reduce((a, b) => a + b, 0);
    progress.value = amount / total * 98;
    state.textContent = '正在下载　' + Math.floor(amount / MiB) + ' / ' + Math.ceil(total / MiB) + ' MiB';
  };
  full.disabled = true;
  full.querySelector('strong').textContent = '下载中';
  stop.hidden = progress.hidden = false;
  stop.disabled = false;
  paint(true);
  const queue = parts.map((_, i) => i).filter(i => !sizes[i]);
  async function worker() {
    while (queue.length && !signal.aborted) {
      const index = queue.shift();
      await fetchChecked(parts[index], signal, size => { sizes[index] = size; paint(); });
      paint(true);
    }
  }
  try {
    await Promise.all([worker(),worker(),worker()]);
    if (signal.aborted) throw new Error('cancelled');
    state.textContent = '正在校验完整 ZIP…';
    progress.value = 99;
    const [start, size] = delivery.game;
    const files = [cache.get(delivery.prefix.path), cache.get(delivery.patch.path).slice(start, start+size)];
    for (const part of delivery.parts) {
      if (part.header) files.push(decode(part.header));
      files.push(cache.get(part.path));
    }
    files.push(decode(delivery.tail));
    const archive = new Blob(files, {type:'application/zip'});
    if (archive.size !== delivery.full.size || await digest(await archive.arrayBuffer()) !== delivery.full.sha) {
      cache.clear();
      throw new Error('verification');
    }
    if (signal.aborted) throw new Error('cancelled');
    savedURL = URL.createObjectURL(archive);
    cache.clear();
    progress.value = 100;
    state.textContent = '校验通过，请查看浏览器下载列表。';
    save.href = savedURL;
    save.download = delivery.full.path;
    save.textContent = '未自动保存？点击保存 ZIP';
    save.hidden = false;
    full.querySelector('strong').textContent = '再次保存';
    save.click();
  } catch (error) {
    const cancelled = signal.aborted;
    job.abort();
    state.textContent = cancelled ? '已取消。可在本页继续下载。' : '下载或校验未完成，请重试或用备用方法。';
    full.querySelector('strong').textContent = cancelled ? '继续下载' : '重新下载';
    fallback.hidden = false;
  } finally {
    stop.hidden = true;
    full.disabled = false;
    active = null;
  }
}
stop.addEventListener('click', () => {
  stop.disabled = true;
  state.textContent = '正在取消…';
  active?.abort();
});
full.addEventListener('click', assemble);
