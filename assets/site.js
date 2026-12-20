(function () {
  var picker = document.querySelector("[data-picker]");
  if (!picker) return;

  var needPc = picker.getAttribute("data-need-pc") !== "false";
  var needGpu = picker.getAttribute("data-need-gpu") !== "false";
  var state = { pc: null, gpu: null };
  var storageKey = "opti:" + location.pathname;

  function save() {
    try { localStorage.setItem(storageKey, JSON.stringify(state)); } catch (e) {}
  }
  function load() {
    try {
      var raw = localStorage.getItem(storageKey);
      if (!raw) return;
      var parsed = JSON.parse(raw);
      if (parsed && typeof parsed === "object") {
        state.pc = parsed.pc || null;
        state.gpu = parsed.gpu || null;
      }
    } catch (e) {}
  }

  function ready() {
    return (!needPc || !!state.pc) && (!needGpu || !!state.gpu);
  }

  function setPressed(kind, value) {
    picker.querySelectorAll('[data-pick="' + kind + '"]').forEach(function (btn) {
      btn.setAttribute("aria-pressed", btn.getAttribute("data-value") === value ? "true" : "false");
    });
  }

  function apply() {
    setPressed("pc", state.pc);
    setPressed("gpu", state.gpu);

    var isReady = ready();
    document.querySelectorAll("[data-when-ready]").forEach(function (el) {
      el.classList.toggle("hide", !isReady);
    });
    document.querySelectorAll("[data-when-wait]").forEach(function (el) {
      el.classList.toggle("hide", isReady);
    });

    document.querySelectorAll("[data-pc]").forEach(function (el) {
      var want = el.getAttribute("data-pc").split(/\s+/);
      var ok = !needPc || (state.pc && want.indexOf(state.pc) !== -1);
      el.classList.toggle("hide", !(isReady && ok));
    });
    document.querySelectorAll("[data-gpu]").forEach(function (el) {
      var want = el.getAttribute("data-gpu").split(/\s+/);
      var ok = !needGpu || (state.gpu && want.indexOf(state.gpu) !== -1);
      el.classList.toggle("hide", !(isReady && ok));
    });
    document.querySelectorAll("[data-pc-gpu]").forEach(function (el) {
      var parts = el.getAttribute("data-pc-gpu").split(":");
      var okPc = !needPc || state.pc === parts[0];
      var okGpu = !needGpu || state.gpu === parts[1];
      el.classList.toggle("hide", !(isReady && okPc && okGpu));
    });

    var summaries = document.querySelectorAll("[data-pick-summary]");
    var message;
    if (!isReady) {
      message = "Сначала выберите компьютер и видеокарту — ниже появятся только ваши кнопки.";
    } else {
      var pcMap = { low: "слабый ПК / ноутбук", mid: "средний ПК", high: "мощный ПК" };
      var gpuMap = { nvidia: "NVIDIA", amd: "AMD", intel: "Intel" };
      var bits = [];
      if (state.pc) bits.push(pcMap[state.pc] || state.pc);
      if (state.gpu) bits.push(gpuMap[state.gpu] || state.gpu);
      message = "Готово: " + bits.join(" · ") + ". Ниже только ваши шаги и кнопки.";
    }
    summaries.forEach(function (summary) {
      summary.textContent = message;
    });
  }

  picker.addEventListener("click", function (event) {
    var btn = event.target.closest("[data-pick]");
    if (!btn) return;
    var kind = btn.getAttribute("data-pick");
    var value = btn.getAttribute("data-value");
    state[kind] = value;
    save();
    apply();
    var next = document.querySelector("[data-when-ready]:not(.hide)");
    if (ready() && next) next.scrollIntoView({ behavior: "smooth", block: "start" });
  });

  load();
  apply();
})();
