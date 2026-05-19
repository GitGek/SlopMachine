const { WebSocketServer } = require("ws");
const net = require("net");

const WS_PORT = 7777;
const TCP_PORT = 7778;

const wss = new WebSocketServer({ port: WS_PORT });
console.log(`WebSocket bridge on ws://localhost:${WS_PORT}`);

wss.on("connection", (ws) => {
  console.log("Extension connected");
  ws.on("message", (data) => {
    const msg = data.toString();
    console.log("Forwarding:", msg);
    const client = new net.Socket();
    client.connect(TCP_PORT, "localhost", () => {
      client.write(msg);
      client.destroy();
    });
    client.on("error", (err) => {
      console.error("TCP forward failed:", err.message);
    });
  });
});
