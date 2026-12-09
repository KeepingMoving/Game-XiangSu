/* Plan view. Geometry is in metres, +X east and +Z south, matching the Godot survey. */
(() => {
  "use strict";

  const NS = "http://www.w3.org/2000/svg";
  const FONT = "'Microsoft YaHei', 'PingFang SC', 'Noto Sans CJK SC', sans-serif";
  const COLORS = {
    paper: "#f4f2e9", ink: "#283e36", selected: "#065c49",
    house: ["#b5b3a3", "#8d9388", "#656f64"],
    shop: ["#c89272", "#ac755c", "#815843"],
    public: ["#97b3a1", "#749b8c", "#546f60"],
    farmRoof: ["#b8ab78", "#9c9369", "#776f50"],
  };
  const order = { zone: 0, farm: 1, water: 2, road: 3, house: 4, shop: 5, public: 6, landmark: 7 };
  const number = n => Number(n.toFixed(3));
  const at = (x, y) => number(x) + "," + number(y);

  function node(tag, attrs = {}, text) {
    const result = document.createElementNS(NS, tag);
    for (const [key, value] of Object.entries(attrs)) result.setAttribute(key, value);
    if (text !== undefined) result.textContent = text;
    return result;
  }

  function path(parent, d, props) {
    parent.append(node("path", { d, ...props }));
  }

  function footprint(f) {
    if (f.points && f.points.length > 2) {
      return "M" + f.points.map(p => at(p[0], p[1])).join("L") + "Z";
    }
    return "M" + at(f.x - f.w/2, f.z - f.h/2) + "h" + number(f.w) +
      "v" + number(f.h) + "h" + number(-f.w) + "Z";
  }

  function groupFor(f) {
    const g = node("g", { "data-id": f.id, "data-kind": f.kind, "data-status": f.status });
    if (f.angle && !(f.points && f.points.length)) g.setAttribute("transform", "rotate(" + f.angle + " " + at(f.x, f.z) + ")");
    return g;
  }

  function definitions(px, gridStep) {
    const defs = node("defs");
    // All repeating marks belong to a measured footprint, and survive standalone SVG export.
    function pattern(id, w, h, d, color, width, opacity = 1) {
      const tile = node("pattern", { id, width: w, height: h, patternUnits: "userSpaceOnUse" });
      path(tile, d, { fill: "none", stroke: color, "stroke-width": width, opacity });
      defs.append(tile);
      return tile;
    }
    pattern("wu-water", 9, 4.5, "M.6,2.15q1.3,-.48 2.8,0t2.9,0", "#478b90", .22, .68);
    pattern("wu-rows", 2.4, 2.4, "M-.6,1.8L1.8,-.6M.6,3L3,.6", "#89986c", .23, .68);
    pattern("wu-closed", 3.1, 3.1, "M-.6,.6L.6,-.6M0,3.1L3.1,0M2.5,3.7L3.7,2.5", "#ad705e", .25, .78);
    pattern("wu-rooftiles", 1.65, 1.65, "M0,.45H1.65", "#ede5ce", .15, .72);
    pattern("wu-grid", gridStep, gridStep,
      "M0," + gridStep + "V0H" + gridStep, "#798b7f", px * 1.05, .36);
    const major = gridStep * 5;
    pattern("wu-major", major, major, "M0," + major + "V0H" + major, "#687a69", px * 1.6, .31);
    return defs;
  }

  function zone(group, f, d, px) {
    const closed = f.status === "closed";
    const gated = /凭票|付费|持票|商街|商店街/.test(f.name);
    path(group, d, {
      fill: closed ? "#e5c9b9" : gated ? "#e6dfc4" : "#dfe4cf",
      stroke: closed ? "#a77360" : "#97a28c", "stroke-width": px * .95,
    });
  }

  const isField = f => f.kind === "farm" && (f.points?.length || /田|园|菜地|稻|秧|晒场|晒坝|塘|垄|农地|作物/.test(f.name));
  const isRoof = f => ["house", "shop", "public"].includes(f.kind) || (f.kind === "farm" && !isField(f));

  function roof(group, f, d, px) {
    const [light, dark, edge] = COLORS[f.kind] || COLORS.farmRoof;
    const x0 = f.x - f.w/2, x1 = f.x + f.w/2, z0 = f.z - f.h/2, z1 = f.z + f.h/2;
    path(group, d, { fill: "#625c4d", opacity: .18, transform: "translate(" + at(.48,.68) + ")" });
    path(group, d, { fill: light, stroke: edge, "stroke-width": Math.min(.38, px * .9) });
    let corners = f.points?.length ? f.points : [[x0,z0],[x1,z0],[x1,z1],[x0,z1]];
    if (corners.length === 5 && at(...corners[0]) === at(...corners[4])) corners = corners.slice(0,4);
    let ridge = "";
    if (corners.length === 4) {
      const length = (a,b) => Math.hypot(a[0]-b[0],a[1]-b[1]);
      const mix = (a,b,t) => [a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t];
      let [a,b,c,e] = corners;
      if (length(a,b) < length(b,c)) [a,b,c,e] = [b,c,e,a];
      const near = mix(a,e,.5), far = mix(b,c,.5);
      const hip = Math.min(.27,.27*length(b,c)/Math.max(.01,length(a,b)));
      const u = at(...mix(near,far,hip)), v = at(...mix(near,far,1-hip));
      ridge = "M" + u + "L" + v;
      path(group, ridge + "L" + at(...c) + "L" + at(...e) + "Z", {fill:dark});
      path(group, "M" + at(...a) + "L" + u + "L" + at(...e) + "M" + at(...b) + "L" + v + "L" + at(...c),
        {fill:"none",stroke:edge,"stroke-width":px*.54});
    }
    if (Math.min(f.w,f.h) > px*10) path(group, d, { fill: "url(#wu-rooftiles)" });
    if (ridge) path(group, ridge, { fill: "none", stroke: edge, "stroke-width": Math.min(.37, px*1.1) });
  }

  function drawShape(f, px) {
    const group = groupFor(f), d = footprint(f);
    const proposed = window.WU_MODEL?.isProposal?.(f) ?? f.status === "planned";
    const status = {active:"可使用 / 通行",exterior:"仅外观",closed:"封闭",planned:"待建"};
    group.append(node("title", {}, [f.name, f.origin, status[f.status]].filter(Boolean).join(" · ")));
    if (f.kind === "zone") zone(group, f, d, px);
    else if (isField(f)) {
      path(group, d, { fill: "#c4d0a8", stroke: "#869571", "stroke-width": px*.85 });
      path(group, d, { fill: "url(#wu-rows)" });
    } else if (f.kind === "water") {
      path(group, d, { fill: "#a4cfd0", stroke: "#618f92", "stroke-width": px*1.2 });
      path(group, d, { fill: "url(#wu-water)" });
    } else if (f.kind === "road") {
      path(group, d, { fill: "#fff8e5" });
    } else if (isRoof(f)) {
      roof(group, f, d, px);
    } else {
      path(group, d, { fill: "#d7bd91", stroke: "#927551", "stroke-width": px*.8 });
      if (Math.min(f.w, f.h) > px*4) {
        const r = Math.min(f.w, f.h, px*9) * .25;
        path(group, "M" + at(f.x,f.z-r) + "l" + at(r,r) + "l" + at(-r,r) + "l" + at(-r,-r) + "Z", { fill: "#865a39" });
      }
    }
    if (proposed || f.status === "planned") {
      path(group, d, { fill: "#fff7df", "fill-opacity": .28, stroke: "#805338", "stroke-width": px*1.4,
        "stroke-dasharray": px*3.6 + " " + px*2.1 });
    }
    if (f.status === "closed") path(group, d, { fill: "url(#wu-closed)" });
    if (f.status === "exterior") {
      // Centre marks use the same symbol in the map and its print legend.
      const radius = Math.min(px * 2.4, Math.min(f.w, f.h) * .20);
      group.append(node("circle", {cx:f.x,cy:f.z,r:radius,fill:"#fffaf0",stroke:"#5a635b",
        "stroke-width":Math.min(radius*.55,px*1.1)}));
    }
    return group;
  }

  function boundsOf(f) {
    if (f.points?.length) {
      const xs = f.points.map(p => p[0]), zs = f.points.map(p => p[1]);
      return [Math.min(...xs),Math.min(...zs),Math.max(...xs),Math.max(...zs)];
    }
    const rad = (f.angle || 0) * Math.PI/180;
    const w = (Math.abs(f.w*Math.cos(rad)) + Math.abs(f.h*Math.sin(rad))) / 2;
    const h = (Math.abs(f.w*Math.sin(rad)) + Math.abs(f.h*Math.cos(rad))) / 2;
    return [f.x-w,f.z-h,f.x+w,f.z+h];
  }

  function drawLabels(parent, entries, selected, px, visible, reserved) {
    const placed = [...reserved];
    function priority(f) {
      if (f.id === selected) return 20;
      if (/北河|村口出发|吴家祠堂|门楼|售票|票柜|染坊|茶楼|封堤/.test(f.name)) return 8;
      const rank = { landmark: 7, shop: 6, public: 5, water: 4, farm: 3, house: 2, zone: 1, road: 0 };
      return rank[f.kind] + (f.status === "planned" ? -.5 : 0);
    }
    // Labels hold a screen-space reading size. Places can still be picked when a label is omitted.
    const sorted = entries.slice().sort((a,b) => priority(b)-priority(a));
    const padding = 2.4 * px;
    for (const f of sorted) {
      if (!f.name || (!selected || f.id !== selected) && (
          f.kind === "road" || f.kind === "zone" && f.status !== "closed" ||
          px > .26 && (/街坊住宅|路段|房屋轮廓/.test(f.name) ||
            /\d+\s*$/.test(f.name) && ["house","farm"].includes(f.kind)))) continue;
      const isSelected = f.id === selected;
      const rect = boundsOf(f), span = rect[2]-rect[0];
      const size = px*(isSelected ? 12.4 : f.kind === "water" && span > 30 ? 13 : 11.2);
      const labelWidth = Array.from(f.name).reduce((n,c) => n + (c.charCodeAt(0)>255 ? 1 : .59), 0) * size;
      const cx = f.x, cy = f.z;
      const inside = f.kind === "zone" || f.kind === "water" || isField(f) && span > labelWidth*1.2;
      const candidates = [];
      if (inside) candidates.push([cx,cy]);
      candidates.push([cx,rect[3]+size*.83+px], [cx,rect[1]-size*.78-px],
        [rect[2]+labelWidth/2+px*3,cy], [rect[0]-labelWidth/2-px*3,cy]);
      for (const [x,z] of candidates) {
        const box = [x-labelWidth/2-padding,z-size*.57-padding,x+labelWidth/2+padding,z+size*.57+padding];
        if (box[0]<visible[0] || box[1]<visible[1] || box[2]>visible[2] || box[3]>visible[3] ||
          placed.some(b => intersects(b,box))) continue;
        parent.append(node("text", {
          x, y:z+size*.35, "font-family":FONT, "font-size":size, "font-weight":isSelected || f.kind === "water" ? 680 : 530,
          fill:isSelected ? COLORS.selected : f.kind === "water" ? "#356a71" : "#3e4b3c",
          "stroke-linejoin":"round", stroke:f.kind === "water" ? "#c4e0db" : "#f5f2e5",
          "stroke-width":px*2.9, "paint-order":"stroke", "text-anchor":"middle", "pointer-events":"none",
        }, f.name));
        placed.push(box);
        break;
      }
    }
  }

  const intersects = (a,b) => a[0]<=b[2] && a[2]>=b[0] && a[1]<=b[3] && a[3]>=b[1];

  function mapFurniture(parent, visible, px) {
    const [left,top,right,bottom] = visible;
    const compass = node("g", { transform:"translate("+at(right-px*24,top+px*21)+") scale("+px+")" });
    compass.append(node("text", {x:0,y:0,"text-anchor":"middle","font-family":FONT,"font-weight":700,"font-size":10,fill:COLORS.ink}, "北"));
    path(compass, "M0,4L4,18L0,16L-4,18Z", { fill:"#445a4f" });
    path(compass, "M0,5L0,15.5L-3.45,17Z", { fill:"#f9f6e8" });
    parent.append(compass);
    const target = px*76, magnitude = Math.pow(10,Math.floor(Math.log10(target)));
    const distance = ([5,2,1].find(v=>v*magnitude<=target) || 1) * magnitude;
    const width = distance/px, x = left + px*19, z = bottom - px*57;
    const ruler = node("g", { transform:"translate("+at(x,z)+") scale("+px+")" });
    path(ruler, "M0,-4V0H"+width+"V-4", { fill:"none",stroke:COLORS.ink,"stroke-width":1.2 });
    path(ruler, "M"+width/2+",0V-2", { fill:"none",stroke:COLORS.ink,"stroke-width":1 });
    ruler.append(node("text", { x:0, y:-8,"font-family":FONT,"font-size":10,fill:COLORS.ink,
      stroke:COLORS.paper,"stroke-width":2.5,"paint-order":"stroke" }, number(distance) + " m"));
    parent.append(ruler);
    return [[right-px*38,top,right,top+px*44],[x-px*4,z-px*24,x+px*(width+5),z+px*5]];
  }

  function render(svg, features, opts) {
    const [x,z,w,h] = opts.view;
    if (!(w>0 && h>0)) return;
    svg.setAttribute("viewBox", [x,z,w,h].join(" "));
    svg.setAttribute("preserveAspectRatio","xMidYMid meet");
    const rect = svg.getBoundingClientRect();
    const viewportW = opts.viewport?.[0] || rect.width || 960;
    const viewportH = opts.viewport?.[1] || rect.height || 640;
    const px = Math.max(w/viewportW,h/viewportH);
    const vw = viewportW*px, vh = viewportH*px;
    const left = x+(w-vw)/2, top = z+(h-vh)/2;
    const visible = [left,top,left+vw,top+vh];
    const gridStep = px > 1.1 ? 25 : px < .15 ? 2 : px < .35 ? 5 : 10;
    const defs = definitions(px,gridStep);
    const full = {x:left,y:top,width:vw,height:vh,"pointer-events":"none"};
    const canvas = document.createDocumentFragment();
    canvas.append(defs, node("rect",{...full,fill:COLORS.paper}));
    const entries = features.filter(f => (!opts.layers || opts.layers.has(f.kind)) && intersects(boundsOf(f),visible))
      .sort((a,b) => order[a.kind]-order[b.kind]);
    for (const f of entries.filter(f=>f.kind==="zone")) canvas.append(drawShape(f,px));
    if (opts.grid) canvas.append(node("rect",{...full,fill:"url(#wu-grid)"}),node("rect",{...full,fill:"url(#wu-major)"}));
    let roadEdgesDrawn = false;
    for (const f of entries) {
      if (f.kind === "zone") continue;
      if (f.kind === "road" && !roadEdgesDrawn) {
        for (const r of entries.filter(r=>r.kind==="road")) {
          const edge = groupFor(r);
          path(edge,footprint(r),{fill:"none",stroke:"#ad9f81","stroke-width":px*1.35});
          canvas.append(edge);
        }
        roadEdgesDrawn = true;
      }
      canvas.append(drawShape(f,px));
    }
    const selected = entries.find(f=>f.id===opts.selected);
    if (selected) {
      const highlight = groupFor(selected);
      highlight.setAttribute("pointer-events","none");
      const d = footprint(selected);
      path(highlight,d,{fill:"none",stroke:"#fffdf1","stroke-width":px*4.1});
      path(highlight,d,{fill:"none",stroke:COLORS.selected,"stroke-width":px*2.15});
      canvas.append(highlight);
    }
    if (opts.preview && opts.preview.w > 0 && opts.preview.h > 0) {
      const ghost = drawShape(opts.preview,px);
      ghost.removeAttribute("data-id");
      ghost.setAttribute("opacity",.66);
      ghost.setAttribute("pointer-events","none");
      canvas.append(ghost);
    }
    const furniture = node("g",{"pointer-events":"none"});
    const reserved = mapFurniture(furniture,visible,px);
    if (opts.labels) drawLabels(canvas,entries,opts.selected,px,visible,reserved);
    canvas.append(furniture);
    svg.replaceChildren(canvas);
  }

  window.WU_DRAWING = { render };
})();
