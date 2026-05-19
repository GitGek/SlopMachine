let ws = null;
let reconnectTimer = null;
let pendingMsg = null;

function connect(onReady) {
  if (ws && ws.readyState === WebSocket.OPEN) {
    onReady?.();
    return;
  }
  if (ws && ws.readyState === WebSocket.CONNECTING) {
    ws.addEventListener("open", () => onReady?.(), { once: true });
    return;
  }

  ws = new WebSocket("ws://localhost:7777");

  ws.onopen = () => {
    console.log("Connected to SlopMachine");
    if (reconnectTimer) {
      clearInterval(reconnectTimer);
      reconnectTimer = null;
    }
    onReady?.();
  };

  ws.onclose = () => {
    console.log("Disconnected, retrying...");
    ws = null;
    if (!reconnectTimer) {
      reconnectTimer = setInterval(() => connect(), 3000);
    }
  };

  ws.onerror = () => {
    ws?.close();
  };
}

connect();

chrome.runtime.onMessage.addListener((msg) => {
  if (msg.type !== "prompt_sent") return;

  connect(() => {
    if (ws?.readyState === WebSocket.OPEN) {
      ws.send(JSON.stringify(msg));
      console.log(`SlopMachine spin from ${msg.site}`);
    }
  });
});
