/* A standalone, full-extent survey sheet. All coordinates inside the map stay in Godot metres. */
(() => {
  "use strict";
  const NS = "http://www.w3.org/2000/svg";
  const font = "'Microsoft YaHei', 'PingFang SC', 'Noto Sans CJK SC', sans-serif";
  const ink = "#263f34", muted = "#556b5e", rule = "#b8c6b6";
  const margin = 36;

  function element(tag, attributes = {}, content) {
    const el = document.createElementNS(NS, tag);
    for (const [key,value] of Object.entries(attributes)) el.setAttribute(key, value);
    if (content !== undefined) el.textContent = content;
    return el;
  }

  function text(parent, x, y, content, size = 17, props = {}) {
    parent.append(element("text", {x,y,"font-size":size,fill:ink,...props}, content));
  }

  function wrapTitle(title, width) {
    const lines = [];
    let line = "", units = 0;
    for (const ch of title) {
      const advance = ch.codePointAt(0) > 126 ? 1 : .65;
      if (line && units + advance > width) { lines.push(line); line = ""; units = 0; }
      line += ch; units += advance;
    }
    if (line) lines.push(line);
    return lines;
  }

  function legend(sheet, width, top, kinds) {
    const start = margin + 128, gap = (width - margin - start) / 4;
    const line = (x,y) => ({x,y:y-13,width:29,height:15});
    function key(column, y, label, style) {
      const x = start + gap * column;
      sheet.append(element("rect", {...line(x,y),fill:"#dedccb",stroke:"#66746b","stroke-width":1.25,...style}));
      text(sheet,x+40,y,label);
      return x;
    }
    text(sheet,margin,top,"地物来源",18,{"font-weight":700});
    key(0,top,"游戏现状测绘",{});
    key(1,top,"布局提案 / 编辑", {fill:"#f3e9ce",stroke:"#805338","stroke-width":1.6,"stroke-dasharray":"4 3"});
    text(sheet,margin,top+39,"开放状态",18,{"font-weight":700});
    key(0,top+39,"可使用 / 通行",{fill:"#a4b8a5"});
    const exterior = key(1,top+39,"仅外观",{});
    sheet.append(element("circle",{cx:exterior+14.5,cy:top+33.5,r:3.1,fill:"#fffaf0",stroke:"#5a635b","stroke-width":1.5}));
    key(2,top+39,"封闭",{fill:"url(#sheet-closed)",stroke:"#a77360"});
    key(3,top+39,"待建",{fill:"#f3e9ce",stroke:"#805338","stroke-width":1.6,"stroke-dasharray":"4 3"});
    text(sheet,margin,top+77,"显示图层",18,{"font-weight":700});
    text(sheet,start,top+77,kinds.length ? kinds.join("　·　") : "全部隐藏",15,{fill:muted});
    sheet.append(element("line",{x1:margin,y1:top+98,x2:width-margin,y2:top+98,stroke:rule}));
    text(sheet,margin,top+124,"Godot 世界坐标　｜　X 向东，Z 向南　｜　1 单位 = 1 米",16,{fill:muted});
  }

  function diagram(doc, features, {layers,labels=true,grid=true} = {}) {
    const model = window.WU_MODEL;
    const visibleLayers = new Set(layers ?? Object.keys(model.kinds));
    const shown = features.filter(f => visibleLayers.has(f.kind));
    // Keep the same scale and framing when comparing exports with different layers hidden.
    const [x,z,w,h] = model.boundsOf(doc.features ?? features, doc.bounds);
    const pad = Math.max(5, Math.max(w,h)*.04);
    const mapView = [x-pad,z-pad,w+2*pad,h+2*pad];
    const landscape = w>h;
    const width = landscape ? 1527 : 1080, height = landscape ? 1080 : 1527;
    const name = doc.name || "吴家村总平面图";
    const titleLines = wrapTitle(name,(width-2*margin)/36);
    const mapY = 112 + (titleLines.length-1)*45;
    const mapW = width - 2*margin, mapH = height-mapY-185;
    const sheet = element("svg", {viewBox:"0 0 "+width+" "+height,width,height,
      role:"img","aria-labelledby":"sheet-title sheet-desc","font-family":font});
    const page = landscape ? "297mm 210mm" : "210mm 297mm";
    const printSize = landscape ? "width:297mm;height:210mm" : "width:210mm;height:297mm";
    sheet.append(element("title",{id:"sheet-title"},name),
      element("desc",{id:"sheet-desc"},"吴家村地图工坊全村总平面图，北向上，图面仅展示导出时勾选的图层。"),
      element("style",{},"@page{size:"+page+";margin:0}@media print{svg:root{"+printSize+";print-color-adjust:exact}}"),
      element("rect",{width,height,fill:"#faf9f2"}));

    const defs = element("defs");
    const hatch = element("pattern",{id:"sheet-closed",width:7,height:7,patternUnits:"userSpaceOnUse"});
    hatch.append(element("rect",{width:7,height:7,fill:"#e5c9b9"}),
      element("path",{d:"M-1,1L1,-1M0,7L7,0M6,8L8,6",stroke:"#a77360","stroke-width":1}));
    defs.append(hatch); sheet.append(defs);
    text(sheet,margin,36,"吴家村地图工坊　/　村庄总平面图",17,{fill:muted});
    text(sheet,width-margin,36,"可见地物 "+shown.length+" / "+(doc.features?.length ?? features.length),16,
      {"text-anchor":"end",fill:muted});
    titleLines.forEach((s,i)=>text(sheet,margin,85+i*45,s,36,{"font-weight":700}));

    const map = element("svg",{x:margin,y:mapY,width:mapW,height:mapH,overflow:"hidden"});
    sheet.append(map);
    // The renderer measures SVG content in screen pixels. A fixed offscreen sheet plus an
    // explicit viewport also works under print styles, browser zoom and hidden editor panes.
    sheet.style.cssText = "position:fixed;left:-16000px;top:0;pointer-events:none";
    document.body.append(sheet);
    try {
      window.WU_DRAWING.render(map, features, {view:mapView,viewport:[mapW,mapH],selected:null,
        layers:visibleLayers,labels,grid,preview:null,bounds:doc.bounds});
    } finally { sheet.remove(); }
    sheet.removeAttribute("style");
    sheet.append(element("rect",{x:margin,y:mapY,width:mapW,height:mapH,fill:"none",stroke:rule}));
    legend(sheet,width,mapY+mapH+38,Object.keys(model.kinds).filter(k=>visibleLayers.has(k)).map(k=>model.kinds[k]));
    return new XMLSerializer().serializeToString(sheet);
  }

  window.WU_EXPORT = {diagram};
})();
