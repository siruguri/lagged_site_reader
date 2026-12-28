// Opens Trix's link dialog (Cmd-K / Ctrl-K) just below the selected text,
// instead of at the top of the editor.
const GAP = 8;
const WIDTH = 400;

// Trix focuses the dialog's input before announcing the dialog, which can
// scroll the page up to where the dialog first appears.
let scrollBefore = null;
document.addEventListener('keydown', (e) => {
  if ((e.metaKey || e.ctrlKey) && e.key.toLowerCase() === 'k') scrollBefore = [window.scrollX, window.scrollY];
}, true);

document.addEventListener('trix-toolbar-dialog-show', (e) => {
  const { editor, toolbarElement } = e.target;
  const dialog = toolbarElement.querySelector('[data-trix-dialog][data-trix-active]');
  if (!dialog) return;

  if (scrollBefore) window.scrollTo(...scrollBefore);
  scrollBefore = null;

  const [start, end] = editor.getSelectedRange();
  const first = editor.getClientRectAtPosition(start);
  // The last selected character, so that a wrapped selection is not covered.
  const last = editor.getClientRectAtPosition(Math.max(start, end - 1));
  if (!first || !last) return;

  const origin = dialog.offsetParent.getBoundingClientRect();
  const width = Math.min(WIDTH, origin.width);
  dialog.style.width = `${width}px`;
  dialog.style.right = 'auto';
  dialog.style.left = `${Math.max(0, Math.min(first.left - origin.left, origin.width - width))}px`;
  dialog.style.top = `${last.bottom - origin.top + GAP}px`;
  // Only scrolls if the dialog would be out of sight.
  dialog.scrollIntoView({ block: 'nearest' });
});
