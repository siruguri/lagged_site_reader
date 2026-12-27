// Selecting text to comment on it, and highlighting the passages that have threads.
// Highlights use the CSS Custom Highlight API, so the content itself is never changed.
const CONTEXT = 32;
const BLOCKS = 'address, blockquote, div, figure, figcaption, h1, h2, h3, h4, h5, h6, li, ol, p, pre, ul';

const content = () => document.querySelector('.comment-stage .trix-content');
const composer = () => document.querySelector('.comment-composer');
const addButton = () => document.querySelector('.comment-add');

let pending = null; // The selection being commented on: { range, anchor }

// The text with whitespace collapsed, and where each of its characters is in the DOM.
// Spaces standing in for line and block breaks have no position.
const readText = (root) => {
  let text = '';
  const positions = [];
  let lastBlock = null;

  const push = (char, position) => {
    if (char === ' ' && (text === '' || text.endsWith(' '))) return;
    text += char;
    positions.push(position);
  };

  const walker = document.createTreeWalker(root, NodeFilter.SHOW_TEXT | NodeFilter.SHOW_ELEMENT);
  for (let node = walker.nextNode(); node; node = walker.nextNode()) {
    if (node.nodeType === Node.ELEMENT_NODE) {
      if (node.tagName === 'BR') push(' ', null);
      continue;
    }
    const block = node.parentElement.closest(BLOCKS);
    if (block !== lastBlock) push(' ', null);
    lastBlock = block;

    for (let i = 0; i < node.data.length; i++) {
      push(/\s/.test(node.data[i]) ? ' ' : node.data[i], { node, offset: i });
    }
  }
  return { text, positions };
};

const anchorFor = (range) => {
  const { text, positions } = readText(content());
  const selected = (i) => positions[i] && text[i] !== ' ' &&
    range.comparePoint(positions[i].node, positions[i].offset) >= 0 &&
    range.comparePoint(positions[i].node, positions[i].offset + 1) <= 0;

  let start = 0;
  let end = text.length;
  while (start < end && !selected(start)) start++;
  while (end > start && !selected(end - 1)) end--;
  if (start === end) return null;

  return {
    quote: text.slice(start, end),
    prefix: text.slice(Math.max(0, start - CONTEXT), start),
    suffix: text.slice(end, end + CONTEXT),
    start_offset: start
  };
};

// Finds a saved passage, preferring the saved offset, then the best matching context.
const rangeFor = ({ text, positions }, { quote, prefix, suffix, start }) => {
  let index = Number(start);
  if (text.slice(index, index + quote.length) !== quote) {
    const score = (i) => (text.slice(0, i).endsWith(prefix) ? 1 : 0) +
      (text.slice(i + quote.length).startsWith(suffix) ? 1 : 0);
    const found = [];
    for (let i = text.indexOf(quote); i !== -1; i = text.indexOf(quote, i + 1)) found.push(i);
    found.sort((a, b) => score(b) - score(a) || Math.abs(a - start) - Math.abs(b - start));
    if (!found.length) return null;
    index = found[0];
  }

  const first = positions[index];
  const last = positions[index + quote.length - 1];
  if (!first || !last) return null;

  const range = document.createRange();
  range.setStart(first.node, first.offset);
  range.setEnd(last.node, last.offset + 1);
  return range;
};

let ranges = new Map(); // thread element => range

const paint = () => {
  if (!window.CSS?.highlights) return;

  const others = [];
  const active = [];
  ranges.forEach((range, thread) => {
    if (thread.classList.contains('is-active')) active.push(range);
    else others.push(range);
  });
  if (pending) active.push(pending.range);

  CSS.highlights.set('comment', new Highlight(...others));
  CSS.highlights.set('comment-active', new Highlight(...active));
};

const activate = (thread) => {
  document.querySelectorAll('.comment-thread.is-active').forEach((el) => el.classList.remove('is-active'));
  thread?.classList.add('is-active');
  paint();
};

const closeComposer = () => {
  pending = null;
  if (composer()) composer().hidden = true;
  if (addButton()) addButton().hidden = true;
  paint();
};

const threads = () => [...document.querySelectorAll('.comment-thread')];

// "Close All" only once every thread is open.
const labelToggleAll = () => {
  const button = document.querySelector('.comment-toggle-all');
  if (button) button.textContent = threads().every((thread) => thread.open) ? 'Close All' : 'Open All';
};

const toggleAll = () => {
  const open = !threads().every((thread) => thread.open);
  threads().forEach((thread) => { thread.open = open; });
};

const render = () => {
  pending = null;
  ranges = new Map();
  const root = content();
  if (root) {
    const read = readText(root);
    document.querySelectorAll('.comment-thread').forEach((thread) => {
      const range = rangeFor(read, thread.dataset);
      if (range) ranges.set(thread, range);
    });
  }
  paint();
  labelToggleAll();
};

// Places an element just under a range, kept inside the column of text.
const placeUnder = (element, rect) => {
  const stage = element.closest('.comment-stage').getBoundingClientRect();
  element.hidden = false;
  const left = Math.min(rect.right - stage.left, stage.width - element.offsetWidth);
  element.style.left = `${Math.max(0, left)}px`;
  element.style.top = `${rect.bottom - stage.top + 6}px`;
};

const offerComment = () => {
  const button = addButton();
  if (!button || !composer().hidden) return;

  const selection = window.getSelection();
  const root = content();
  button.hidden = true;
  if (!root || selection.isCollapsed || !selection.rangeCount) return;

  const range = selection.getRangeAt(0);
  if (!root.contains(range.startContainer) || !root.contains(range.endContainer)) return;
  if (!range.toString().trim()) return;

  const rects = range.getClientRects();
  placeUnder(button, rects[rects.length - 1]);
};

const openComposer = () => {
  const range = window.getSelection().getRangeAt(0).cloneRange();
  const anchor = anchorFor(range);
  if (!anchor) return;

  const form = composer();
  form.reset();
  Object.entries(anchor).forEach(([name, value]) => {
    form.querySelector(`[name="anchor[${name}]"]`).value = value;
  });

  pending = { range, anchor };
  const rects = range.getClientRects();
  placeUnder(form, rects[rects.length - 1]);
  addButton().hidden = true;
  form.querySelector('textarea').focus();
  paint();
};

const threadAt = (x, y) => [...ranges].find(([, range]) =>
  [...range.getClientRects()].some((r) => x >= r.left && x <= r.right && y >= r.top && y <= r.bottom)
)?.[0];

document.addEventListener('selectionchange', offerComment);

// Pressing the button must not clear the selection it is about.
document.addEventListener('mousedown', (e) => {
  if (e.target.closest('.comment-add')) e.preventDefault();
});

document.addEventListener('click', (e) => {
  if (e.target.closest('.comment-add')) return openComposer();
  if (e.target.closest('.comment-cancel')) return closeComposer();
  if (e.target.closest('.comment-composer')) return;
  if (e.target.closest('.comment-toggle-all')) return toggleAll();

  const thread = e.target.closest('.comment-thread');
  if (thread) {
    activate(thread);
    if (e.target.closest('.comment-quote')) {
      ranges.get(thread)?.startContainer.parentElement.scrollIntoView({ block: 'nearest', behavior: 'smooth' });
    }
  } else if (content()?.contains(e.target) && window.getSelection().isCollapsed) {
    const hit = threadAt(e.clientX, e.clientY);
    activate(hit);
    if (hit) {
      hit.open = true;
      hit.scrollIntoView({ block: 'nearest', behavior: 'smooth' });
    }
  }
});

document.addEventListener('keydown', (e) => {
  if (e.key === 'Escape') closeComposer();
  if (e.key === 'Enter' && (e.metaKey || e.ctrlKey) && e.target.matches('.comment-input')) {
    e.preventDefault();
    e.target.form.requestSubmit();
  }
});

// toggle doesn't bubble, so it is caught on the way down.
document.addEventListener('toggle', (e) => {
  if (e.target.matches('.comment-thread')) labelToggleAll();
}, true);

// Posting a comment morphs the page; threads the reader opened stay open.
document.addEventListener('turbo:before-morph-attribute', (e) => {
  if (e.detail.attributeName === 'open' && e.target.matches('.comment-thread')) e.preventDefault();
});

document.addEventListener('turbo:load', render);
document.addEventListener('turbo:render', render);
render();
