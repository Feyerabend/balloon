// host.js — the browser side of the machine.
//
// Loads vm.wasm, forwards the mouse and keyboard into it, and once per
// animation frame asks it to run; when it reports a changed screen, its RGBA
// buffer is copied to the canvas. The Transcript goes to the console.
//
// Keep EV and MOD in sync with vm/machine.h.
"use strict";

const EV = { MOUSE_MOVE: 1, MOUSE_DOWN: 2, MOUSE_UP: 3, KEY_DOWN: 4, KEY_UP: 5 };
const MOD = { CONTROL: 0x01, META: 0x02, COMMAND: 0x04, SHIFT: 0x10 };

// The screen's size in pixels: Smalltalk makes its Display this large.
// The page scales it up by a whole number, to fit the window.
const WIDTH = 640, HEIGHT = 480;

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

async function main() {
  const canvas = document.getElementById("screen");
  const { instance } = await loadWasm();
  const vm = instance.exports;
  memory = vm.memory;

  if (!vm.vm_init(WIDTH, HEIGHT)) throw new Error("the kernel image did not load");
  const w = vm.vm_width(), h = vm.vm_height();
  canvas.width = w;
  canvas.height = h;
  const ctx = canvas.getContext("2d");
  const image = ctx.createImageData(w, h);

  function post(type, a, b, m) { vm.vm_event(type, a | 0, b | 0, m | 0); }

  function where(e) {
    const r = canvas.getBoundingClientRect();
    return [Math.floor((e.clientX - r.left) * w / r.width),
            Math.floor((e.clientY - r.top) * h / r.height)];
  }
  canvas.addEventListener("mousemove", e => { const [x, y] = where(e); post(EV.MOUSE_MOVE, x, y, mods(e)); });
  canvas.addEventListener("mousedown", e => {
    canvas.focus();
    const [x, y] = where(e);
    post(EV.MOUSE_MOVE, x, y, mods(e));
    post(EV.MOUSE_DOWN, e.button, 0, mods(e));
    e.preventDefault();
  });
  window.addEventListener("mouseup", e => post(EV.MOUSE_UP, e.button, 0, mods(e)));
  canvas.addEventListener("contextmenu", e => e.preventDefault());
  canvas.addEventListener("keydown", e => {
    if (e.metaKey || (e.ctrlKey && (e.key === "r" || e.key === "R"))) return;   // the browser's own keys
    const code = e.key.length === 1 ? e.key.codePointAt(0) : CONTROL[e.key];
    if (code && code < 256) { post(EV.KEY_DOWN, code, 0, mods(e)); e.preventDefault(); }
  });

  function fit() {
    const k = Math.max(1, Math.floor(Math.min(window.innerWidth / w, window.innerHeight / h)));
    canvas.style.width = (w * k) + "px";
    canvas.style.height = (h * k) + "px";
  }
  window.addEventListener("resize", fit);
  fit();

  function present() {
    const ptr = vm.vm_present();
    image.data.set(new Uint8ClampedArray(vm.memory.buffer, ptr, w * h * 4));
    ctx.putImageData(image, 0, 0);
  }
  // for poking at the machine from the browser's console
  window.balloon = { vm, present, frames: 0, presents: 0 };

  function frame(now) {
    window.balloon.frames++;
    if (vm.vm_frame(now)) { present(); window.balloon.presents++; }
    requestAnimationFrame(frame);
  }
  requestAnimationFrame(frame);
  canvas.focus();
}

main().catch(err => {
  document.body.innerHTML = "";
  const p = document.createElement("p");
  p.id = "error";
  p.textContent = "Balloon could not start: " + err;
  document.body.appendChild(p);
});
