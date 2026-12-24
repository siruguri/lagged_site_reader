document.addEventListener("click", function (event) {
  var button = event.target.closest(".status-toggle[data-toggle-status-url]");
  if (!button) return;

  var url = button.dataset.toggleStatusUrl;
  var csrfToken = document.querySelector('meta[name="csrf-token"]');

  button.disabled = true;
  fetch(url, {
    method: "PATCH",
    headers: {
      "Accept": "application/json",
      "X-CSRF-Token": csrfToken ? csrfToken.content : ""
    },
    credentials: "same-origin"
  })
    .then(function (res) { return res.ok ? res.json() : Promise.reject(res); })
    .then(function (data) {
      button.classList.remove("draft", "published");
      button.classList.add(data.status);
      button.setAttribute("aria-pressed", data.status === "published");
      button.querySelector(".status-label").textContent =
        data.status.charAt(0).toUpperCase() + data.status.slice(1);
    })
    .catch(function (err) { console.error("toggle status failed", err); })
    .finally(function () { button.disabled = false; });
});
