// Menu bar popover: one card per machine. Data comes from the get_cards command (see mac-lite main.rs).
(function () {
  var tauri = window.__TAURI__ && window.__TAURI__.core;
  var box = document.getElementById("cards");
  var sum = document.getElementById("sum");
  var upd = document.getElementById("upd");
  var busy = false;

  function el(tag, cls, text) {
    var e = document.createElement(tag);
    if (cls) e.className = cls;
    if (text !== undefined) e.textContent = text;
    return e;
  }

  function stat(label, value) {
    var s = el("span");
    s.appendChild(el("span", "k", label + " "));
    s.appendChild(document.createTextNode(value));
    return s;
  }

  function card(c) {
    var cls = "card " + (c.online ? "on" : "off");
    if (c.worker_state === "paused") cls = "card paused";
    if (c.worker_state === "failing") cls = "card failing";
    var d = el("div", cls);
    var top = el("div", "row");
    top.appendChild(el("span", "name", c.name));
    var pills = el("span", "pills");
    pills.appendChild(el("span", "pill " + (c.online ? "online" : "offline"), c.online ? "online" : "offline"));
    pills.appendChild(el("span", "pill " + c.worker_state.replace(" ", "-"), c.worker_state));
    top.appendChild(pills);
    d.appendChild(top);
    var job = el("div", "job");
    job.appendChild(el("span", "k", "job "));
    job.appendChild(document.createTextNode(c.job || "none"));
    d.appendChild(job);
    var st = el("div", "stats");
    st.appendChild(stat("done today", c.done_today === null || c.done_today === undefined ? "n/a" : String(c.done_today)));
    st.appendChild(stat("queued", String(c.queued)));
    d.appendChild(st);
    if (c.extra && c.extra.length) d.appendChild(el("div", "extra", c.extra.join("   ")));
    if (c.last_result) d.appendChild(el("div", "last", "last " + c.last_result));
    if (c.log && c.log.length) {
      var lg = el("div", "log");
      c.log.forEach(function (l) { lg.appendChild(el("div", "", l)); });
      d.appendChild(lg);
    }
    if (c.note) d.appendChild(el("div", "note", c.note));
    d.appendChild(el("div", "ts", c.updated));
    return d;
  }

  function render(data) {
    var keep = box.scrollTop;
    box.textContent = "";
    var cards = (data && data.cards) || [];
    if (!cards.length) box.appendChild(el("div", "empty", "no machines configured"));
    cards.forEach(function (c) { box.appendChild(card(c)); });
    box.scrollTop = keep;
    var on = cards.filter(function (c) { return c.online; }).length;
    sum.textContent = on + " of " + cards.length + " online";
    upd.textContent = data && data.updated ? "updated " + data.updated : "";
  }

  function load() {
    if (busy) return;
    busy = true;
    var p = tauri ? tauri.invoke("get_cards") : fetch("mock/cards.json", { cache: "no-store" }).then(function (r) { return r.json(); });
    p.then(render).catch(function (e) {
      upd.textContent = "could not load: " + e;
    }).then(function () { busy = false; });
  }

  load();
  setInterval(function () { if (!document.hidden) load(); }, 3000);
  window.addEventListener("focus", load);
  document.addEventListener("visibilitychange", function () { if (!document.hidden) load(); });
})();
