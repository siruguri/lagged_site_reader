const IDLE_TIMEOUT_MS = 3000;
let elapsedSeconds = 0;
let tickInterval = null;
let idleTimeout = null;
let activeField = null;

const formatTime = (totalSeconds) => {
  const minutes = Math.floor(totalSeconds / 60);
  const seconds = totalSeconds % 60;
  return `${minutes}:${String(seconds).padStart(2, '0')}`;
};

const updateDisplay = () => {
  const timerDisplay = document.getElementById('writing-timer');
  const durationField = document.getElementById('typing-duration-seconds');
  if (timerDisplay) timerDisplay.textContent = formatTime(elapsedSeconds);
  if (durationField) durationField.value = elapsedSeconds;
};

const stopTicking = () => {
  clearInterval(tickInterval);
  tickInterval = null;
};

const startTicking = () => {
  if (tickInterval) return;
  tickInterval = setInterval(() => {
    elapsedSeconds += 1;
    updateDisplay();
  }, 1000);
};

// Delegated so it works regardless of when this module loads relative to
// turbo:load, and survives the DOM being replaced by Turbo.
document.addEventListener('input', (e) => {
  const contentField = e.target.closest('trix-editor');
  if (!contentField) return;

  if (contentField !== activeField) {
    // New page/form: start a fresh timer
    stopTicking();
    activeField = contentField;
    elapsedSeconds = 0;
  }

  startTicking();
  clearTimeout(idleTimeout);
  idleTimeout = setTimeout(stopTicking, IDLE_TIMEOUT_MS);
});

document.addEventListener('turbo:load', updateDisplay);
updateDisplay();

// Plain writing editor: no file attachments.
document.addEventListener('trix-file-accept', (e) => e.preventDefault());
