document.addEventListener('click', async (e) => {
  const promptBtn = e.target.closest('#get-prompt-btn');
  if (!promptBtn) return;

  e.preventDefault();
  const spinner = document.getElementById('prompt-spinner');
  promptBtn.disabled = true;
  spinner?.classList.remove('hidden');

  try {
    const response = await fetch('/writing_prompt.json');
    const data = await response.json();
    const titleField = document.querySelector('textarea[name="writing_entry[title]"]');

    if (data.prompt && titleField) {
      titleField.value = data.prompt;
    }
  } finally {
    promptBtn.disabled = false;
    spinner?.classList.add('hidden');
  }
});

// The title wraps like a heading but stays a single line: Enter moves to the body.
document.addEventListener('keydown', (e) => {
  if (e.key !== 'Enter' || e.isComposing || !e.target.matches('.doc-title')) return;

  e.preventDefault();
  e.target.form.querySelector('trix-editor')?.focus();
});

// Pasted text can carry line breaks into the title.
document.addEventListener('input', (e) => {
  if (!e.target.matches('.doc-title') || !/[\r\n]/.test(e.target.value)) return;

  e.target.value = e.target.value.replace(/[\r\n]+/g, ' ');
});
