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
const CONTROL = { Enter: 13, Backspace: 8, Tab: 9, Escape: 27, Delete: 127 };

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
const imports = { env: { host_write: hostWrite } };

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
  if (!vm.vm_init(w0, h0)) throw new Error("the kernel image did not load");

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
  // notch, as the characters 30 (up) and 31 (down), which no key types
  let wheel = 0;
  canvas.addEventListener("wheel", e => {
    e.preventDefault();
    wheel += e.deltaY;
    while (Math.abs(wheel) >= 40) {
      post(EV.KEY_DOWN, wheel > 0 ? 31 : 30, 0, 0);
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
          showStatus(`screen ${W} x ${H}  -  zoom with Cmd +  Cmd -  Cmd 0`);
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
}

main().catch(err => {
  document.body.innerHTML = "";
  const p = document.createElement("p");
  p.id = "error";
  p.textContent = "Balloon could not start: " + err;
  document.body.appendChild(p);
});
