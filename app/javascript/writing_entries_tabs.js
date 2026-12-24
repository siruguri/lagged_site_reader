document.addEventListener('click', (e) => {
  const selected = e.target.closest('.entry-tab');
  if (!selected) return;

  selected.parentElement.querySelectorAll('.entry-tab').forEach((tab) => {
    tab.setAttribute('aria-selected', tab === selected);
    document.getElementById(tab.getAttribute('aria-controls')).hidden = tab !== selected;
  });
});
