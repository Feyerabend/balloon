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

const DB_NAME = "balloon", DB_STORE = "snapshots", DB_KEY = "image";
let vmExports = null;

function openDB() {
  return new Promise((resolve, reject) => {
    const r = indexedDB.open(DB_NAME, 1);
    r.onupgradeneeded = () => r.result.createObjectStore(DB_STORE);
    r.onsuccess = () => resolve(r.result);
    r.onerror = () => reject(r.error);
  });
}

async function withStore(mode, f) {
  try {
    const db = await openDB();
    return await new Promise(resolve => {
      const req = f(db.transaction(DB_STORE, mode).objectStore(DB_STORE));
      req.onsuccess = () => resolve(req.result);
      req.onerror = () => resolve(null);
    });
  } catch (e) { return null; }
}

function hostSnapshot(hp, hn, tp, tn, pp, pn) {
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

const imports = { env: { host_write: hostWrite, host_snapshot: hostSnapshot, host_forget: hostForget } };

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

const ZOOM_KEY = "balloon.zoom";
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

let statusTimer = 0;
function showStatus(text) {
  const s = document.getElementById("status");
  s.textContent = text;
  s.classList.add("shown");
  clearTimeout(statusTimer);
  statusTimer = setTimeout(() => s.classList.remove("shown"), 2200);
}

async function main() {
  const canvas = document.getElementById("screen");
  const start = document.getElementById("start");
  const bar = document.querySelector("#bar div");
  const what = document.getElementById("what");
  const { instance } = await loadWasm();
  const vm = instance.exports;
  memory = vm.memory;

  const [w0, h0] = wantedSize();
  const fresh = new URLSearchParams(location.search).has("fresh");
  const saved = fresh ? null : await withStore("readonly", s => s.get(DB_KEY));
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
  // Smalltalk's three buttons: red (left), yellow (middle, or Option and
  // the left, for trackpads), blue (right, or Control and the left)
  const held = new Map();
  canvas.addEventListener("mousedown", e => {
    canvas.focus();
    const [x, y] = where(e);
    let b = e.button;
    if (b === 0 && e.altKey) b = 1;
    else if (b === 0 && e.ctrlKey) b = 2;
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
      what.textContent = "Smalltalk-80 is starting";
      present();
      setTimeout(() => {
        start.classList.add("gone");
        setTimeout(() => {
          start.remove();
          showStatus(`${resumed ? "the saved image  -  " : ""}screen ${W} x ${H}  -  zoom with Cmd +  Cmd -  Cmd 0`);
        }, 1000);
      }, 250);
      canvas.focus();
    }
    if (vm.vm_state() === 3) {          // halted: say so, and show the screen behind
      starting = false;
      what.textContent = "the machine stopped: see the console";
    }
  }

  // for poking at the machine from the browser's console
  window.balloon = { vm, present, frames: 0, presents: 0, setZoom };

  function frame(now) {
    window.balloon.frames++;
    if (vm.vm_frame(now)) { present(); window.balloon.presents++; }
    startProgress();
    requestAnimationFrame(frame);
  }
  requestAnimationFrame(frame);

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
