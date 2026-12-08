// host.js — the browser side of the machine.
//
// Loads vm.wasm, forwards the mouse and keyboard into it, and once per
// animation frame asks it to run; when it reports a changed screen, its RGBA
// buffer is copied to the canvas, scaled up by the zoom. A start screen
// covers the canvas until Smalltalk shows its Display. The Transcript also
// goes to the browser's console.
//
// Keep EV and MOD in sync with vm/machine.h.
"use strict";

const EV = { MOUSE_MOVE: 1, MOUSE_DOWN: 2, MOUSE_UP: 3, KEY_DOWN: 4, KEY_UP: 5 };
const MOD = { CONTROL: 0x01, META: 0x02, COMMAND: 0x04, SHIFT: 0x10 };

// Keys that are not characters, as the control characters Smalltalk-80
// reads for them.
const CONTROL = { Enter: 13, Backspace: 8, Tab: 9, Escape: 27, Delete: 127,
                  ArrowLeft: 28, ArrowRight: 29, ArrowUp: 30, ArrowDown: 31 };

function mods(e) {
  return (e.ctrlKey ? MOD.CONTROL : 0) | (e.altKey ? MOD.META : 0) |
         (e.metaKey ? MOD.COMMAND : 0) | (e.shiftKey ? MOD.SHIFT : 0);
}

// The machine's console: the Transcript, and the interpreter's complaints,
// a line at a time to the browser's console.
let memory = null, line = "";
function hostWrite(ptr, n) {
  const bytes = new Uint8Array(memory.buffer, ptr, n);
  for (const b of bytes) {
    if (b === 10) { console.log(line); line = ""; }
    else line += String.fromCharCode(b);     // Latin-1, as the machine's Strings
  }
}
// ---- snapshots ------------------------------------------------------------------
//
// Smalltalk snapshot hands over the object memory: a header, the object
// table and the heap, which go into IndexedDB as one buffer. At the next
// start they are copied back into the machine's memory and resumed, unless
// the page's address has ?fresh. The machine checks that the snapshot is
// of the image it carries, and whole; if not, it starts afresh.

// Two editions, one machine: Smalltalk-80 (balloon.html) and the Star
// desktop (star.html, or ?star); each has its own saved image, and they
// share the files.
const EDITION = /star[^/]*$/.test(location.pathname) || new URLSearchParams(location.search).has("star") ? 1 : 0;
const DB_NAME = "balloon", DB_STORE = "snapshots", DB_KEY = EDITION ? "star" : "image", FILE_STORE = "files";

function openDB() {
  return new Promise((resolve, reject) => {
    const r = indexedDB.open(DB_NAME, 2);
    r.onupgradeneeded = () => {
      const db = r.result;
      if (!db.objectStoreNames.contains(DB_STORE)) db.createObjectStore(DB_STORE);
      if (!db.objectStoreNames.contains(FILE_STORE)) db.createObjectStore(FILE_STORE);
    };
    r.onsuccess = () => resolve(r.result);
    r.onerror = () => reject(r.error);
  });
}

async function withStore(mode, f, store = DB_STORE) {
  try {
    const db = await openDB();
    return await new Promise(resolve => {
      const req = f(db.transaction(store, mode).objectStore(store));
      req.onsuccess = () => resolve(req.result);
      req.onerror = () => resolve(null);
    });
  } catch (e) { return null; }
}

let saves = 0;   // snapshots handed to IndexedDB, for saveBeforeLeaving

function hostSnapshot(hp, hn, tp, tn, pp, pn) {
  saves++;
  const bytes = new Uint8Array(hn + tn + pn);
  bytes.set(new Uint8Array(memory.buffer, hp, hn), 0);
  bytes.set(new Uint8Array(memory.buffer, tp, tn), hn);
  bytes.set(new Uint8Array(memory.buffer, pp, pn), hn + tn);
  withStore("readwrite", s => s.put(bytes.buffer, DB_KEY))
    .then(() => showStatus(`saved  -  ${(bytes.length / 1048576).toFixed(1)} MB`));
  return 1;
}

function hostForget() {
  withStore("readwrite", s => s.delete(DB_KEY));
}

// ---- files ----------------------------------------------------------------------
//
// The machine's files (FileDirectory, Disk) are a flat directory of named
// bytes, kept in IndexedDB beside the snapshot, and apart from it: forget
// saved image leaves them. They are read into `files` before the machine
// starts, since its primitives cannot wait; each change is written back at
// once. Files dropped on the page are added; export gives one back as a
// download. Names and contents are Latin-1, as the machine's Strings.

const FILE = { NAMES: 0, SIZE: 1, READ: 2, WRITE: 3, DELETE: 4, RENAME: 5, EXPORT: 6, PRINT: 7 };
const files = new Map();

const latin1 = bytes => { let s = ""; for (const b of bytes) s += String.fromCharCode(b); return s; };
const unlatin1 = s => Uint8Array.from(s, c => { const k = c.charCodeAt(0); return k < 256 ? k : 63; });

async function loadFiles() {
  const keys = await withStore("readonly", s => s.getAllKeys(), FILE_STORE) || [];
  const values = await withStore("readonly", s => s.getAll(), FILE_STORE) || [];
  keys.forEach((k, i) => files.set(String(k), new Uint8Array(values[i])));
}

function keepFile(name) {
  const data = files.get(name);
  withStore("readwrite", s => data ? s.put(data.buffer.slice(0), name) : s.delete(name), FILE_STORE);
}

function hostFile(op, np, nn, bp, bl) {
  const name = op === FILE.NAMES ? "" : latin1(new Uint8Array(memory.buffer, np, nn));
  const data = files.get(name);
  switch (op) {
  case FILE.NAMES: {
    const all = unlatin1([...files.keys()].sort().map(n => n + "\n").join(""));
    if (bp && all.length <= bl) new Uint8Array(memory.buffer, bp, all.length).set(all);
    return all.length;
  }
  case FILE.SIZE: return data ? data.length : -1;
  case FILE.READ:
    if (!data) return 0;
    new Uint8Array(memory.buffer, bp, Math.min(bl, data.length)).set(data.subarray(0, bl));
    return Math.min(bl, data.length);
  case FILE.WRITE:
    if (!name) return 0;
    files.set(name, new Uint8Array(memory.buffer, bp, bl).slice());
    keepFile(name);
    return 1;
  case FILE.DELETE:
    if (!data) return 0;
    files.delete(name);
    keepFile(name);
    return 1;
  case FILE.RENAME: {
    const to = latin1(new Uint8Array(memory.buffer, bp, bl));
    if (!data || !to || files.has(to)) return 0;
    files.delete(name);
    files.set(to, data);
    keepFile(name);
    keepFile(to);
    return 1;
  }
  case FILE.EXPORT: {
    if (!data) return 0;
    const page = pbmCanvas(data);
    if (page) {
      page.toBlob(blob => download(blob, name.replace(/\.pbm$/i, "") + ".png"), "image/png");
      return 1;
    }
    download(new Blob([data], { type: "application/octet-stream" }), name);
    return 1;
  }
  case FILE.PRINT: {
    const page = data && pbmCanvas(data);
    if (!page) return 0;
    printPage(page, name);
    return 1;
  }
  }
  return 0;
}

function download(blob, name) {
  const a = document.createElement("a");
  a.href = URL.createObjectURL(blob);
  a.download = name;
  a.click();
  setTimeout(() => URL.revokeObjectURL(a.href), 10000);
}

// A page the Star's printer printed: a PBM (P4: a header, then each row
// as bits, black 1, the leftmost the high bit), drawn into a canvas; or
// null, if data is not one.
function pbmCanvas(data) {
  const head = latin1(data.subarray(0, 40)).match(/^P4\s+(\d+)\s+(\d+)\s/);
  if (!head) return null;
  const w = +head[1], h = +head[2], row = Math.ceil(w / 8), at = head[0].length;
  if (data.length < at + row * h) return null;
  const c = document.createElement("canvas");
  c.width = w; c.height = h;
  const g = c.getContext("2d"), img = g.createImageData(w, h);
  for (let y = 0; y < h; y++)
    for (let x = 0; x < w; x++) {
      const black = (data[at + y * row + (x >> 3)] >> (7 - (x & 7))) & 1, v = black ? 0 : 255, i = (y * w + x) * 4;
      img.data[i] = img.data[i + 1] = img.data[i + 2] = v;
      img.data[i + 3] = 255;
    }
  g.putImageData(img, 0, 0);
  return c;
}

// Print a page on the person's own printer: the image in a frame of its
// own, as wide as the paper, pixels kept square and sharp, and the
// browser's print dialog on it.
function printPage(canvas, name) {
  const frame = document.createElement("iframe");
  frame.style.cssText = "position:fixed;width:0;height:0;border:0;left:-10px;top:-10px";
  document.body.appendChild(frame);
  const doc = frame.contentDocument;
  doc.open();
  doc.write(`<!doctype html><title>${name.replace(/[<&]/g, "")}</title>` +
    `<style>@page{margin:0}html,body{margin:0}img{width:100%;image-rendering:pixelated}</style>` +
    `<img src="${canvas.toDataURL("image/png")}">`);
  doc.close();
  const img = doc.querySelector("img");
  const go = () => { frame.contentWindow.focus(); frame.contentWindow.print(); setTimeout(() => frame.remove(), 60000); };
  if (img.complete) go(); else img.onload = go;
}

// Files dropped on the page become the machine's files, by their names.
function acceptDrops() {
  addEventListener("dragover", e => e.preventDefault());
  addEventListener("drop", async e => {
    e.preventDefault();
    const names = [];
    for (const f of e.dataTransfer.files) {
      const name = latin1(unlatin1(f.name));
      files.set(name, new Uint8Array(await f.arrayBuffer()));
      keepFile(name);
      names.push(name);
    }
    if (names.length) showStatus(`added to the files: ${names.join(", ")}`);
  });
}

// ---- sound ----------------------------------------------------------------------
//
// Notes from the machine (Sound, in Smalltalk), played by Web Audio: a
// plain triangle wave with a short rise and fall, as a machine of the
// time might have made. Each note comes with the time it begins on the
// machine's clock (the frames' time, in milliseconds, kept to 30 bits),
// which is turned into the AudioContext's. Browsers let sound start only
// after the person has clicked or typed, so the context is made, or
// woken, then; notes before it are not heard.

const SOUND = { NOTE: 0, SILENCE: 1 };
let audio = null, audioOut = null;
const sounding = new Set();

function wakeAudio() {
  try {
    if (!audio) {
      const AC = window.AudioContext || window.webkitAudioContext;
      if (!AC) return;
      audio = new AC();
      audioOut = audio.createGain();
      audioOut.gain.value = 0.25;
      audioOut.connect(audio.destination);
    }
    if (audio.state === "suspended") audio.resume();
  } catch (e) { audio = null; }
}
for (const type of ["pointerdown", "keydown"]) addEventListener(type, wakeAudio, { capture: true });

function hostSound(op, pitch, velocity, atMs, lengthMs) {
  if (op === SOUND.SILENCE) {
    for (const o of sounding) { try { o.stop(); } catch (e) { /* not started */ } }
    sounding.clear();
    return 1;
  }
  if (op !== SOUND.NOTE || !audio) return audio ? 0 : 1;   // no context yet: a note unheard
  // from the machine's clock to the AudioContext's, both in seconds
  const MASK = 0x40000000;
  let ahead = (atMs - (performance.now() % MASK)) % MASK;
  if (ahead > MASK / 2) ahead -= MASK;
  if (ahead < -MASK / 2) ahead += MASK;
  const t0 = audio.currentTime + Math.max(0, ahead) / 1000;
  const t1 = t0 + lengthMs / 1000;
  const peak = (velocity / 127) * 0.6;
  const osc = audio.createOscillator(), env = audio.createGain();
  osc.type = "triangle";
  osc.frequency.value = 440 * Math.pow(2, (pitch - 69) / 12);
  env.gain.setValueAtTime(0, t0);
  env.gain.linearRampToValueAtTime(peak, t0 + 0.005);
  env.gain.setTargetAtTime(peak * 0.7, t0 + 0.005, 0.08);
  env.gain.setValueAtTime(peak * 0.7, Math.max(t0 + 0.006, t1 - 0.02));
  env.gain.linearRampToValueAtTime(0, t1);
  osc.connect(env).connect(audioOut);
  osc.start(t0);
  osc.stop(t1 + 0.01);
  sounding.add(osc);
  osc.onended = () => { sounding.delete(osc); env.disconnect(); };
  return 1;
}

const imports = { env: { host_write: hostWrite, host_snapshot: hostSnapshot, host_forget: hostForget, host_file: hostFile, host_sound: hostSound } };

// Copy a saved snapshot into the machine and resume it; false if there is
// none, or it will not do.
function resume(vm, saved, w, h) {
  const hn = vm.vm_snapshot_header_size();
  if (saved.byteLength < hn) return false;
  const all = new Uint8Array(saved);
  const header = new DataView(saved, 0, hn);
  const tn = header.getUint32(28, true) * 8;     // fresh entries of 8 bytes
  const pn = all.length - hn - tn;
  if (pn < 0 || tn > vm.vm_table_capacity() || pn > vm.vm_heap_capacity()) return false;
  new Uint8Array(memory.buffer, vm.vm_snapshot_header(), hn).set(all.subarray(0, hn));
  new Uint8Array(memory.buffer, vm.vm_table_ptr(), tn).set(all.subarray(hn, hn + tn));
  new Uint8Array(memory.buffer, vm.vm_heap_ptr(), pn).set(all.subarray(hn + tn));
  return vm.vm_restore(w, h, tn, pn) === 1;
}

async function loadWasm() {
  // the single-file edition carries the module inline, as base64
  if (typeof BALLOON_WASM === "string") {
    const bin = Uint8Array.from(atob(BALLOON_WASM), c => c.charCodeAt(0));
    return WebAssembly.instantiate(bin, imports);
  }
  return WebAssembly.instantiateStreaming(fetch("vm.wasm"), imports);
}

// ---- the zoom -----------------------------------------------------------------
//
// As in Lantern: the zoom is a whole number of *device* pixels per pixel of
// the machine's screen, so every pixel is a crisp square; the screen is the
// window divided by the zoom, and Smalltalk makes its Display that large.
// A bigger zoom gives bigger pixels and a smaller screen. Cmd (or Ctrl)
// with + - 0 changes it, and it is remembered.

const ZOOM_KEY = "balloon.zoom", RIGHT_KEY = "balloon.right";
const dpr = () => window.devicePixelRatio || 1;
const defaultZoom = () => Math.max(1, Math.round(2 * dpr()));   // 2 CSS pixels a pixel
let zoom = defaultZoom();
try {
  const saved = parseInt(localStorage.getItem(ZOOM_KEY), 10);
  if (saved >= 1 && saved <= 12) zoom = saved;
} catch (e) { /* no storage: the default */ }

function wantedSize() {
  return [Math.floor(innerWidth * dpr() / zoom), Math.floor(innerHeight * dpr() / zoom)];
}

// the time of day, where the person is, for Time and the clock
function secondsOfDay() {
  const d = new Date();
  return d.getHours() * 3600 + d.getMinutes() * 60 + d.getSeconds();
}

let statusTimer = 0;
function showStatus(text) {
  const s = document.getElementById("status");
  s.textContent = text;
  s.classList.add("shown");
  clearTimeout(statusTimer);
  statusTimer = setTimeout(() => s.classList.remove("shown"), 2600);
}

async function main() {
  const canvas = document.getElementById("screen");
  const panel = document.getElementById("panel");
  const full = document.getElementById("full");
  const right = document.getElementById("right");
  // what the right button is: 1 yellow (the start's) or 2 blue; kept
  let rightButton = 1;
  try { if (localStorage.getItem(RIGHT_KEY) === "blue") rightButton = 2; } catch (e) { /* ignore */ }
  const start = document.getElementById("start");
  const bar = document.querySelector("#bar div");
  const what = document.getElementById("what");
  if (EDITION) {
    document.title = "Balloon Star";
    document.getElementById("subtitle").textContent = "the Star desktop, in Smalltalk-80";
  }
  const { instance } = await loadWasm();
  const vm = instance.exports;
  memory = vm.memory;
  vm.vm_set_edition(EDITION);

  const [w0, h0] = wantedSize();
  const fresh = new URLSearchParams(location.search).has("fresh");
  const saved = fresh ? null : await withStore("readonly", s => s.get(DB_KEY));
  await loadFiles();
  acceptDrops();
  let resumed = false;
  if (saved) {
    what.textContent = "resuming the saved image";
    resumed = resume(vm, saved, w0, h0);
  }
  if (!resumed && !vm.vm_init(w0, h0)) throw new Error("the kernel image did not load");

  // The machine's screen is drawn at its own size into `back`, then copied
  // to the canvas, W*zoom by H*zoom device pixels, with no smoothing.
  let W = 0, H = 0, image = null;
  const back = document.createElement("canvas");
  const bctx = back.getContext("2d");
  const ctx = canvas.getContext("2d");

  function layout() {
    const [ww, wh] = wantedSize();
    vm.vm_resize(ww, wh);                 // the machine clamps it to its limits
    W = vm.vm_width();
    H = vm.vm_height();
    if (back.width !== W || back.height !== H) {
      back.width = W;
      back.height = H;
      image = bctx.createImageData(W, H);
    }
    canvas.width = W * zoom;
    canvas.height = H * zoom;
    canvas.style.width = (W * zoom / dpr()) + "px";
    canvas.style.height = (H * zoom / dpr()) + "px";
    present();
    updatePanel();
  }

  function setZoom(z) {
    zoom = Math.min(12, Math.max(1, z));
    try { localStorage.setItem(ZOOM_KEY, String(zoom)); } catch (e) { /* ignore */ }
    layout();
    showStatus(`zoom ${+(zoom / dpr()).toFixed(2)}x  -  screen ${W} x ${H}`);
  }

  function present() {
    if (!image) return;
    const ptr = vm.vm_present();
    image.data.set(new Uint8ClampedArray(vm.memory.buffer, ptr, W * H * 4));
    bctx.putImageData(image, 0, 0);
    ctx.imageSmoothingEnabled = false;
    ctx.drawImage(back, 0, 0, W * zoom, H * zoom);
  }

  addEventListener("resize", layout);
  // devicePixelRatio changes when the window moves to another display
  matchMedia(`(resolution: ${dpr()}dppx)`).addEventListener?.("change", layout);
  layout();

  function post(type, a, b, m) { vm.vm_event(type, a | 0, b | 0, m | 0); }

  function where(e) {
    const r = canvas.getBoundingClientRect();
    return [Math.floor((e.clientX - r.left) * W / r.width),
            Math.floor((e.clientY - r.top) * H / r.height)];
  }
  canvas.addEventListener("mousemove", e => { const [x, y] = where(e); post(EV.MOUSE_MOVE, x, y, mods(e)); });
  // Smalltalk's three buttons: red is the left; the right is yellow (the
  // menu of the selection, the one most used, as Squeak has it) or, if
  // chosen in the panel, blue (the window's); the middle is the other.
  // With a trackpad: Control-click is the right button (as the Mac has
  // it), Option-click the middle.
  const held = new Map();
  const other = b => b === 1 ? 2 : 1;
  canvas.addEventListener("mousedown", e => {
    canvas.focus();
    const [x, y] = where(e);
    let b = e.button === 2 ? rightButton : e.button === 1 ? other(rightButton) : 0;
    if (e.button === 0 && e.ctrlKey) b = rightButton;
    else if (e.button === 0 && e.altKey) b = other(rightButton);
    held.set(e.button, b);
    post(EV.MOUSE_MOVE, x, y, mods(e));
    post(EV.MOUSE_DOWN, b, 0, mods(e));
    e.preventDefault();
  });
  addEventListener("mouseup", e => {
    const b = held.has(e.button) ? held.get(e.button) : e.button;
    held.delete(e.button);
    post(EV.MOUSE_UP, b, 0, mods(e));
  });
  canvas.addEventListener("contextmenu", e => e.preventDefault());
  // the wheel scrolls the text or list under the mouse: three lines a
  // notch, as the characters 17 (up) and 18 (down)
  let wheel = 0;
  canvas.addEventListener("wheel", e => {
    e.preventDefault();
    wheel += e.deltaY;
    while (Math.abs(wheel) >= 40) {
      post(EV.KEY_DOWN, wheel > 0 ? 18 : 17, 0, 0);
      wheel -= Math.sign(wheel) * 40;
    }
  }, { passive: false });
  addEventListener("keydown", e => {
    // Cmd/Ctrl + = - 0: zoom the machine's screen, not the page
    if (e.metaKey || e.ctrlKey) {
      if (e.key === "=" || e.key === "+") { e.preventDefault(); setZoom(zoom + 1); return; }
      if (e.key === "-" || e.key === "_") { e.preventDefault(); setZoom(zoom - 1); return; }
      if (e.key === "0") { e.preventDefault(); setZoom(defaultZoom()); return; }
    }
    if (e.metaKey || (e.ctrlKey && (e.key === "r" || e.key === "R"))) return;   // the browser's own keys
    let code = e.key.length === 1 ? e.key.codePointAt(0) : CONTROL[e.key];
    // Control and a letter: the control character, as Ctrl-D (do it), Ctrl-P (print it)
    if (e.ctrlKey && /^[a-zA-Z]$/.test(e.key)) code = e.key.toUpperCase().charCodeAt(0) & 31;
    if (code && code < 256) { post(EV.KEY_DOWN, code, 0, mods(e)); e.preventDefault(); }
  });

  // The start screen shows how far the compiler has come compiling the
  // image, itself included, and fades once Smalltalk shows its Display.
  let starting = true;
  function startProgress() {
    if (!starting) return;
    const p = vm.vm_progress();
    bar.style.width = (p / 10) + "%";
    if (p > 0) what.textContent = `the compiler is compiling itself: ${Math.round(p / 10)}%`;
    if (vm.vm_display_ready()) {
      starting = false;
      bar.style.width = "100%";
      what.textContent = resumed ? "going on from the saved image" : "Smalltalk-80 is running";
      present();
      start.classList.add("card");
      setTimeout(() => {
        start.remove();
        showStatus(`${resumed ? "the saved image  -  " : ""}screen ${W} x ${H}  -  pixels and full screen: bottom right, or Cmd +  Cmd -  Cmd 0`);
        showPanel(3500);
      }, 1800);
      canvas.focus();
    }
    if (vm.vm_state() === 3) {          // halted: say so, and show the screen behind
      starting = false;
      what.textContent = "the machine stopped: see the console";
    }
  }

  // ---- the panel: the page's controls, not the machine's -------------------------
  //
  // Pixels 1x to 4x are page (CSS) pixels to a pixel of the machine: 1x is
  // the most screen, 2x the default; Cmd + and Cmd - go between them, a
  // device pixel at a time. Full screen is the browser's. The panel shows
  // when the mouse comes near the bottom right corner, and for a while at
  // the start.

  function updatePanel() {
    right.textContent = rightButton === 1 ? "yellow" : "blue";
    for (const b of panel.querySelectorAll("button[data-scale]"))
      b.classList.toggle("on", Math.max(1, Math.round(+b.dataset.scale * dpr())) === zoom);
    panel.querySelector(".size").textContent = `${W} x ${H}`;
    full.textContent = document.fullscreenElement ? "window" : "full screen";
  }

  let panelTimer = 0;
  function showPanel(ms) {
    panel.classList.add("shown");
    clearTimeout(panelTimer);
    if (ms) panelTimer = setTimeout(() => {
      if (!panel.matches(":hover")) panel.classList.remove("shown");
    }, ms);
  }
  addEventListener("mousemove", e => {
    const near = innerWidth - e.clientX < 360 && innerHeight - e.clientY < 70;
    if (near) showPanel(0);
    else if (panel.classList.contains("shown")) showPanel(600);
  });
  panel.addEventListener("click", e => {
    const b = e.target.closest("button");
    if (!b) return;
    if (b.dataset.scale) setZoom(Math.max(1, Math.round(+b.dataset.scale * dpr())));
    else if (b === right) {
      rightButton = rightButton === 1 ? 2 : 1;
      try { localStorage.setItem(RIGHT_KEY, rightButton === 1 ? "yellow" : "blue"); } catch (e) { /* ignore */ }
      updatePanel();
      showStatus(`the right button is ${rightButton === 1 ? "yellow, the selection's menu" : "blue, the window's menu"}; the middle (or Option-click) the other`);
    }
    else if (b === full) {
      if (document.fullscreenElement) document.exitFullscreen();
      else document.documentElement.requestFullscreen?.().catch(() => showStatus("full screen is not allowed here"));
    }
    canvas.focus();
  });
  document.addEventListener("fullscreenchange", () => { layout(); canvas.focus(); });
  updatePanel();

  // for poking at the machine from the browser's console
  window.balloon = { vm, present, frames: 0, presents: 0, setZoom };

  function frame(now) {
    window.balloon.frames++;
    vm.vm_set_time(secondsOfDay());
    if (vm.vm_frame(now)) { present(); window.balloon.presents++; }
    startProgress();
    requestAnimationFrame(frame);
  }
  requestAnimationFrame(frame);

  // The machine saves a while after something is done, but not often; when
  // the page is hidden or closed, it is asked to save now, and run a few
  // slices at once, since no more frames will come.
  function saveBeforeLeaving() {
    if (starting || vm.vm_state() !== 0) return;
    const before = saves;
    vm.vm_request_save();
    for (let i = 0; i < 20 && saves === before && vm.vm_state() === 0; i++) vm.vm_frame(performance.now());
  }
  document.addEventListener("visibilitychange", () => { if (document.visibilityState === "hidden") saveBeforeLeaving(); });
  window.addEventListener("pagehide", saveBeforeLeaving);

  // While the start screen shows, nothing needs to answer the mouse: run
  // slices besides the frames, some 40 ms at a time, so that the start is
  // quick even where the browser gives few frames (a tab in the back).
  function bootSlice() {
    if (!starting || vm.vm_display_ready() || vm.vm_state() !== 0) return;
    const t0 = performance.now();
    while (!vm.vm_display_ready() && vm.vm_state() === 0 && performance.now() - t0 < 40)
      vm.vm_frame(t0);
    startProgress();
    setTimeout(bootSlice, 0);
  }
  setTimeout(bootSlice, 0);
}

main().catch(err => {
  document.body.innerHTML = "";
  const p = document.createElement("p");
  p.id = "error";
  p.textContent = "Balloon could not start: " + err;
  document.body.appendChild(p);
});
