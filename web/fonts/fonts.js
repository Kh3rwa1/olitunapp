'use strict';

const $ = (id) => document.getElementById(id);
const input = $('text'), grid = $('grid'), dialog = $('dlg'), board = $('board');
const GROUPS = [['All', 1, 27], ['Pen strokes', 1, 8], ['Flowers and leaves', 9, 21], ['Poster', 22, 27]];
const OTHER_SCRIPT = /[^\u1c50-\u1c7f\s0-9.,!:"'“”‘’…;?%&@()[\]{}<>~*+#=/_\\\-–—]/u;

let inkChoice = null, timer = 0, frame = 0, large = null, untouched = true;

const settings = (transparent = false) => ({
  ink: inkChoice,
  factor: Number($('slider').value) / 100,
  color: $('multi').checked,
  transparent,
});

/** A font is fetched when its first poster is about to be seen, not before. */
const loadFont = (f) => Promise.all(
  [`F${f.i}`, ...(hasColour(f) ? [`F${f.i}c`] : [])].map((name) => document.fonts.load(`40px ${name}`, DEFAULT_TEXT)),
).then((found) => {
  if (found.some((faces) => faces.length === 0)) throw new Error(`${f.name} did not load`);
});

function draw(tile) {
  drawPoster(tile.querySelector('canvas'), FONTS[tile.dataset.id - 1], input.value, settings());
}

async function show(tile) {
  try {
    await loadFont(FONTS[tile.dataset.id - 1]);
    tile.dataset.ready = '';
    tile.querySelector('.native').style.fontFamily = `F${tile.dataset.id}`;
    draw(tile);
  } catch (error) {
    console.error(error);
    $('notice').textContent = 'Some fonts did not load. Check your internet, then reload this page.';
  }
}

const visible = new Set();
const watcher = new IntersectionObserver((entries) => {
  for (const { isIntersecting, target } of entries) {
    if (isIntersecting) {
      visible.add(target);
      show(target);
    } else {
      visible.delete(target);
    }
  }
}, { rootMargin: '300px' });

function refresh() {
  clearTimeout(timer);
  $('notice').textContent = OTHER_SCRIPT.test(input.value)
    ? 'These fonts only have Ol Chiki letters. Other letters appear in a different font.'
    : '';
  // Posters off the screen are redrawn when they come back into view.
  for (const tile of visible) if ('ready' in tile.dataset) draw(tile);
  if (large && dialog.open) draw(large);
}

/** [canvas] cut down to what was drawn on it, with a small margin. */
function trimmed(canvas) {
  const { width, height } = canvas;
  const { data } = canvas.getContext('2d').getImageData(0, 0, width, height);
  let left = width, top = height, right = -1, bottom = -1;
  for (let y = 0; y < height; y++) {
    for (let x = 0; x < width; x++) {
      if (!data[(y * width + x) * 4 + 3]) continue;
      left = Math.min(x, left);
      top = Math.min(y, top);
      right = Math.max(x, right);
      bottom = Math.max(y, bottom);
    }
  }
  if (right < left) return canvas;
  const cut = newCan(right - left + 61, bottom - top + 61);
  cut.getContext('2d').drawImage(canvas, 30 - left, 30 - top);
  return cut;
}

async function savePicture(f) {
  await loadFont(f);
  const wordsOnly = $('alpha').checked;
  let canvas = newCan(2400, 1760);
  drawPoster(canvas, f, input.value, settings(wordsOnly));
  if (wordsOnly) canvas = trimmed(canvas);
  canvas.toBlob((blob) => {
    const link = document.createElement('a');
    link.href = URL.createObjectURL(blob);
    link.download = `${f.name}-${wordsOnly ? 'Text' : 'Poster'}.png`;
    document.body.append(link);
    link.click();
    link.remove();
    setTimeout(() => URL.revokeObjectURL(link.href), 2000);
  });
}

function makeTile(f, big = false) {
  const tile = document.createElement('div');
  tile.className = 'tile';
  tile.dataset.id = f.i;
  const file = `${f.name}-Regular.ttf`;
  tile.innerHTML = `
    <button class="zoom" aria-label="See ${f.name} larger"><canvas width="${big ? 1800 : 900}" height="${big ? 1320 : 660}"></canvas></button>
    <div class="meta">
      <div class="family"><b>${f.name}</b><span class="native" lang="sat-Olck">${f.native}</span></div>
      <button class="png" aria-label="Save ${f.name} picture, PNG">↓ PNG</button>
      <a class="primary" href="/fonts/files/${file}" download="${file}" aria-label="Download ${f.name} font, TTF">↓ TTF</a>
    </div>`;
  tile.querySelector('.png').onclick = () => savePicture(f);
  const zoom = tile.querySelector('.zoom');
  if (big) {
    zoom.tabIndex = -1;
  } else {
    zoom.onclick = () => {
      large = makeTile(f, true);
      $('dinside').replaceChildren(large);
      dialog.showModal();
      show(large);
    };
  }
  return tile;
}

for (const f of FONTS) {
  const tile = makeTile(f);
  grid.append(tile);
  watcher.observe(tile);
}

const count = document.createElement('span');
count.id = 'num';
count.textContent = '27 / 27';
for (const [title, first, last] of GROUPS) {
  const button = document.createElement('button');
  button.textContent = title;
  button.setAttribute('aria-pressed', String(title === 'All'));
  button.onclick = () => {
    for (const tile of grid.children) tile.hidden = tile.dataset.id < first || tile.dataset.id > last;
    for (const other of $('filters').querySelectorAll('button')) other.setAttribute('aria-pressed', String(other === button));
    count.textContent = `${last - first + 1} / 27`;
  };
  $('filters').append(button);
}
$('filters').append(count);

$('close').onclick = () => dialog.close();
dialog.onclick = (event) => { if (event.target === dialog) dialog.close(); };

$('kb').onclick = () => {
  board.hidden = !board.hidden;
  $('kb').setAttribute('aria-pressed', String(!board.hidden));
};
input.onfocus = () => { if (untouched) input.select(); };
input.oninput = () => {
  untouched = false;
  const text = toOlChiki(input.value);
  if (text !== input.value) {
    const caret = input.selectionEnd;
    input.value = text;
    input.setSelectionRange(caret, caret);
  }
  clearTimeout(timer);
  timer = setTimeout(refresh, 75);
};
$('reset').onclick = () => {
  untouched = true;
  input.value = DEFAULT_TEXT;
  $('slider').value = 100;
  $('pct').textContent = '100%';
  $('multi').checked = true;
  inkChoice = null;
  refresh();
};
$('clear').onclick = () => {
  untouched = false;
  input.value = '';
  input.focus();
  refresh();
};
$('copy').onclick = async () => {
  let copied = true;
  try {
    await navigator.clipboard.writeText(input.value);
  } catch {
    input.select();
    copied = document.execCommand('copy');
  }
  $('copy').textContent = copied ? 'Copied' : 'Not copied';
  setTimeout(() => { $('copy').textContent = 'Copy text'; }, 1400);
};
$('slider').oninput = () => {
  $('pct').textContent = `${$('slider').value}%`;
  cancelAnimationFrame(frame);
  frame = requestAnimationFrame(refresh);
};
$('multi').onchange = refresh;
$('orig').onclick = () => { inkChoice = null; refresh(); };
$('color').oninput = () => { inkChoice = $('color').value; refresh(); };

function addKey(label, text, title) {
  const key = document.createElement('button');
  key.textContent = label;
  const english = Object.keys(KEYS).find((name) => KEYS[name] === text);
  if (english) key.dataset.english = english;
  if (title) key.title = title;
  else key.className = 'wide';
  key.onmousedown = (event) => event.preventDefault();
  key.onclick = () => {
    if (untouched) {
      input.value = '';
      untouched = false;
    }
    let start = input.selectionStart;
    const end = input.selectionEnd;
    if (text === '' && start === end) start = Math.max(0, start - 1);
    if (input.value.length - (end - start) + text.length > input.maxLength) return;
    input.setRangeText(text, start, end, 'end');
    refresh();
  };
  board.append(key);
}
// Letters first, then numbers.
for (const offset of [...Array(38).keys()].map((n) => n + 10).concat([...Array(10).keys()])) {
  const letter = String.fromCodePoint(0x1c50 + offset);
  addKey(letter, letter, `U+${(0x1c50 + offset).toString(16).toUpperCase()}`);
}
addKey('Space', ' ');
addKey('⌫ Delete', '');
