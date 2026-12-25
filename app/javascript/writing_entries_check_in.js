// Opens and closes the check-in panel. Checking in itself is a form submit.
const setPanel = (open) => {
  const panel = document.querySelector('.check-in-panel');
  if (!panel) return;

  panel.hidden = !open;
  document.querySelector('.check-in-open').setAttribute('aria-expanded', open);
  if (open) document.getElementById('version_note').focus();
};

document.addEventListener('click', (e) => {
  if (e.target.closest('.check-in-open')) setPanel(document.querySelector('.check-in-panel').hidden);
  else if (e.target.closest('.check-in-cancel') || !e.target.closest('.check-in-panel')) setPanel(false);

  const history = document.querySelector('.version-history[open]');
  if (history && !history.contains(e.target)) history.open = false;
});

document.addEventListener('keydown', (e) => {
  if (e.key === 'Escape') setPanel(false);

  // Enter in the note checks in, rather than pressing the editor's Save button.
  if (e.key === 'Enter' && e.target.matches('.check-in-note') && !e.isComposing) {
    e.preventDefault();
    document.querySelector('.check-in-confirm').click();
  }
});

// Typing in the editor means there are changes that haven't been saved.
document.addEventListener('input', (e) => {
  if (!e.target.matches('.doc-title, trix-editor')) return;

  const history = document.querySelector('.version-history');
  if (!history) return;

  history.dataset.versionState = 'changed';
  history.querySelector('.version-label').textContent = 'Unsaved changes';
  document.querySelector('.check-in-open').disabled = false;
});
