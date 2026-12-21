const container = document.getElementById("authCard");
const loginLink = document.getElementById("loginLink");
const registerLink = document.getElementById("registerLink");
let flashTimer;

function playTransition() {
  container.classList.remove("transitioning");
  void container.offsetWidth;
  container.classList.add("transitioning");
  clearTimeout(flashTimer);
  flashTimer = window.setTimeout(() => {
    container.classList.remove("transitioning");
  }, 700);
}

registerLink.addEventListener("click", (event) => {
  event.preventDefault();
  container.classList.add("active");
  playTransition();
  document.getElementById("registerUsername").focus({ preventScroll: true });
});

loginLink.addEventListener("click", (event) => {
  event.preventDefault();
  container.classList.remove("active");
  playTransition();
  document.getElementById("loginUsername").focus({ preventScroll: true });
});

document.querySelectorAll(".password-toggle").forEach((toggle) => {
  toggle.addEventListener("click", () => {
    const input = document.getElementById(toggle.dataset.target);
    const showing = input.type === "text";

    input.type = showing ? "password" : "text";
    toggle.setAttribute("aria-pressed", String(!showing));
    toggle.setAttribute("aria-label", showing ? "Show password" : "Hide password");
  });
});

function showError(input, message) {
  const error = document.getElementById(input.id + "Error");
  error.textContent = message;
  input.setAttribute("aria-invalid", message ? "true" : "false");
}

function validateForm(form) {
  let valid = true;
  const fields = form.querySelectorAll("input");

  fields.forEach((input) => {
    let message = "";

    if (!input.value.trim()) {
      message = "This field is required.";
    } else if (input.type === "email" && !input.validity.valid) {
      message = "Enter a valid email address.";
    } else if (input.type === "password" && input.value.length < 6) {
      message = "Password must be at least 6 characters.";
    }

    showError(input, message);
    if (message && valid) valid = false;
  });

  return valid;
}

document.querySelectorAll(".input-box input").forEach((input) => {
  input.addEventListener("input", () => {
    if (input.getAttribute("aria-invalid") === "true") {
      showError(input, "");
    }
  });
});

document.getElementById("loginForm").addEventListener("submit", (event) => {
  event.preventDefault();
  const status = document.getElementById("loginStatus");
  status.textContent = "";

  if (!validateForm(event.currentTarget)) return;

  status.textContent = "Details look good. Connect your login API to continue.";
});

document.getElementById("registerForm").addEventListener("submit", (event) => {
  event.preventDefault();
  const status = document.getElementById("registerStatus");
  status.textContent = "";

  if (!validateForm(event.currentTarget)) return;

  status.textContent = "Details look good. Connect your registration API to continue.";
});