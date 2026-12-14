window.WM = window.WM || {};

(function () {
  const state = {
    view: "grid",
    machine: null,
    tab: "log",
    snap: null
  };

  let refreshing = false;

  function renderHeader(snap) {
    const hdr = document.getElementById('hdr');
    hdr.innerHTML = ''; // Clear existing content

    const title = WM.w.el('span', 'title', 'KINETIC WORKERS');
    title.style.color = '#e0303a'; // Red accent
    hdr.appendChild(title);

    const onlineCount = WM.w.el('span', 'status', `${snap.online_count}/4 online`);
    hdr.appendChild(onlineCount);

    const queuedTotal = WM.w.el('span', 'status', `${snap.queued_total} queued`);
    hdr.appendChild(queuedTotal);

    const updated = WM.w.el('span', 'updated', `updated ${snap.updated}`);
    updated.style.color = '#7c828c'; // Dim text
    hdr.appendChild(updated);
  }

  async function tick() {
    if (document.hidden) {
      setTimeout(tick, 2000);
      return;
    }

    try {
      if (state.view === "grid") {
        const snap = await WM.api.getSnapshot();
        state.snap = snap;
        renderHeader(snap);
        WM.grid.render(document.getElementById('view'), snap, open);
      } else if (state.view === "detail") {
        const snap = await WM.api.getSnapshot();
        state.snap = snap;
        renderHeader(snap);
        const detail = await WM.api.getDetail(state.machine);
        WM.detail.render(document.getElementById('view'), detail, { tab: state.tab }, handlers);
      }
    } catch (error) {
      showToast("offline: " + error.message);
    }

    setTimeout(tick, 2000);
  }

  function showToast(message) {
    const toast = document.getElementById('toast');
    toast.textContent = message;
    toast.classList.add('visible');
    setTimeout(() => {
      toast.classList.remove('visible');
    }, 3000);
  }

  function open(id) {
    state.view = "detail";
    state.machine = id;
    refresh();
  }

  const handlers = {
    onBack: () => {
      state.view = "grid";
      refresh();
    },
    onTab: (name) => {
      state.tab = name;
      refresh();
    },
    onControl: async (req) => {
      try {
        const result = await WM.api.control(req);
        showToast(result.message);
      } catch (error) {
        showToast("control failed: " + error.message);
      }
      refresh();
    }
  };

  function refresh() {
    if (!refreshing) {
      refreshing = true;
      tick().then(() => {
        refreshing = false;
      });
    }
  }

  document.addEventListener('keydown', (event) => {
    if (event.key === 'Escape') {
      state.view = "grid";
      refresh();
    }
  });

  // Start the first tick
  document.addEventListener('DOMContentLoaded', tick);
})();
