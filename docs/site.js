const methods = Array.from(document.querySelectorAll(".install-methods details"));

function openLinkedMethod() {
  const target = methods.find(method => window.location.hash === "#" + method.id);
  if (target) target.open = true;
  return Boolean(target);
}

if (!openLinkedMethod()) {
  const platform = (navigator.userAgentData?.platform || navigator.platform || "").toLowerCase();
  const platformName = platform.includes("mac") ? "macos" : platform.includes("linux") ? "linux" : "windows";
  for (const method of methods) method.open = method.dataset.platform === platformName;
}
window.addEventListener("hashchange", openLinkedMethod);

const picker = document.querySelector(".demo-picker");
const demoSearch = picker.querySelector("input");
const demoAccounts = [...picker.querySelectorAll(".demo-accounts button")];
const demoEmpty = picker.querySelector(".demo-empty");
const demoCode = picker.querySelector("strong");
const demoTime = document.getElementById("demo-time");
const demoCopy = picker.querySelector(".demo-copy");
const demoDetail = picker.querySelector(".demo-detail");
const demoReopen = document.querySelector(".demo-reopen");
const copyAvailable = Boolean(navigator.clipboard?.writeText);
const demoNavigation = demoDetail.textContent;
const exampleCodes = [["420381", "051872"], ["768204", "319504"]];
let demoStart = performance.now() - 12000;
let selected = demoAccounts[0];
let copyNotice;

function updateDemoCode() {
  if (!selected) {
    demoCode.textContent = "—";
    demoTime.textContent = "";
    return;
  }
  const elapsed = Math.floor((performance.now() - demoStart) / 1000);
  demoCode.textContent = exampleCodes[demoAccounts.indexOf(selected)][Math.floor(elapsed / 30) % 2];
  demoTime.textContent = "(" + (30 - elapsed % 30) + "s remaining)";
}

function selectDemoAccount(account) {
  selected = account;
  demoEmpty.hidden = Boolean(account);
  demoCopy.disabled = !account;
  for (const row of demoAccounts) row.setAttribute("aria-pressed", row === account);
  updateDemoCode();
}

function filterDemoAccounts() {
  const query = demoSearch.value.trim().toLowerCase();
  for (const account of demoAccounts) account.hidden = !account.textContent.toLowerCase().includes(query);
  selectDemoAccount(demoAccounts.find(account => !account.hidden));
}

async function copyDemoCode() {
  if (!selected) return;
  updateDemoCode();
  try {
    await navigator.clipboard.writeText(demoCode.textContent);
    demoDetail.textContent = "Code copied.";
  } catch {
    demoDetail.textContent = "Clipboard copy failed.";
  }
  window.clearTimeout(copyNotice);
  copyNotice = window.setTimeout(() => { demoDetail.textContent = demoNavigation; }, 2500);
}

if (copyAvailable) {
  demoCopy.hidden = false;
  picker.querySelector(".demo-copy-key").hidden = false;
  demoCopy.addEventListener("click", copyDemoCode);
}
demoSearch.disabled = false;
demoSearch.addEventListener("input", filterDemoAccounts);
for (const account of demoAccounts) {
  account.disabled = false;
  account.addEventListener("click", () => selectDemoAccount(account));
  account.addEventListener("focus", () => selectDemoAccount(account));
}
picker.addEventListener("keydown", event => {
  const searching = event.target === demoSearch;
  if (event.isComposing || event.altKey || event.ctrlKey || event.metaKey) return;
  if (event.key === "ArrowUp" || event.key === "ArrowDown") {
    const visible = demoAccounts.filter(account => !account.hidden);
    const next = visible.indexOf(selected) + (event.key === "ArrowUp" ? -1 : 1);
    (visible[next] || selected || picker).focus();
  } else if (!searching && ["Home", "End", "PageUp", "PageDown"].includes(event.key)) {
    const visible = demoAccounts.filter(account => !account.hidden);
    const first = event.key === "Home" || event.key === "PageUp";
    (visible[first ? 0 : visible.length - 1] || picker).focus();
  } else if (!searching && copyAvailable && ["Enter", " ", "c"].includes(event.key)) {
    copyDemoCode();
  } else if (!searching && event.key === "/") {
    demoSearch.focus();
  } else if (searching && (event.key === "Enter" || event.key === "Escape")) {
    (selected || picker).focus();
  } else if (!searching && event.key === "Escape") {
    demoSearch.value = "";
    filterDemoAccounts();
    selected.focus();
  } else if (!searching && event.key === "q") {
    picker.hidden = true;
    demoReopen.hidden = false;
    demoReopen.focus();
  } else {
    return;
  }
  event.preventDefault();
});
demoReopen.addEventListener("click", () => {
  demoStart = performance.now() - 12000;
  demoSearch.value = "";
  filterDemoAccounts();
  picker.hidden = false;
  demoReopen.hidden = true;
  selected.focus();
});
window.setInterval(updateDemoCode, 1000);

const status = document.getElementById("copy-status");
if (navigator.clipboard?.writeText) {
  for (const button of document.querySelectorAll(".copy")) {
    button.hidden = false;
    button.addEventListener("click", async () => {
      try {
        const snippet = button.closest(".snippet").querySelector("code");
        await navigator.clipboard.writeText(snippet.textContent);
        button.textContent = "コピー済み";
        status.textContent = "コマンドをコピーしました。";
        window.setTimeout(() => { button.textContent = "コピー"; }, 1600);
      } catch {
        status.textContent = "コピーできませんでした。コードを選択してコピーしてください。";
        button.textContent = "コピー失敗";
      }
    });
  }
}
