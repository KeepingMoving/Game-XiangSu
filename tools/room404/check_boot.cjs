// Simulate the ordering of the web entry page without network, accounts or a
// web engine. The final exported HTML is exercised separately in a browser.
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const assert = require("node:assert/strict");

const read = file => fs.readFileSync(path.join(__dirname, "../../room404-zaohua", file), "utf8");
const shell = read("web_shell.html");
const cover = read("landing.html");
const listing = JSON.parse(read("public/metadata.json"));
assert.doesNotMatch(listing.instructions + cover, /杂活单|做杂活|睡前核对|先做完|需等待|119秒/);
// The native window, embedded Godot shell, mobile poster and listing are player-facing.
const gameName = "凶宅守则";
const project = read("project.godot");
assert.equal(project.match(/^config\/name="([^"]+)"/m)?.[1], gameName);
assert.match(project, /^config\/use_custom_user_dir=true$/m);
assert.match(project, /^config\/custom_user_dir_name="Room404Watch"$/m);
assert.ok(shell.includes("<title>$GODOT_PROJECT_NAME</title>"));
assert.equal(listing.name, gameName);
assert.equal(listing.nameCandidates[0].name, gameName);
assert.ok(listing.description.startsWith("《"+gameName+"》"));
assert.match(listing.description, /MiniMax.*OpenAI/);
assert.match(listing.instructions, /只等十秒/);
assert.doesNotMatch(listing.instructions + read("CREDITS.txt"), /困了就去床边躺下|翻阅旧版租约|错过的来访和没收下的纸条不会跟到明天/);
assert.equal(cover.match(/<title>([^<]+)<\/title>/)?.[1], gameName);
const heading = cover.match(/<h1 aria-label="([^"]+)">(.*?)<\/h1>/s);
assert.equal(heading?.[1], gameName);
assert.equal(heading?.[2].replace(/<[^>]+>/g, "").trim(), gameName);
assert.doesNotMatch(cover + read("CREDITS.txt") + read("room404/main.gd"), /凶宅合租守则/);
console.log("WEB TITLE", gameName, "OK");
const seconds = read("scripts/story/supper.gd").match(/const LIMIT\s*:?=\s*(\d+)/)[1];
const time = read("scripts/story/almanac.gd").match(/\["drama",\s*"([\d:]+)"/)[1];
assert.ok(cover.includes('aria-label="'+time+'"') && cover.includes('>'+seconds+'</tspan> 秒'));
console.log("WEB COVER", time, seconds, "OK");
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
