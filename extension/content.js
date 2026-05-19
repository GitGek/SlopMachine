const SITE_CONFIGS = {
  "chatgpt.com": {
    sendButton: 'button[data-testid="send-button"]',
    textArea: "#prompt-textarea",
    name: "ChatGPT",
  },
  "chat.openai.com": {
    sendButton: 'button[data-testid="send-button"]',
    textArea: "#prompt-textarea",
    name: "ChatGPT",
  },
  "claude.ai": {
    sendButton: [
      'button[aria-label="Send Message"]',
      'button[aria-label="Send message"]',
      'button[data-testid="send-message-btn"]',
      'button[aria-label="Send"]',
      'button[type="submit"]',
      'button svg polyline[points="22 2 15 22 11 13 2 9"]', // send arrow icon
    ].join(", "),
    textArea: '[contenteditable="true"], .ProseMirror, textarea',
    name: "Claude",
  },
  "gemini.google.com": {
    sendButton: 'button[aria-label="Send message"]',
    textArea: ".ql-editor",
    name: "Gemini",
  },
  "copilot.microsoft.com": {
    sendButton: 'button[aria-label="Submit"]',
    textArea: "#searchbox",
    name: "Copilot",
  },
};

let lastNotifyTime = 0;
const DEBOUNCE_MS = 3000;

// Direct persistent WebSocket — content scripts never suspend unlike service workers
let ws = null;
function connectWS() {
  ws = new WebSocket("ws://localhost:7777");
  ws.onopen = () => console.log("SlopMachine: connected");
  ws.onclose = () => { ws = null; setTimeout(connectWS, 3000); };
  ws.onerror = () => ws?.close();
}
connectWS();

function getSiteConfig() {
  const host = window.location.hostname.replace("www.", "");
  return SITE_CONFIGS[host] || null;
}

function notifyPromptSent(siteName) {
  const now = Date.now();
  if (now - lastNotifyTime < DEBOUNCE_MS) return;
  lastNotifyTime = now;

  const label =
    window.location.pathname.startsWith("/code") && siteName === "Claude"
      ? "Claude Code"
      : siteName;

  const msg = JSON.stringify({ type: "prompt_sent", site: label, timestamp: now });
  if (ws?.readyState === WebSocket.OPEN) {
    ws.send(msg);
  }
}

function observeSendButtons(config) {
  const observer = new MutationObserver(() => {
    patchButtons(config);
  });

  observer.observe(document.body, { childList: true, subtree: true });
  patchButtons(config);
}

function patchButtons(config) {
  const buttons = document.querySelectorAll(config.sendButton);
  buttons.forEach((btn) => {
    const target = btn.closest("button") || btn;
    if (target.dataset.slotPatched) return;
    target.dataset.slotPatched = "true";
    target.addEventListener("click", () => notifyPromptSent(config.name), {
      capture: true,
    });
  });
}

function observeEnterKey(config) {
  document.addEventListener(
    "keydown",
    (e) => {
      if (e.key === "Enter" && !e.shiftKey) {
        const active = document.activeElement;
        const textareas = document.querySelectorAll(config.textArea);
        for (const textarea of textareas) {
          if (
            textarea &&
            (textarea.contains(active) || active === textarea) &&
            (textarea.textContent || textarea.value || "").trim().length > 0
          ) {
            notifyPromptSent(config.name);
            break;
          }
        }
      }
    },
    { capture: true }
  );
}

function observeNetworkRequests(config) {
  const origFetch = window.fetch;
  window.fetch = function (...args) {
    const url = typeof args[0] === "string" ? args[0] : args[0]?.url || "";
    if (
      url.includes("/api/") &&
      (url.includes("message") || url.includes("completion") || url.includes("chat"))
    ) {
      const opts = args[1] || {};
      if (opts.method === "POST" || (!opts.method && typeof args[0] !== "string")) {
        notifyPromptSent(config.name);
      }
    }
    return origFetch.apply(this, args);
  };

  const origXHR = XMLHttpRequest.prototype.open;
  XMLHttpRequest.prototype.open = function (method, url, ...rest) {
    if (
      method === "POST" &&
      url &&
      (url.includes("message") || url.includes("completion") || url.includes("chat"))
    ) {
      this.addEventListener("loadstart", () => notifyPromptSent(config.name));
    }
    return origXHR.apply(this, [method, url, ...rest]);
  };
}

const config = getSiteConfig();
if (config) {
  observeSendButtons(config);
  observeEnterKey(config);
  observeNetworkRequests(config);
  console.log(`SlopMachine: watching ${config.name} on ${window.location.pathname}`);
}
