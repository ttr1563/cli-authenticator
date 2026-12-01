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
