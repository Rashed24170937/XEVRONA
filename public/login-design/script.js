const container = document.getElementById("authCard");
const loginForm = document.getElementById("loginForm");
const registerForm = document.getElementById("registerForm");
const verifyBox = document.getElementById("verifyBox");
const verifyForm = document.getElementById("verifyForm");
const loginLink = document.getElementById("registerLink");
const registerLink = document.getElementById("loginLink");

let verifyMode = "login";
let verifyEmail = "";
let verifyName = "";
let verifyPassword = "";
let flashTimer;

function playTransition() {
  container.classList.remove("transitioning");
  void container.offsetWidth;
  container.classList.add("transitioning");
  clearTimeout(flashTimer);
  flashTimer = window.setTimeout(() => container.classList.remove("transitioning"), 700);
}

loginLink.addEventListener("click", (event) => {
  event.preventDefault();
  container.classList.add("active");
  playTransition();
  document.getElementById("registerUsername").focus({ preventScroll: true });
});

registerLink.addEventListener("click", (event) => {
  event.preventDefault();
  container.classList.remove("active");
  playTransition();
  document.getElementById("loginEmail").focus({ preventScroll: true });
});

document.querySelectorAll(".password-toggle").forEach((toggle) => {
  toggle.addEventListener("click", () => {
    const input = document.getElementById(toggle.dataset.target);
    const showing = input.type === "text";
    input.type = showing ? "password" : "text";
    toggle.setAttribute("aria-pressed", String(!showing));
    toggle.setAttribute("aria-label", showing ? "Show password" : "Hide password");
    toggle.innerHTML = showing
      ? '<svg viewBox="0 0 24 24"><path d="M2 12s3.6-7 10-7 10 7 10 7-3.6 7-10 7S2 12 2 12Z"></path><circle cx="12" cy="12" r="3"></circle></svg>'
      : '<svg viewBox="0 0 24 24"><path d="M3 3l18 18"></path><path d="M10.6 10.6a2 2 0 0 0 2.8 2.8"></path><path d="M9.9 5.2A10.8 10.8 0 0 1 12 5c6.4 0 10 7 10 7a17 17 0 0 1-3.1 3.9"></path><path d="M6.2 6.2C3.5 8 2 12 2 12s3.6 7 10 7a10.8 10.8 0 0 0 4.1-.8"></path></svg>';
  });
});

function showError(input, message) {
  const error = document.getElementById(input.id + "Error");
  if (error) error.textContent = message;
  input.setAttribute("aria-invalid", message ? "true" : "false");
}

function validateForm(form) {
  let valid = true;
  form.querySelectorAll("input").forEach((input) => {
    let message = "";
    if (!input.value.trim()) message = "This field is required.";
    else if (input.type === "email" && !input.validity.valid) message = "Enter a valid email address.";
    else if (input.type === "password" && input.value.length < 6) message = "Password must be at least 6 characters.";
    else if (input.type === "password" && input.maxLength > 0 && input.value.length > input.maxLength) message = "Password must be 15 characters or fewer.";
    showError(input, message);
    if (message) valid = false;
  });
  return valid;
}

document.querySelectorAll(".input-box input").forEach((input) => {
  input.addEventListener("input", () => {
    if (input.getAttribute("aria-invalid") === "true") showError(input, "");
  });
});

async function post(url, body) {
  const response = await fetch(url, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(body)
  });
  const data = await response.json().catch(() => ({}));
  if (!response.ok) throw new Error(data.error || "Something went wrong. Please try again.");
  return data;
}

function openVerification(mode, email, name, password) {
  verifyMode = mode;
  verifyEmail = email;
  verifyName = name;
  verifyPassword = password;
  loginForm.closest(".form-box").hidden = true;
  registerForm.closest(".form-box").hidden = true;
  verifyBox.hidden = false;
  document.getElementById("verifyTitle").textContent = mode === "register" ? "Verify your account" : "Verify your login";
  document.getElementById("verifyCopy").textContent = "Enter the 6-digit code sent to " + email + ". It expires in 10 minutes.";
  document.getElementById("verifyStatus").textContent = "";
  document.getElementById("verifyCode").value = "";
  document.getElementById("verifyCode").focus();
}

function closeVerification() {
  verifyBox.hidden = true;
  loginForm.closest(".form-box").hidden = false;
  registerForm.closest(".form-box").hidden = false;
  document.getElementById(container.classList.contains("active") ? "registerUsername" : "loginEmail").focus();
}

document.getElementById("loginForm").addEventListener("submit", async (event) => {
  event.preventDefault();
  const status = document.getElementById("loginStatus");
  status.textContent = "";
  if (!validateForm(event.currentTarget)) return;
  const email = document.getElementById("loginEmail").value.trim();
  const password = document.getElementById("loginPassword").value;
  const button = event.currentTarget.querySelector(".btn");
  button.disabled = true;
  try {
    await post("/api/customer/password-login", { email, password });
    openVerification("login", email, "", "");
  } catch (error) {
    status.textContent = error.message;
  } finally {
    button.disabled = false;
  }
});

document.getElementById("registerForm").addEventListener("submit", async (event) => {
  event.preventDefault();
  const status = document.getElementById("registerStatus");
  status.textContent = "";
  if (!validateForm(event.currentTarget)) return;
  const name = document.getElementById("registerUsername").value.trim();
  const email = document.getElementById("registerEmail").value.trim();
  const password = document.getElementById("registerPassword").value;
  const button = event.currentTarget.querySelector(".btn");
  button.disabled = true;
  try {
    await post("/api/customer/register/request", { name, email, password });
    openVerification("register", email, name, password);
  } catch (error) {
    status.textContent = error.message;
  } finally {
    button.disabled = false;
  }
});

document.getElementById("verifyCode").addEventListener("input", (event) => {
  event.target.value = event.target.value.replace(/\D/g, "").slice(0, 6);
  showError(event.target, "");
});

verifyForm.addEventListener("submit", async (event) => {
  event.preventDefault();
  const codeInput = document.getElementById("verifyCode");
  const status = document.getElementById("verifyStatus");
  const button = verifyForm.querySelector(".btn");
  if (!/^\d{6}$/.test(codeInput.value)) {
    showError(codeInput, "Enter the 6-digit code.");
    return;
  }
  button.disabled = true;
  status.textContent = "";
  try {
    const data = verifyMode === "register"
      ? await post("/api/customer/register/verify", { name: verifyName, email: verifyEmail, password: verifyPassword, code: codeInput.value })
      : await post("/api/customer/otp/verify", { email: verifyEmail, code: codeInput.value });
    if (data.secondFactorRequired) {
      codeInput.value = "";
      document.getElementById("verifyCopy").textContent = "One more security code was sent to " + verifyEmail + ". Enter it to finish signing in.";
      status.textContent = "Additional verification is required.";
      codeInput.focus();
      return;
    }
    window.location.href = data.redirect || "/";
  } catch (error) {
    status.textContent = error.message;
  } finally {
    button.disabled = false;
  }
});

document.getElementById("backToForm").addEventListener("click", closeVerification);
