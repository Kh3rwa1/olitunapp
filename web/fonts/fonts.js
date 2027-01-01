'use strict';

const list = document.getElementById('fonts');
const status = document.getElementById('status');
const text = document.getElementById('text');
const size = document.getElementById('size');
const samples = [...document.querySelectorAll('[data-text]')];

function showText() {
  for (const preview of document.querySelectorAll('.preview')) preview.textContent = text.value;
  for (const button of samples) {
    button.setAttribute('aria-pressed', String(button.dataset.text === text.value));
  }
}

function showSize() {
  for (const preview of document.querySelectorAll('.preview')) preview.style.fontSize = `${size.value}px`;
}

// A font is only downloaded for its preview when it is about to be seen.
const whenSeen = new IntersectionObserver((entries) => {
  for (const { isIntersecting, target } of entries) {
    if (!isIntersecting) continue;
    whenSeen.unobserve(target);
    const face = new FontFace(target.dataset.family, `url("${target.dataset.url}")`);
    face.load().then(
      () => {
        document.fonts.add(face);
        target.classList.remove('loading');
      },
      () => {
        target.classList.remove('loading');
        target.style.fontSize = '';
        target.textContent = 'The preview did not load.';
        target.classList.replace('preview', 'small');
      },
    );
  }
}, { rootMargin: '400px' });

function addCard(font, index) {
  const card = document.getElementById('card').content.cloneNode(true);
  const url = `/fonts/files/${font.file}`;
  card.querySelector('h2').textContent = font.name;

  const download = card.querySelector('.button');
  download.href = url;
  download.textContent = 'Download';
  download.setAttribute('aria-label', `Download ${font.name}, ${Math.max(1, Math.round(font.bytes / 1024))} KB`);

  const preview = card.querySelector('.preview');
  preview.dataset.family = `olitun-${index}`;
  preview.dataset.url = url;
  preview.style.fontFamily = `"olitun-${index}", Inter, sans-serif`;
  preview.classList.add('loading');

  if (font.missing) {
    const missing = card.querySelector('.missing');
    missing.textContent = `Not in this font: ${[...font.missing].join(' ')}`;
    missing.hidden = false;
  }
  list.append(card);
  whenSeen.observe(preview);
}

document.getElementById('tester').addEventListener('submit', (event) => event.preventDefault());
text.addEventListener('input', showText);
size.addEventListener('input', showSize);
for (const button of samples) {
  button.addEventListener('click', () => {
    text.value = button.dataset.text;
    showText();
  });
}

fetch('/fonts/fonts.json')
  .then((response) => (response.ok ? response.json() : Promise.reject(new Error(response.status))))
  .then((fonts) => {
    document.getElementById('count').textContent = fonts.length;
    fonts.forEach(addCard);
    showText();
    showSize();
    status.hidden = true;
  })
  .catch(() => {
    status.textContent = 'The fonts did not load. Check your internet, then reload this page.';
  });
