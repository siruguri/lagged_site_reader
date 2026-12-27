// Turns "#word" typed in the body into a tag: the text is removed and a chip
// is added to the box under the title. The box's hidden inputs hold the tags.

// Keep the minimum length in step with WritingEntry::TAG_FORMAT.
const TYPED_TAG = /(?:^|\s)#([A-Za-z0-9_-]{3,})$/;
// The word being typed, which may still be just "#".
const PARTIAL_TAG = /(?:^|\s)#([A-Za-z0-9_-]*)$/;
const VISIBLE = 4;
const SUGGESTIONS = 5;
const UNDO_MS = 5000;

let removed = null;
let undoTimer = null;
// The open suggestion list, and where a list closed with Escape was.
let suggestion = null;
let dismissedAt = null;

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

// The match for a tag word that ends at the caret, or null.
function wordAtCaret(trixElement, pattern) {
  const editor = trixElement.editor;
  const [start, end] = editor.getSelectedRange();
  if (start !== end) return null;
  // "#include" in a code block is code, not a tag.
  if (window.getSelection().anchorNode?.parentElement?.closest('pre')) return null;

  const match = editor.getDocument().toString().slice(0, end).match(pattern);
  if (!match) return null;

  return { query: match[1].toLowerCase(), start: end - match[1].length - 1, end };
}

// Takes the typed word out of the text and adds the tag to the box.
function applyTag(trixElement, tag, word) {
  const editor = trixElement.editor;
  const from = editor.getClientRectAtPosition(word.start);

  editor.recordUndoEntry('Tag');
  editor.setSelectedRange([word.start, word.end]);
  editor.deleteInDirection('backward');

  const list = tags();
  if (list.includes(tag)) {
    pulse(box().querySelector(`.tag-chips [data-tag="${tag}"]`) || box().querySelector('.tag-more'));
  } else {
    save([...list, tag]);
    if (from) fly(tag, from);
  }
}

// Removes a "#word" that ends at the caret. Returns false if there isn't one.
function convert(trixElement) {
  const word = wordAtCaret(trixElement, TYPED_TAG);
  if (!word) return false;

  applyTag(trixElement, word.query, word);
  return true;
}

const panel = () => document.querySelector('.tag-suggest');

function closeSuggestions() {
  suggestion?.trixElement.removeAttribute('aria-activedescendant');
  suggestion = null;
  const element = panel();
  if (element) element.hidden = true;
}

function highlight(index) {
  suggestion.active = index;
  suggestion.trixElement.removeAttribute('aria-activedescendant');
  panel().querySelectorAll('[role="option"]').forEach((option, i) => {
    option.setAttribute('aria-selected', i === index);
    if (i === index) suggestion.trixElement.setAttribute('aria-activedescendant', option.id);
  });
}

function pick(index) {
  const { trixElement, matches, word } = suggestion;
  closeSuggestions();
  applyTag(trixElement, matches[index][0], word);
}

function option([tag, count], index, query) {
  const element = document.createElement('button');
  element.type = 'button';
  element.id = `tag-suggestion-${index}`;
  element.tabIndex = -1;
  element.setAttribute('role', 'option');

  const name = document.createElement('span');
  const typed = document.createElement('strong');
  const at = tag.indexOf(query);
  typed.textContent = query;
  name.append('#', tag.slice(0, at), typed, tag.slice(at + query.length));

  const uses = document.createElement('span');
  uses.className = 'tag-suggest-count';
  uses.textContent = count;

  element.append(name, uses);
  // Keeps the caret in the editor.
  element.addEventListener('mousedown', (e) => {
    e.preventDefault();
    pick(index);
  });
  return element;
}

// Said in place of the list when there is nothing to suggest.
function emptyMessage(query, used) {
  if (used.includes(query)) return `#${query} is already on this entry`;
  if (query.length >= 3) return `New tag: Space or Enter adds #${query}`;
  if (query) return 'No match. A new tag needs 3 characters';
  return 'No other tags to suggest. Type a new one';
}

// At the right of the page, level with the caret's line. If the typed word is
// over there too, the list goes to the left so that it never covers the word.
function place(trixElement, word) {
  const element = panel();
  const page = element.offsetParent.getBoundingClientRect();
  const wordStart = trixElement.editor.getClientRectAtPosition(word.start);
  const caret = trixElement.editor.getClientRectAtPosition(word.end);
  if (!wordStart || !caret) return;

  element.classList.remove('is-left');
  if (caret.right > element.getBoundingClientRect().left - 24) element.classList.add('is-left');

  // Moved up if it would run off the bottom of the window.
  const top = Math.min(caret.top - 12, window.innerHeight - element.offsetHeight - 8);
  element.style.top = `${top - page.top}px`;
}

function suggest(trixElement) {
  if (!box() || !panel() || document.activeElement !== trixElement) return closeSuggestions();

  const word = wordAtCaret(trixElement, PARTIAL_TAG);
  if (!word) {
    dismissedAt = null;
    return closeSuggestions();
  }
  if (word.start === dismissedAt) return closeSuggestions();

  const used = tags();
  const matches = JSON.parse(box().dataset.library)
    .filter(([tag]) => tag.includes(word.query) && !used.includes(tag))
    // Tags that start with the word come first; each group stays most used first.
    .sort(([a], [b]) => b.startsWith(word.query) - a.startsWith(word.query))
    .slice(0, SUGGESTIONS);

  // Keep the highlight while the word is unchanged.
  const same = suggestion && suggestion.word.start === word.start && suggestion.word.query === word.query;
  const { active, moved } = same ? suggestion : { active: 0, moved: false };

  suggestion = { trixElement, word, matches, active, moved };
  panel().querySelector('[role="listbox"]').replaceChildren(
    ...matches.map((match, i) => option(match, i, word.query)),
  );
  highlight(active);

  const empty = panel().querySelector('.tag-suggest-empty');
  empty.textContent = matches.length ? '' : emptyMessage(word.query, used);
  empty.hidden = matches.length > 0;
  panel().querySelector('.tag-suggest-hint').hidden = matches.length === 0;
  panel().hidden = false;
  place(trixElement, word);
}

// Waits for Trix to finish drawing, so that the caret can be measured.
function queueSuggest(e) {
  const trixElement = e.target;
  requestAnimationFrame(() => suggest(trixElement));
}

document.addEventListener('trix-change', queueSuggest);
document.addEventListener('trix-selection-change', queueSuggest);
document.addEventListener('trix-focus', queueSuggest);
document.addEventListener('trix-blur', closeSuggestions);
document.addEventListener('turbo:before-cache', closeSuggestions);

// While the list is open these keys belong to it. Enter only picks after an
// arrow key, so that otherwise it still makes the tag as typed.
window.addEventListener('keydown', (e) => {
  if (!suggestion || e.isComposing || e.metaKey || e.ctrlKey || e.altKey) return;
  if (e.target !== suggestion.trixElement) return;

  const count = suggestion.matches.length;
  // With nothing to pick, only Escape is the list's.
  if (!count && e.key !== 'Escape') return;
  if (e.key === 'ArrowDown' || e.key === 'ArrowUp') {
    if (e.shiftKey) return;
    suggestion.moved = true;
    highlight((suggestion.active + (e.key === 'ArrowDown' ? 1 : count - 1)) % count);
  } else if ((e.key === 'Tab' && !e.shiftKey) || (e.key === 'Enter' && !e.shiftKey && suggestion.moved)) {
    pick(suggestion.active);
  } else if (e.key === 'Escape') {
    dismissedAt = suggestion.word.start;
    closeSuggestions();
  } else {
    return;
  }

  e.preventDefault();
  e.stopImmediatePropagation();
}, true);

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
