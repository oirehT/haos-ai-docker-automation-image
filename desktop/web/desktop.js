// noVNC resolves its `path` from the web server root. Include the Home
// Assistant Ingress prefix from the page URL so its WebSocket uses Ingress.
const viewer = new URL("vnc.html", window.location.href);
const websocket = new URL("websockify", window.location.href);
viewer.searchParams.set("path", websocket.pathname.slice(1));
viewer.searchParams.set("autoconnect", "1");
viewer.searchParams.set("resize", "scale");
window.location.replace(viewer);
