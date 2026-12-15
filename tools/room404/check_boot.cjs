// Simulate the ordering of the web entry page without network, accounts or a
// web engine. The final exported HTML is exercised separately in a browser.
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const assert = require("node:assert/strict");

const shell = fs.readFileSync(path.join(__dirname, "../../room404-zaohua/web_shell.html"), "utf8");
const inline = shell.match(/<script>([\s\S]*?)<\/script>/)[1]
  .replace("$GODOT_CONFIG", "{}").replace("$GODOT_THREADS_ENABLED", "false");
const tick = () => new Promise(resolve => setImmediate(resolve));

async function load(mode) {
  const events = new EventTarget();
  const frames = [];
  const el = {};
  let fallback, keys = 0;
  const dom = {
    querySelector(id) {
      return el[id] ||= {
        style: {}, textContent: "", classList: {add() {}},
        inert: id === "#canvas" && /<canvas[^>]+\binert\b/.test(shell),
        remove() {this.removed = true;},
        focus() {if (!this.inert) this.focused = true;}
      };
    }
  };
  const canvas = dom.querySelector("#canvas");
  const engine = class {
    static getMissingFeatures() {return mode === "missing" ? ["WebGL2"] : [];}
    async startGame(options) {
      canvas.focus();
      events.addEventListener("keydown", () => {keys++;});
      if (mode === "network") throw Error("Simulated network failure");
      options.onProgress(0, 0);
      assert.doesNotMatch(el["#progress"].textContent, /%/);
      options.onProgress(65, 100);
      assert.match(el["#progress"].textContent, /65%/);
      options.onProgress(100, 100);
      assert.doesNotMatch(el["#progress"].textContent, /100%/);
      if (mode === "early") events.dispatchEvent(new Event("room404-ready"));
    }
  };
  const context = {
    document: dom, window: events, location: {protocol: "http:"},
    Engine: mode === "absent" ? undefined : engine,
    console: {error() {}}, requestAnimationFrame: fn => frames.push(fn),
    setTimeout: fn => {fallback = fn;}, clearTimeout() {}
  };
  vm.runInNewContext(inline, context);
  await tick();
  assert.ok(canvas.inert && !canvas.focused, "boot cannot focus the game behind the door plate");
  if (["missing", "network", "absent"].includes(mode)) {
    assert.ok(el["#error"].textContent);
    assert.ok(!el["#hall"].removed);
  } else {
    if (mode !== "early") {
      if (mode === "fallback") fallback();
      else events.dispatchEvent(new Event("room404-ready"));
      await tick();
    }
    for (let i = 0; i < 2; i++) {
      assert.ok(canvas.inert && !el["#hall"].removed && !canvas.focused);
      events.dispatchEvent(new Event("keydown", {cancelable: true}));
      assert.equal(keys, 0, "Enter cannot cross the handoff before frame " + (i + 1));
      frames.shift()();
    }
    assert.ok(!canvas.inert && el["#hall"].removed && canvas.focused);
    events.dispatchEvent(new Event("keydown", {cancelable: true}));
    assert.equal(keys, 1, "first real menu input is delivered once");
  }
  console.log("WEB BOOT", mode, "OK");
}

(async () => {
  for (const mode of ["ready", "early", "fallback", "missing", "network", "absent"]) await load(mode);
})().catch(error => {console.error(error); process.exitCode = 1;});
