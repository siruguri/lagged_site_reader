// Makes Enter start a new <p> in Trix; Shift+Enter still inserts a <br>.
// Lists, quotes and other formatted blocks keep Trix's own Enter behaviour.
// Relies on Trix internals (editorController.composition), so re-check after
// upgrading Trix.
window.Trix.config.blockAttributes.default.tagName = 'p';

let shiftHeld = false;
document.addEventListener('keydown', (e) => { shiftHeld = e.shiftKey; }, true);

// Capture phase, so this runs before Trix's own beforeinput handler.
document.addEventListener('beforeinput', (e) => {
  if (e.inputType !== 'insertParagraph' || shiftHeld) return;

  const editor = e.target.closest?.('trix-editor');
  const composition = editor?.editorController.composition;
  if (!composition || composition.getBlock().hasAttributes()) return;

  e.preventDefault();
  e.stopImmediatePropagation();
  editor.editor.recordUndoEntry('Paragraph');
  composition.insertBlockBreak();
}, true);
