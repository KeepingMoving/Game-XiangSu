"""Exercise the offline editor in an isolated Chromium profile. Requires websocket-client."""
import argparse
import base64
import json
import os
from pathlib import Path
import subprocess
import time
from urllib.request import urlopen
import xml.etree.ElementTree as ET

import websocket


def eventually(read, timeout=10):
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        result = read()
        if result:
            return result
        time.sleep(.09)
    raise AssertionError(f"Timed out waiting for {read}")


class Browser:
    def __init__(self, address):
        self.ws = websocket.create_connection(address, timeout=10, suppress_origin=True)
        self.serial = 0
        self.errors = []
        self.remote_requests = []

    def call(self, method, **params):
        self.serial += 1
        self.ws.send(json.dumps(dict(id=self.serial, method=method, params=params)))
        while True:
            msg = json.loads(self.ws.recv())
            if msg.get("method") == "Runtime.exceptionThrown":
                self.errors.append(msg["params"]["exceptionDetails"])
            if msg.get("method") == "Network.requestWillBeSent":
                url = msg["params"]["request"]["url"]
                if url.startswith(("http://","https://")):
                    self.remote_requests.append(url)
            if msg.get("id") == self.serial:
                if "error" in msg:
                    raise RuntimeError(msg["error"])
                return msg["result"]

    def js(self, expr):
        result = self.call("Runtime.evaluate", expression=expr, returnByValue=True, awaitPromise=True)
        if "exceptionDetails" in result:
            raise RuntimeError(result["exceptionDetails"])
        return result["result"].get("value")

    def click(self, selector):
        self.js(f"document.querySelector({json.dumps(selector)}).click()")

    def change(self, selector, value):
        self.js(f"((el)=>{{el.value={json.dumps(value)};el.dispatchEvent(new Event('change',{{bubbles:true}}))}})(document.querySelector({json.dumps(selector)}))")

    def pointer(self, kind, x, y):
        self.call("Input.dispatchMouseEvent", type=kind, x=x, y=y, button="left",
                  buttons=0 if kind == "mouseReleased" else 1, clickCount=1)

    def point(self, x, y):
        self.pointer("mousePressed", x, y)
        self.pointer("mouseReleased", x, y)

    def frame(self):
        self.js("new Promise(done=>requestAnimationFrame(()=>requestAnimationFrame(()=>done(true))))")

    def screenshot(self, path):
        self.frame()
        path.write_bytes(base64.b64decode(self.call("Page.captureScreenshot", format="png")["data"]))

    def viewport(self, w, h):
        self.call("Emulation.setDeviceMetricsOverride", width=w, height=h, deviceScaleFactor=1, mobile=False)
        self.frame()

    def upload(self, path):
        root_id = self.call("DOM.getDocument")["root"]["nodeId"]
        field = self.call("DOM.querySelector", nodeId=root_id, selector="#file")["nodeId"]
        self.call("DOM.setFileInputFiles", nodeId=field, files=[str(path.resolve())])


def verify(b, page, work):
    b.call("Page.enable")
    b.call("Runtime.enable")
    b.call("Network.enable")
    b.call("Browser.setDownloadBehavior", behavior="allow", downloadPath=str(work))
    b.viewport(1440, 900)
    b.call("Page.navigate", url=page.as_uri())
    eventually(lambda: b.js("!!window.WU_EXPORT && document.querySelector('#catalog-count').textContent==='45'"))
    b.frame()
    val = lambda selector: b.js(f"document.querySelector({json.dumps(selector)}).value")
    total = lambda: b.js("parseInt(document.querySelector('#totals').textContent)")
    count_visible = lambda: b.js("new Set([...document.querySelectorAll('#map [data-id]')].map(x=>x.dataset.id)).size")
    surveyed, additions, closed_additions = 99, 26, 3
    complete, filtered = surveyed + additions, additions - closed_additions
    assert total() == complete and count_visible() == complete
    b.screenshot(work/"editor-desktop.png")
    b.click("#export")
    proposal_svg = eventually(lambda: next(work.glob("*完整布局草案.svg"), None))
    b.click("#save")
    proposal_json = eventually(lambda: next(work.glob("*完整布局草案.json"), None))
    assert len(json.loads(proposal_json.read_text(encoding="utf-8"))["features"]) == complete
    b.click("#changes-only")
    b.frame()
    assert count_visible() == additions
    b.click('#states [data-state="closed"]')
    b.frame()
    assert count_visible() == filtered
    b.change("#plan-name","QA-过滤图")
    b.click("#export")
    filtered_svg = eventually(lambda: next(work.glob("QA-过滤图.svg"), None))
    b.change("#plan-name","吴家村 · 完整布局草案")
    svg_ids = lambda file: {e.get("data-id") for e in ET.parse(file).iter() if e.get("data-id")}
    assert len(svg_ids(proposal_svg)) == complete and len(svg_ids(filtered_svg)) == filtered
    b.change("#plan", "current")
    b.frame()
    assert total() == 99 and count_visible() == 99
    b.click("#export")
    current_svg = eventually(lambda: next(work.glob("*游戏现状.svg"), None))
    assert len(svg_ids(current_svg)) == 99
    b.click('[data-tab="objects"]')
    b.click('#library-list [data-item]')
    assert val("#feature-name") and val("#status")
    b.click("#delete")
    assert total() == 98 and b.js("document.querySelector('#totals').textContent.includes('已移除 1 项')")
    b.click("#undo")
    assert total() == 99
    b.change("#plan","blank")
    assert total() == 0
    b.click('[data-tab="catalog"]')
    b.click('#library-list [data-item="h01"]')
    coordinates = b.js("(()=>{const r=document.querySelector('#map').getBoundingClientRect();return [r.left+r.width*.5,r.top+r.height*.5]})()")
    x, y = coordinates
    b.point(x,y)
    assert total() == 1
    b.frame()
    start_x = float(val("#x"))
    b.pointer("mousePressed",x,y)
    b.pointer("mouseMoved",x+30,y+18)
    b.pointer("mouseReleased",x+30,y+18)
    assert float(val("#x")) != start_x
    moved_x = val("#x")
    b.change("#x","100000")
    b.click("#duplicate")
    assert total() == 1 and val("#x") == "100000"
    b.change("#x",moved_x)
    b.change("#feature-name","测试院落")
    b.change("#angle","90")
    b.change("#status","exterior")
    b.click("#duplicate")
    assert total() == 2
    b.click("#delete")
    assert total() == 1
    b.click("#undo")
    assert total() == 2
    b.click("#redo")
    assert total() == 1
    for tool, vertices in [("road",[(0,30),(35,55),(65,60)]),("water",[(-60,0),(-40,20),(-65,48)])]:
        b.click(f'[data-tool="{tool}"]')
        for dx,dy in vertices:
            b.point(x+dx,y+dy)
        b.click("#finish")
    assert total() == 3
    b.click("#plus")
    b.frame()
    assert b.js("parseInt(document.querySelector('#zoom-level').textContent)") > 100
    b.click("#fit")
    b.change("#plan-name","QA-村图")
    b.js("document.querySelector('#plan-name').focus();document.querySelector('#plan-name').select()")
    b.call("Input.insertText",text="QA-快捷保存")
    b.call("Input.dispatchKeyEvent",type="rawKeyDown",modifiers=2,key="s",code="KeyS",windowsVirtualKeyCode=83)
    b.call("Input.dispatchKeyEvent",type="keyUp",modifiers=0,key="s",code="KeyS",windowsVirtualKeyCode=83)
    shortcut = eventually(lambda: next(work.glob("QA-快捷保存.json"), None))
    assert json.loads(shortcut.read_text(encoding="utf-8"))["name"] == "QA-快捷保存"
    b.change("#plan-name","QA-村图")
    b.click("#save")
    saved = eventually(lambda: next(work.glob("QA-村图.json"), None))
    roundtrip = json.loads(saved.read_text(encoding="utf-8"))
    assert {f["kind"] for f in roundtrip["features"]} == {"house","road","water"}
    house = next(f for f in roundtrip["features"] if f["kind"] == "house")
    assert house["name"] == "测试院落" and house["status"] == "exterior" and house["angle"] == 90
    b.call("Page.reload")
    eventually(lambda: b.js("document.querySelector('#plan')?.value==='blank' && document.querySelector('#plan-name')?.value==='QA-村图'"))
    assert total() == 3
    b.change("#plan","current")
    assert total() == 99
    b.upload(saved)
    eventually(lambda: val("#plan") == "imported" and total() == 3)
    bad = work/"invalid.json"
    bad.write_text("{}",encoding="utf-8")
    b.upload(bad)
    eventually(lambda: b.js("document.querySelector('#toast').textContent.includes('无效')"))
    assert total() == 3
    b.change("#plan","proposal")
    for width,height in [(390,844),(844,390)]:
        b.viewport(width,height)
        b.click("#fit")
        assert b.js("document.documentElement.scrollWidth<=innerWidth")
        assert b.js("document.querySelector('#map').getBoundingClientRect().height>120")
        assert b.js("document.querySelector('#show-library').offsetWidth>0")
        b.click("#show-library")
        assert b.js("document.querySelector('#library').getBoundingClientRect().right>100")
        b.click("#library .drawer-close")
        b.click("#show-inspector")
        assert b.js("document.querySelector('#inspector').getBoundingClientRect().left<innerWidth")
        b.click("#inspector .drawer-close")
        b.screenshot(work/f"editor-{width}x{height}.png")
    b.viewport(390,844)
    b.call("Emulation.setTouchEmulationEnabled",enabled=True,maxTouchPoints=1)
    def tap(selector):
        point = b.js(f"(()=>{{const r=document.querySelector({json.dumps(selector)}).getBoundingClientRect();return {{x:r.x+r.width/2,y:r.y+r.height/2}}}})()")
        b.call("Input.dispatchTouchEvent",type="touchStart",touchPoints=[point])
        b.call("Input.dispatchTouchEvent",type="touchEnd",touchPoints=[])
        b.frame()
    tap("#show-library")
    tap('#library-list [data-item="h01"]')
    tap("#map")
    assert total() == complete + 1
    for file,expected in [(current_svg,surveyed),(proposal_svg,complete),(filtered_svg,filtered)]:
        b.call("Page.navigate",url=file.as_uri())
        eventually(lambda: b.js("document.documentElement.localName==='svg' && !!document.querySelector('#sheet-title')"))
        assert b.js("new Set([...document.querySelectorAll('[data-id]')].map(n=>n.dataset.id)).size") == expected
        assert b.js("document.documentElement.textContent.includes('Godot 世界坐标')")
    assert not b.errors, b.errors
    assert not b.remote_requests, b.remote_requests
    return proposal_svg, current_svg, proposal_json


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("browser", type=Path)
    parser.add_argument("page", type=Path)
    parser.add_argument("work", type=Path)
    args = parser.parse_args()
    work = args.work.resolve() / str(time.time_ns())
    profile = work/"profile"
    profile.mkdir(parents=True)
    env = dict(os.environ, TEMP=str(work), TMP=str(work))
    process = subprocess.Popen([str(args.browser), "--headless=new", "--disable-gpu",
        "--no-first-run","--no-default-browser-check","--disable-background-networking",
        "--remote-debugging-port=0", "--remote-debugging-address=127.0.0.1",
        f"--user-data-dir={profile}","about:blank"], env=env, stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL, creationflags=getattr(subprocess,"CREATE_NO_WINDOW",0))
    browser = None
    try:
        port_file = profile/"DevToolsActivePort"
        port = eventually(lambda: port_file.is_file() and port_file.read_text().splitlines()[0])
        with urlopen(f"http://127.0.0.1:{port}/json/list",timeout=5) as r:
            page = next(tab for tab in json.load(r) if tab["type"] == "page")
        browser = Browser(page["webSocketDebuggerUrl"])
        verify(browser,args.page.resolve(),work)
        print("PASS",work)
    finally:
        if browser is not None:
            try:
                browser.ws.send(json.dumps({"id":0,"method":"Browser.close"}))
            finally:
                browser.ws.close()
        try:
            process.wait(timeout=4)
        except subprocess.TimeoutExpired:
            process.terminate()


if __name__ == "__main__":
    main()
