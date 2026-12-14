// Worker Monitor API glue (contract file, see DESIGN.md). Uses Tauri when present, else the mock JSON files.
window.WM = window.WM || {};
(function () {
  const tauri = window.__TAURI__ && window.__TAURI__.core;
  async function mock(name) {
    const r = await fetch("mock/" + name + ".json", { cache: "no-store" });
    return r.json();
  }
  WM.api = {
    isMock: !tauri,
    getSnapshot: function () {
      return tauri ? tauri.invoke("get_snapshot") : mock("snapshot");
    },
    getDetail: function (id) {
      return tauri ? tauri.invoke("get_detail", { machine: id }) : mock("detail");
    },
    control: function (req) {
      if (tauri) return tauri.invoke("control", { req: req });
      return Promise.resolve({ ok: true, message: "mock: " + req.action + " " + req.job_id });
    }
  };
})();
