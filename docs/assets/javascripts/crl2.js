// The live badge on the docs home page. The portal gateway serves a public
// /api/pulse: whether the game server is up and how many are playing, which
// any SA-MP server browser shows anyway. Served without the gateway (`mkdocs
// serve`) there is no such path, and the badge simply stays hidden.
(function () {
  "use strict";

  function esc(s) {
    return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) {
      return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c];
    });
  }

  function render(el, p) {
    if (!p) return;
    var parts = [];
    if (p.online) {
      parts.push('<span class="crl2-dot on"></span><b>Online now</b>');
      parts.push(esc(p.players) + " of " + esc(p.max_players) + " playing");
      if (p.hostname) parts.push(esc(p.hostname));
    } else {
      parts.push('<span class="crl2-dot"></span><b>Server offline</b>');
    }
    // The address players type into the client, when the operator publishes
    // one; it also replaces the one written into the join steps.
    if (p.connect) {
      parts.push("connect to <code>" + esc(p.connect) + "</code>");
      var addr = document.getElementById("crl2-address");
      if (addr) addr.textContent = p.connect;
    }
    el.innerHTML = parts.join(" · ");
    el.hidden = false;
  }

  function start() {
    var el = document.getElementById("crl2-pulse");
    if (!el || !window.fetch) return;
    var load = function () {
      fetch("/api/pulse", { headers: { Accept: "application/json" } })
        .then(function (r) { return r.ok ? r.json() : null; })
        .then(function (p) { render(el, p); })
        .catch(function () {});
    };
    load();
    setInterval(function () { if (!document.hidden) load(); }, 30000);
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", start);
  } else {
    start();
  }
})();
