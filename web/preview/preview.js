(() => {
  "use strict";

  const frame = document.getElementById("frame");
  const wrap = document.getElementById("frame-wrap");
  const stage = document.getElementById("stage");
  const sizeLabel = document.getElementById("size-label");
  const fitInput = document.getElementById("fit");
  const customW = document.getElementById("custom-w");
  const customH = document.getElementById("custom-h");
  const presets = Array.from(
    document.querySelectorAll("#presets button[data-w]")
  );

  const STORAGE = {
    w: "flind.preview.width",
    h: "flind.preview.height",
    fit: "flind.preview.fit",
  };

  let width = readNumber(STORAGE.w, 1280);
  let height = readNumber(STORAGE.h, 800);
  let fit = readBool(STORAGE.fit, true);

  function readNumber(key, fallback) {
    try {
      const value = Number(localStorage.getItem(key));
      return Number.isFinite(value) && value >= 240 ? value : fallback;
    } catch (_) {
      return fallback;
    }
  }

  function readBool(key, fallback) {
    try {
      const value = localStorage.getItem(key);
      return value === null ? fallback : value === "1";
    } catch (_) {
      return fallback;
    }
  }

  function persist() {
    try {
      localStorage.setItem(STORAGE.w, String(width));
      localStorage.setItem(STORAGE.h, String(height));
      localStorage.setItem(STORAGE.fit, fit ? "1" : "0");
    } catch (_) {
      // Storage can be unavailable (private mode); the preview still works.
    }
  }

  function clamp(value, min, max) {
    return Math.min(max, Math.max(min, Math.round(value)));
  }

  function apply() {
    frame.style.width = width + "px";
    frame.style.height = height + "px";

    const availableW = Math.max(0, stage.clientWidth - 48);
    const availableH = Math.max(0, stage.clientHeight - 48);
    const scale = fit
      ? Math.min(1, availableW / width, availableH / height)
      : 1;

    frame.style.transform = scale === 1 ? "none" : `scale(${scale})`;
    wrap.style.width = Math.ceil(width * scale) + "px";
    wrap.style.height = Math.ceil(height * scale) + "px";

    customW.value = String(width);
    customH.value = String(height);
    fitInput.checked = fit;

    for (const button of presets) {
      const active =
        Number(button.dataset.w) === width && Number(button.dataset.h) === height;
      button.setAttribute("aria-pressed", active ? "true" : "false");
    }

    const scaleText =
      scale < 1 ? ` · ${Math.round(scale * 100)}%` : "";
    sizeLabel.textContent = `${width} × ${height}${scaleText}`;
  }

  function setSize(nextWidth, nextHeight) {
    width = clamp(nextWidth, 240, 3840);
    height = clamp(nextHeight, 240, 2160);
    apply();
    persist();
  }

  for (const button of presets) {
    button.addEventListener("click", () => {
      setSize(Number(button.dataset.w), Number(button.dataset.h));
    });
  }

  document.getElementById("apply").addEventListener("click", () => {
    setSize(Number(customW.value), Number(customH.value));
  });

  customW.addEventListener("keydown", (event) => {
    if (event.key === "Enter") {
      setSize(Number(customW.value), Number(customH.value));
    }
  });
  customH.addEventListener("keydown", (event) => {
    if (event.key === "Enter") {
      setSize(Number(customW.value), Number(customH.value));
    }
  });

  fitInput.addEventListener("change", () => {
    fit = fitInput.checked;
    apply();
    persist();
  });

  document.getElementById("reload").addEventListener("click", () => {
    if (frame.contentWindow) {
      frame.contentWindow.location.reload();
    } else {
      frame.src = frame.src;
    }
  });

  window.addEventListener("resize", apply);

  document.addEventListener("keydown", (event) => {
    const target = event.target;
    if (target instanceof HTMLInputElement) {
      return;
    }
    const index = Number(event.key) - 1;
    if (Number.isInteger(index) && index >= 0 && index < presets.length) {
      const button = presets[index];
      setSize(Number(button.dataset.w), Number(button.dataset.h));
    }
  });

  apply();
})();
