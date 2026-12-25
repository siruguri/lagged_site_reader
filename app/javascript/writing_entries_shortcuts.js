// Cmd-S / Ctrl-S presses the editor's Submit or Save button instead of
// opening the browser's "Save page" dialog.
document.addEventListener('keydown', (e) => {
  if (!(e.metaKey || e.ctrlKey) || e.altKey || e.shiftKey || e.key.toLowerCase() !== 's') return;

  const submit = document.querySelector('.doc-title')?.form.querySelector('[type="submit"]');
  if (!submit) return;

  e.preventDefault();
  // click() does nothing while Turbo has the button disabled mid-save.
  if (!e.repeat) submit.click();
});
