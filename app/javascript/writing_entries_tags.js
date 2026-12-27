// Turns "#word" typed in the body into a tag: the text is removed and a chip
// is added to the box under the title. The box's hidden inputs hold the tags.

// Keep the minimum length in step with WritingEntry::TAG_FORMAT.
const TYPED_TAG = /(?:^|\s)#([A-Za-z0-9_-]{3,})$/;
const VISIBLE = 4;
const UNDO_MS = 5000;

let removed = null;
let undoTimer = null;

const box = () => document.querySelector('.tag-box');
const inputs = () => [...box().querySelectorAll('.tag-values input')];
const tags = () => inputs().map((input) => input.value);
const reducedMotion = () => window.matchMedia('(prefers-reduced-motion: reduce)').matches;

function save(list) {
  box().querySelector('.tag-values').replaceChildren(...list.map((tag) => {
    const input = document.createElement('input');
    input.type = 'hidden';
    input.name = 'writing_entry[tags][]';
    input.value = tag;
    return input;
  }));
  render();
}

function chip(tag) {
  const element = document.createElement('span');
  element.className = 'tag-chip';
  element.dataset.tag = tag;

  const label = document.createElement('span');
  label.className = 'tag-label';
  label.textContent = `#${tag}`;
  label.title = `#${tag}`;

  const remove = document.createElement('button');
  remove.type = 'button';
  remove.className = 'tag-remove';
  remove.textContent = '×';
  remove.setAttribute('aria-label', `Remove tag ${tag}`);

  element.append(label, remove);
  return element;
}

// One row: the newest tags, with older ones folded into "+N".
function render() {
  const root = box();
  if (!root) return;

  const list = tags();
  const row = root.querySelector('.tag-row');
  const more = root.querySelector('.tag-more');
  const chips = root.querySelector('.tag-chips');
  const panel = root.querySelector('.tag-panel');

  // Show fewer than VISIBLE when the screen is too narrow for them.
  let visible = Math.min(VISIBLE, list.length);
  const draw = () => {
    const older = list.length - visible;
    more.hidden = older === 0;
    more.textContent = `+${older}`;
    more.setAttribute('aria-label', `Show ${older} more ${older === 1 ? 'tag' : 'tags'}`);
    chips.replaceChildren(...list.slice(older).map(chip));
  };
  draw();
  while (visible > 1 && row.scrollWidth > row.clientWidth) {
    visible -= 1;
    draw();
  }

  root.querySelector('.tag-hint').hidden = list.length > 0;
  panel.replaceChildren(...list.slice(0, list.length - visible).map(chip));
  if (!panel.childElementCount) setPanel(false);
}

function setPanel(open) {
  const root = box();
  if (!root) return;

  root.querySelector('.tag-panel').hidden = !open;
  root.querySelector('.tag-more').setAttribute('aria-expanded', open);
}

function pulse(element) {
  if (reducedMotion()) return;
  element.animate([{ transform: 'scale(1)' }, { transform: 'scale(1.12)' }, { transform: 'scale(1)' }], 400);
}

// The typed word lifts from where it was and glides to its chip.
function fly(tag, from) {
  const target = box().querySelector(`.tag-chips [data-tag="${tag}"]`);
  if (!target || reducedMotion()) return;

  const to = target.getBoundingClientRect();
  const ghost = document.createElement('span');
  ghost.className = 'tag-chip tag-ghost';
  ghost.textContent = `#${tag}`;
  ghost.setAttribute('aria-hidden', 'true');
  document.body.append(ghost);
  target.style.visibility = 'hidden';

  const at = (x, y, scale) => `translate(${x}px, ${y}px) scale(${scale})`;
  const animation = ghost.animate([
    { transform: at(from.left, from.top, 1.08), offset: 0 },
    { transform: at(from.left, from.top, 1.08), offset: 0.25, easing: 'cubic-bezier(0.3, 0.7, 0.2, 1)' },
    { transform: at(to.left, to.top, 1), offset: 1 },
  ], { duration: 560, fill: 'forwards' });

  animation.finished.finally(() => {
    ghost.remove();
    target.style.visibility = '';
  });
}

// Removes a "#word" that ends at the caret. Returns false if there isn't one.
function convert(trixElement) {
  const editor = trixElement.editor;
  const [start, end] = editor.getSelectedRange();
  if (start !== end) return false;
  // "#include" in a code block is code, not a tag.
  if (window.getSelection().anchorNode?.parentElement?.closest('pre')) return false;

  const match = editor.getDocument().toString().slice(0, end).match(TYPED_TAG);
  if (!match) return false;

  const tag = match[1].toLowerCase();
  const wordStart = end - match[1].length - 1;
  const from = editor.getClientRectAtPosition(wordStart);

  editor.recordUndoEntry('Tag');
  editor.setSelectedRange([wordStart, end]);
  editor.deleteInDirection('backward');

  const list = tags();
  if (list.includes(tag)) {
    pulse(box().querySelector(`.tag-chips [data-tag="${tag}"]`) || box().querySelector('.tag-more'));
  } else {
    save([...list, tag]);
    if (from) fly(tag, from);
  }
  return true;
}

// On window in the capture phase, so this runs before trix_paragraphs and Trix.
// A space that makes a tag is swallowed; Enter still starts its new line.
window.addEventListener('beforeinput', (e) => {
  const isSpace = e.inputType === 'insertText' && e.data === ' ';
  const isEnter = e.inputType === 'insertParagraph' || e.inputType === 'insertLineBreak';
  if ((!isSpace && !isEnter) || e.isComposing || !box()) return;

  const trixElement = e.target.closest?.('trix-editor');
  if (!trixElement || !convert(trixElement) || !isSpace) return;

  e.preventDefault();
  e.stopImmediatePropagation();
}, true);

function hideUndo() {
  clearTimeout(undoTimer);
  removed = null;
  const toast = box()?.querySelector('.tag-undo');
  if (toast) toast.hidden = true;
}

function removeTag(tag) {
  const list = tags();
  const index = list.indexOf(tag);
  if (index < 0) return;

  list.splice(index, 1);
  save(list);

  hideUndo();
  removed = { tag, index };
  const root = box();
  root.querySelector('.tag-undo-text').textContent = `Removed #${tag}`;
  root.querySelector('.tag-undo').hidden = false;
  undoTimer = setTimeout(hideUndo, UNDO_MS);
}

document.addEventListener('click', (e) => {
  const root = box();
  if (!root) return;

  const remove = e.target.closest('.tag-remove');
  if (remove) {
    removeTag(remove.closest('.tag-chip').dataset.tag);
  } else if (e.target.closest('.tag-more')) {
    setPanel(root.querySelector('.tag-panel').hidden);
  } else if (e.target.closest('.tag-undo-btn') && removed) {
    const list = tags();
    if (!list.includes(removed.tag)) list.splice(removed.index, 0, removed.tag);
    hideUndo();
    save(list);
  } else if (!root.contains(e.target) && e.target.isConnected) {
    setPanel(false);
  }
});

document.addEventListener('keydown', (e) => {
  if (e.key === 'Escape') setPanel(false);
});

// Turbo can restore or re-render the page without running this module again.
document.addEventListener('turbo:load', render);
document.addEventListener('turbo:render', render);
window.addEventListener('resize', render);
render();
