// Local test only. No browser profile, microphone or network beyond the loopback server.
// Run with Node and playwright-core available to this file, then use check_web.py
// or check_cctv_web.py for the --cctv route. --story enters the new lease.
'use strict';
const fs = require('node:fs');
const http = require('node:http');
const path = require('node:path');
const { chromium } = require('playwright-core');

const [rootArg, outArg, browserPath, option] = process.argv.slice(2);
if (!rootArg || !outArg || !browserPath || (option && !['--continuous', '--cctv', '--story'].includes(option))) {
  throw Error('Expected <Web export> <new recording directory> <Chromium executable> [--continuous | --cctv | --story]');
}
const root = fs.realpathSync(rootArg);
const destination = path.resolve(outArg);
const checkout = path.resolve(__dirname, '../../..');
for (const reserved of [checkout, root]) {
  const suffix = path.relative(reserved, destination);
  if (!path.isAbsolute(suffix) && suffix !== '..' && !suffix.startsWith('..' + path.sep)) {
    throw Error('Use an external recording directory');
  }
}
if (fs.existsSync(destination)) throw Error('Keep each take in a separate new folder');
const story = option === '--story';
const cctv = option === '--cctv';
const continuous = cctv || option === '--continuous';
const mime = {'.html':'text/html;charset=utf-8', '.js':'text/javascript', '.wasm':'application/wasm',
              '.png':'image/png', '.pck':'application/octet-stream'};
const server = http.createServer((req, res) => {
  const name = req.url === '/' ? 'index.html' : req.url.slice(1).split('?')[0];
  const file = path.join(root, name);
  if (!/^index[.a-z0-9-]+$/i.test(name) || !fs.existsSync(file) ||
      !fs.lstatSync(file).isFile() || !mime[path.extname(name)]) {
    res.writeHead(404);
    res.end();
    return;
  }
  // The shipped title screen has no legacy link. For legacy-only tests
  // choose the old scene in this loopback response, never in a game export.
  if (!story && name === 'index.html') {
    const launch = 'await engine.startGame({';
    const html = fs.readFileSync(file, 'utf8');
    if (!html.includes(launch)) throw Error('Missing Web startGame entry for compatibility test');
    const testPage = Buffer.from(html.replace(launch, launch + '\n    args:["res://scenes/MainMenu.tscn"],'));
    res.writeHead(200, {'Content-Type':mime['.html'], 'Content-Length':testPage.length, 'Cache-Control':'no-store'});
    res.end(testPage);
    return;
  }
  res.writeHead(200, {'Content-Type':mime[path.extname(file)], 'Content-Length':fs.statSync(file).size,
                      'Cache-Control':'no-store'});
  fs.createReadStream(file).pipe(res);
});

// A second, silent branch observes the last mixer node. Keep the existing
// connection to the browser output unchanged. No input devices or system audio.
function observe() {
  const meter = window.roomMeter = {streams:[], seen:[], errors:[], focus:[]};
  for (const type of ['blur', 'focus', 'pointerdown', 'room404-ready', 'visibilitychange']) {
    window.addEventListener(type, () => {
      meter.focus.push([type, document.hidden, document.hasFocus(), performance.now()]);
    }, true);
  }
  // Probe a key on the exact, normally invisible readiness boundary.
  // Inert suppresses focus. The window-level filter must stop events too.
  window.addEventListener('room404-ready', () => {
    const canvas = document.querySelector('#canvas');
    const handoff = meter.handoff = {
      covered: !!document.querySelector('#hall'), inert: canvas.inert,
      focused: document.activeElement === canvas, leaked: false
    };
    function leak() { handoff.leaked = true; }
    canvas.addEventListener('keydown', leak);
    for (const type of ['keydown','keyup']) canvas.dispatchEvent(new KeyboardEvent(type,
      {key:'Enter', code:'Enter', bubbles:true, cancelable:true}));
    canvas.removeEventListener('keydown', leak);
  }, {once:true});
  const code = `
    class Output404 extends AudioWorkletProcessor {
      constructor() { super(); this.block = new Float32Array(8192); this.n = 0; }
      process(input, output) {
        for (let i=0; i<output[0][0].length; ++i) {
          const src = input[0];
          this.block[this.n++] = src[0]?.[i] || 0;
          this.block[this.n++] = (src[1] || src[0])?.[i] || 0;
          if (this.n === 8192) {
            this.port.postMessage(this.block, [this.block.buffer]);
            this.block = new Float32Array(8192);
            this.n = 0;
          }
        }
        return true;
      }
    }
    registerProcessor('output404', Output404);
  `;
  const original = AudioNode.prototype.connect;
  const seen = new WeakSet();
  AudioNode.prototype.connect = function (dest, ...args) {
    const result = original.call(this, dest, ...args);
    if (!(dest instanceof AudioDestinationNode) || seen.has(this)) return result;
    seen.add(this);
    const ctx = this.context;
    const track = {ctx, chunks:[]};
    const info = {type:this.constructor.name, idx:meter.streams.length, rate:ctx.sampleRate};
    meter.streams.push(track);
    meter.seen.push(info);
    const url = URL.createObjectURL(new Blob([code], {type:'text/javascript'}));
    ctx.audioWorklet.addModule(url).then(() => {
      const tap = new AudioWorkletNode(ctx, 'output404', {
        numberOfInputs:1, numberOfOutputs:1, outputChannelCount:[2], channelCount:2
      });
      track.tap = tap;
      tap.port.onmessage = event => track.chunks.push(event.data);
      tap.onprocessorerror = () => meter.errors.push('AudioWorklet capture failed');
      original.call(this, tap);
      original.call(tap, ctx.destination);
      info.startTime = ctx.currentTime;
    }).catch(error => meter.errors.push(String(error))).finally(() => URL.revokeObjectURL(url));
    return result;
  };
}

async function save(page, last) {
  for (const info of last.seen) {
    if (info.type !== 'AudioWorkletNode') continue;
    const index = info.idx;
    const total = last.tracks[index][3];
    const fd = fs.openSync(path.join(destination, 'stream'+index+'.f32'), 'wx');
    try {
      for (let start=0; start<total; start+=10) {
        const chunk = await page.evaluate(([index, start, total]) => {
          let data = '';
          for (const block of window.roomMeter.streams[index].chunks.slice(start, Math.min(total, start+10))) {
            const bytes = new Uint8Array(block.buffer);
            for (let i=0; i<bytes.length; i+=8192) {
              data += String.fromCharCode(...bytes.subarray(i, i+8192));
            }
          }
          return btoa(data);
        }, [index, start, total]);
        fs.writeFileSync(fd, Buffer.from(chunk, 'base64'));
      }
    } finally {
      fs.closeSync(fd);
    }
  }
}

async function drive(browser, evidence) {
  const url = 'http://127.0.0.1:'+server.address().port+'/';
  const page = await browser.newPage({viewport:{width:1152, height:648}, locale:'zh-CN'});
  page.on('pageerror', e => evidence.errors.push(String(e.message)));
  page.on('console', message => {
    if (message.type() === 'error') evidence.errors.push(message.text().slice(0, 360));
  });
  await page.route('**/*', route => {
    const u = route.request().url();
    return (u.startsWith(url) || u.startsWith('blob:') || u.startsWith('data:')) ?
      route.continue() : route.abort();
  });
  const delay = ms => page.waitForTimeout(ms);
  async function mark(name) {
    const record = await page.evaluate(name => {
      const {streams, seen, errors, focus} = window.roomMeter;
      return {name, at:performance.now(), seen, errors, focus, pointer:!!document.pointerLockElement,
              tracks:streams.map(({ctx,chunks}) => [ctx.state,ctx.currentTime,ctx.sampleRate,chunks.length])};
    }, name);
    evidence.stats.push(record);
    console.log(name, record.tracks.map(t => t[0]).join('/'));
    return record;
  }
  await page.addInitScript(observe);
  await page.goto(url);
  await page.locator('#hall').waitFor({state:'detached', timeout:135000});
  evidence.handoff = await page.evaluate(() => {
    const canvas = document.querySelector('#canvas');
    return { ...window.roomMeter.handoff, interactive: !canvas.inert && document.activeElement===canvas };
  });
  const edge = evidence.handoff;
  if (!edge.covered || !edge.inert || edge.focused || edge.leaked || !edge.interactive)
    throw Error('Input crossed the door plate ' + JSON.stringify(edge));
  await page.waitForFunction(() => window.roomMeter.streams.length &&
    window.roomMeter.streams.every(s => s.tap));
  // Enforce the autoplay block, even on a host that trusts localhost.
  // Only the game's own pointer handler is allowed to resume these contexts.
  await page.evaluate(async () => {
    const contexts = new Set(window.roomMeter.streams.map(s => s.ctx));
    for (const ctx of contexts) await ctx.suspend();
  });
  await delay(3300);
  await mark('menu');
  if (story) {
    async function capture(name) {
      const frame = await mark(name);
      await page.screenshot({path:path.join(destination, name+'.png')});
      return frame;
    }
    await capture('lease');
    await page.mouse.click(238, 443); // Key tag on the live apartment cutaway.
    const time = Date.now();
    for (const [at,name] of [[8570,'notice'],[19100,'button'],[24700,'thread'],[35600,'carbon'],[50900,'key'],[62200,'page']]) {
      await delay(Math.max(at-(Date.now()-time), 0));
      await capture(name);
    }
    await delay(Math.max(68700-(Date.now()-time), 100));
    // Browsers may already hold pointer lock after the first gesture. In
    // that case a second click would turn the player and use their item.
    if (!await page.evaluate(() => !!document.pointerLockElement)) {
      await page.mouse.click(575, 316);
    }
    await delay(650);
    const first = await capture('room');
    await page.keyboard.press('r');
    await delay(410);
    const stillInRoom = await capture('room_after_r');
    await page.keyboard.press('Tab');
    await delay(550);
    const last = await capture('notebook');
    await save(page, last);
    if (!first.pointer || !stillInRoom.pointer || last.pointer || last.errors.length || evidence.errors.length) {
      throw Error('Check story input and browser errors in log.json');
    }
    return;
  }
  await page.mouse.click(238, 443);
  await delay(1570);
  await mark('signed');
  await delay(4050);
  await mark('second');
  if (!continuous) {
    // A real DOM blur, not a simulation of OS background, sleep or tab eviction.
    await page.evaluate(() => {
      const sibling = document.createElement('iframe');
      sibling.id = 'outside';
      sibling.src = 'about:blank';
      sibling.style.cssText = 'position:fixed;left:0;top:0;width:12px;height:12px;z-index:9999';
      document.body.appendChild(sibling);
      sibling.contentWindow.focus();
    });
    await delay(1820);
    await mark('background');
    await page.evaluate(() => {
      document.querySelector('#canvas').focus();
      document.querySelector('#outside').style.visibility = 'hidden';
    });
  }
  await delay(455);
  const restored = await mark('restored');
  if (restored.focus.some(e => e[0] === 'blur') !== !continuous) throw Error('Unexpected focus history');
  if (!continuous) await page.mouse.click(580, 292);
  await delay(4410);
  await mark('resume');
  await page.mouse.click(1050, 52);
  await delay(2900);
  if (!(await mark('apartment')).pointer) throw Error('Mouse is not captured');
  // Default sensitivity and the actual first-night spawn. Misses on very
  // slow machines are reported by the waveform test, not corrected in game.
  await page.mouse.move(963, 83, {steps:5});
  await delay(160);
  await page.keyboard.down('w');
  await delay(191);
  await page.keyboard.up('w');
  await delay(450);
  await mark('pickup');
  await page.keyboard.press('e');
  await delay(2680);
  await mark('work');
  await page.mouse.move(98, 36, {steps:18});
  await delay(220);
  await page.keyboard.down('w');
  await delay(124);
  await page.keyboard.up('w');
  await delay(500);
  await mark('look');
  await page.keyboard.press('e');
  let last;
  if (cctv) {
    // No screenshot or readPixels during the transient. Record the first
    // cold transition from ordinary gameplay, without a game-state override.
    await delay(1620);
    await mark('visitor');
    await page.keyboard.press('q');
    await delay(390);
    await mark('responses');
    await page.keyboard.press('3');
    await delay(2920);
    last = await mark('file');
    await page.screenshot({path:path.join(destination, 'file.png')});
  } else {
    await delay(4500);
    await mark('visitor');
    await page.keyboard.press('1');
    await delay(5960);
    last = await mark('answer');
  }
  await save(page, last);
  if (last.errors.length || evidence.errors.length) throw Error('Review errors in log.json');
}

async function main() {
  fs.mkdirSync(destination, {recursive:true});
  await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
  const browser = await chromium.launch({executablePath:browserPath, headless:story || cctv || process.env.ROOM404_OFFSCREEN === '1', args:[
    '--autoplay-policy=document-user-activation-required','--disable-background-networking',
    '--disable-component-update','--no-first-run','--enable-webgl','--window-size=1240,792'
  ]});
  const evidence = {version:browser.version(), continuous, story, stats:[], errors:[]};
  try {
    await drive(browser, evidence);
  } finally {
    await browser.close();
    fs.writeFileSync(path.join(destination, 'log.json'), JSON.stringify(evidence,null,2));
  }
}

main().catch(error => { console.error(error); process.exitCode=1; }).finally(() => server.close());
