"use strict";
(() => {
  const $=id=>document.getElementById(id), svg=$("map"), M=window.WU_MODEL;
  const storeKey="wu-village-map-editor-v1", modes=["proposal","current","blank"];
  const memory={}, histories={}, future={}, templates=new Map(window.WU_CATALOG.templates.map(t=>[t.id,t]));
  const allLayers=Object.keys(M.kinds), layers=new Set(allLayers);
  const states=new Set(Object.keys(M.statuses));
  const originalIds={
    current:window.WU_BASELINE.features.map(f=>f.id),
    proposal:[...window.WU_BASELINE.features,...window.WU_CATALOG.additions].map(f=>f.id)
  };
  function visible(f){return states.has(f.status)&&(!$("changes-only").checked||M.isProposal(f));}
  function reveal(f){layers.add(f.kind);states.add(f.status);if(!M.isProposal(f))$("changes-only").checked=false;layersUI();}
  let mode="proposal", doc, chosen=null, tool="select", template=null, path=[], gesture=null, preview=null;
  let view, fullWidth, space=false, tab="catalog", drawPending=false, timer, storageOK=true;
  const make=(tag,cls,str)=>{const el=document.createElement(tag);if(cls)el.className=cls;if(str!==undefined)el.textContent=str;return el;};
  const obj=()=>doc.features.find(f=>f.id===chosen);
  function notice(message){const el=$("toast");el.textContent=message;el.hidden=false;clearTimeout(timer);timer=setTimeout(()=>{el.hidden=true;},4300);}
  function persist(){
    try{localStorage.setItem(storeKey,JSON.stringify({mode,plans:memory}));storageOK=true;}
    catch{storageOK=false;}
    $("saved").textContent=storageOK?"已存本机草稿":"请保存 JSON 留档";
  }
  function loadLocal(){
    try {
      const raw=JSON.parse(localStorage.getItem(storeKey)||"null");
      if(!raw?.plans)return;
      const unreadable=[];
      for(const k of [...modes,"imported"]){
        if(!raw.plans[k])continue;
        try{memory[k]=M.checked(raw.plans[k]);}catch{unreadable.push(k);}
      }
      if(unreadable.length)notice("部分本机草稿无法读取，其他底图仍可使用。");
      if(memory.imported) addImportMode();
      if(modes.includes(raw.mode)||(raw.mode==="imported"&&memory.imported))mode=raw.mode;
    } catch{notice("本机草稿未能读取。仍可从 JSON 打开方案。");}
  }
  function addImportMode(){if(!$("plan").querySelector('option[value="imported"]'))$("plan").add(new Option("已打开的方案","imported"));}
  function setMode(next){
    mode=next; doc=memory[mode]||M.initial(mode);memory[mode]=doc;
    histories[mode]??=[];future[mode]??=[];chosen=null;clearGesture();setTool("select");
    $("plan").value=mode;layers.clear();allLayers.forEach(k=>layers.add(k));
    Object.keys(M.statuses).forEach(k=>states.add(k));$("changes-only").checked=false;layersUI();fit();refresh();
  }
  function commit(next){
    try{next=M.checked(next);}
    catch{notice("改动超出图纸可保存的范围，已保留上一步。");properties();return false;}
    histories[mode].push(doc);if(histories[mode].length>65)histories[mode].shift();
    future[mode]=[];doc=next;memory[mode]=doc;persist();refresh();return true;
  }
  function recover(redo){
    const from=redo?future[mode]:histories[mode],to=redo?histories[mode]:future[mode];
    if(!from.length)return;
    clearGesture();setTool("select");to.push(doc);doc=from.pop();memory[mode]=doc;
    if(!obj())chosen=null;persist();refresh();
  }
  function replace(f){
    if(!M.isProposal(f))f={...f,origin:"基于实测修改"};
    reveal(f);commit({...doc,features:doc.features.map(x=>x.id===f.id?f:x)});
  }
  function append(f){
    if(commit({...doc,features:[...doc.features,f]})){reveal(f);select(f.id);}
  }
  function setTool(name,item){
    tool=name;template=item||null;path=[];preview=null;
    document.querySelectorAll("[data-tool]").forEach(b=>{b.classList.toggle("active",b.dataset.tool===name);b.setAttribute("aria-pressed",String(b.dataset.tool===name));});
    svg.style.cursor=name==="pan"?"grab":name==="select"?"default":"crosshair";
    const helper=$("drawing-note");helper.hidden=!["place","road","water"].includes(name);
    helper.querySelector("span").textContent=name==="place"?"点地图放置「"+item?.name+"」":name==="road"?"逐点画路 · 双击结束":"逐点勾水岸 · 双击闭合";
    $("finish").hidden=name==="place";$("finish").disabled=true;
    if(doc){listUI();queuePaint();}
  }
  function clearGesture(){if(gesture && svg.hasPointerCapture(gesture.pointer))svg.releasePointerCapture(gesture.pointer);gesture=null;preview=null;}
  function fit(){
    if(!doc)return;
    const b=M.boundsOf(doc.features,doc.bounds),rect=svg.getBoundingClientRect(),aspect=Math.max(.2,rect.width/Math.max(1,rect.height));
    const width=Math.max(b[2],b[3]*aspect,10)*1.12,height=width/aspect;
    fullWidth=width;view=[b[0]+b[2]/2-width/2,b[1]+b[3]/2-height/2,width,height];queuePaint();
  }
  function zoom(factor,point){
    const [x,z,w,h]=view;
    const limit=Math.max(.8,Math.min(fullWidth*5,w*factor)),ratio=limit/w;
    const [cx,cz]=point||[x+w/2,z+h/2];view=[cx+(x-cx)*ratio,cz+(z-cz)*ratio,limit,h*ratio];queuePaint();
  }
  function focusObject(f){
    const b=M.box(M.corners(f)),aspect=view[2]/view[3],height=Math.max(b[3]*2.5,b[2]/aspect*2.5,35);
    view=[f.x-height*aspect/2,f.z-height/2,height*aspect,height];queuePaint();
  }
  function world(event){
    const point=svg.createSVGPoint();point.x=event.clientX;point.y=event.clientY;
    const result=point.matrixTransform(svg.getScreenCTM().inverse());return [result.x,result.y];
  }
  const snap=n=>$("snap").checked?Math.round(n):M.round(n);
  function queuePaint(){if(!drawPending){drawPending=true;requestAnimationFrame(()=>{drawPending=false;if(doc&&view)paint();});}}
  function paint(){
    let features=doc.features.filter(visible);
    if(gesture?.dragged&&gesture.feature&&preview)features=features.map(f=>f.id===gesture.feature.id?preview:f);
    window.WU_DRAWING.render(svg,features,{view,selected:chosen,layers,grid:$("grid").checked,labels:$("labels").checked,
      preview:tool==="place"?preview:null,bounds:doc.bounds});
    if(path.length){
      const ns="http://www.w3.org/2000/svg",points=preview?[...path,preview]:path;
      const line=document.createElementNS(ns,"polyline");line.setAttribute("points",points.map(p=>p.join(",")).join(" "));
      line.setAttribute("fill","none");line.setAttribute("stroke",tool==="water"?"#176e88":"#995e35");line.setAttribute("stroke-width","2");
      line.setAttribute("vector-effect","non-scaling-stroke");line.setAttribute("stroke-dasharray","6 3");line.style.pointerEvents="none";svg.append(line);
      for(const p of path){const dot=document.createElementNS(ns,"circle");dot.setAttribute("cx",p[0]);dot.setAttribute("cy",p[1]);dot.setAttribute("r",view[2]/Math.max(1,svg.clientWidth)*3.4);dot.setAttribute("fill","#253e35");dot.style.pointerEvents="none";svg.append(dot);}
    }
    $("zoom-level").textContent=Math.round(100*fullWidth/view[2])+"%";
  }
  const icons={house:"M2 11 10 4l8 7M4 10v8h12v-8M8 18v-6h4v6",shop:"M3 9h14l-2-5H5zm1 1v8h12v-8M7 14h6",public:"M2 8l8-5 8 5zM5 9v7m5-7v7m5-7v7M2 18h16",farm:"m3 13 9-7 6 4-9 7zm3 2 9-7M5 10V6m-2 1 2 2 3-4",water:"M1 7q3-4 6 0t6 0t6 0M1 12q3-4 6 0t6 0t6 0",road:"M3 18l5-6-2-4 5-6m-1 16 5-6-2-4 5-6",landmark:"M10 18V3m0 1h7l-2 3 2 2h-7M6 18h8",zone:"M3 3h14v14H3zM4 12l8-8m-4 12 8-8"};
  function glyph(kind){
    const el=make("span","lib-icon");const ns="http://www.w3.org/2000/svg",s=document.createElementNS(ns,"svg"),p=document.createElementNS(ns,"path");
    s.setAttribute("viewBox","0 0 20 20");s.setAttribute("aria-hidden","true");p.setAttribute("d",icons[kind]);p.setAttribute("fill","none");p.setAttribute("stroke","currentColor");p.setAttribute("stroke-width","1.45");p.setAttribute("stroke-linejoin","round");s.append(p);el.append(s);return el;
  }
  function listUI(){
    const list=$("library-list"),query=$("search").value.trim().toLowerCase();list.replaceChildren();
    const source=tab==="catalog"?[...templates.values()]:doc.features;
    const filtered=source.filter(f=>[f.name,f.group,f.notes,M.kinds[f.kind]].join(" ").toLowerCase().includes(query));
    $("catalog-count").textContent=filtered.length;
    const groups=new Map();
    for(const f of filtered){const key=tab==="catalog"?(f.group||M.kinds[f.kind]):M.kinds[f.kind];if(!groups.has(key))groups.set(key,[]);groups.get(key).push(f);}
    for(const [group,items] of groups){
      list.append(make("div","lib-group",group+"  ·  "+items.length));
      for(const f of items){
        const b=make("button","lib-item");b.dataset.item=f.id;b.title=f.name+"　"+(f.notes||"");b.classList.toggle("active",tab==="catalog"?template?.id===f.id:f.id===chosen);
        b.append(glyph(f.kind),make("span","lib-text",f.name),make("small","",tab==="catalog"?Math.round(f.w)+"×"+Math.round(f.h):M.statuses[f.status]));list.append(b);
      }
    }
    if(!filtered.length)list.append(make("p","empty","没有匹配的地物。"));
  }
  function select(id){
    chosen=id;properties();listUI();queuePaint();
  }
  function properties(){
    const f=obj();$("properties").hidden=!f;$("empty-selection").hidden=!!f;$("deselect").hidden=!f;
    if(!f)return;
    $("origin").textContent=M.kinds[f.kind]+"　/　"+(f.origin||"导入地物");
    for(const id of ["x","z","w","h","angle","notes","status"])$(id).value=f[id]??(id==="angle"?0:"");
    $("feature-name").value=f.name;
  }
  function layersUI(){
    const el=$("layers");el.replaceChildren();
    for(const [key,name] of Object.entries(M.kinds)){
      const label=make("label"),input=make("input"),dot=make("i","layer-dot");input.type="checkbox";input.checked=layers.has(key);
      input.dataset.layer=key;dot.style.background=M.colors[key];label.append(input,dot,document.createTextNode(name));el.append(label);
    }
    const stateList=$("states");stateList.replaceChildren();
    for(const [key,name] of Object.entries(M.statuses)){
      const label=make("label"),input=make("input");input.type="checkbox";input.checked=states.has(key);
      input.dataset.state=key;label.append(input,document.createTextNode(name));stateList.append(label);
    }
  }
  function refresh(){
    $("map-name").textContent=doc.name;$("plan-name").value=doc.name;
    const liveIds=new Set(doc.features.map(f=>f.id));
    const removed=(originalIds[mode]||[]).filter(id=>!liveIds.has(id)).length;
    $("totals").textContent=doc.features.length+" 个地物　·　"+doc.features.filter(M.isProposal).length+" 项规划地物"+(removed?"　·　已移除 "+removed+" 项":"");
    $("undo").disabled=!histories[mode].length;$("redo").disabled=!future[mode].length;
    $("saved").textContent=!storageOK?"请保存 JSON 留档":histories[mode].length?"已存本机草稿":"本地方案";
    properties();listUI();queuePaint();
  }
  function finishPath(){
    const water=tool==="water";
    if(path.length<(water?3:2))return;
    const pts=water?path.slice():M.roadOutline(path,3);
    const [l,t,w,h]=M.box(pts);
    const area=Math.abs(pts.reduce((sum,p,i)=>{const q=pts[(i+1)%pts.length];return sum+p[0]*q[1]-q[0]*p[1];},0))/2;
    if(w<.1||h<.1||area<.2){notice("请留出可见的面积或调整转折点。");return;}
    const f={id:M.uid(),name:water?"新水域":"新村路",kind:water?"water":"road",status:"planned",x:l+w/2,z:t+h/2,w,h,points:pts,angle:0,origin:"手绘地物",notes:""};
    setTool("select");append(f);
  }
  function appendPoint(p){if(!path.length||Math.hypot(path.at(-1)[0]-p[0],path.at(-1)[1]-p[1])>.18)path.push(p);$("finish").disabled=path.length<(tool==="road"?2:3);queuePaint();}
  svg.addEventListener("pointerdown",e=>{
    if(gesture||![0,1].includes(e.button))return;
    svg.focus({preventScroll:true});const p=world(e);
    const pan=tool==="pan"||space||e.button===1;
    if(!pan && tool==="place"){
      const f=M.fromTemplate(template,...p.map(snap),{status:"planned"});setTool("select");append(f);return;
    }
    if(!pan && (tool==="water"||tool==="road")){appendPoint(p.map(snap));return;}
    const id=e.target.closest("[data-id]")?.getAttribute("data-id");const f=!pan&&id?doc.features.find(item=>item.id===id):null;
    if(f)select(f.id);
    gesture={pointer:e.pointerId,start:p,screen:[e.clientX,e.clientY],view:view.slice(),feature:f,dragged:false,pan};
    svg.setPointerCapture(e.pointerId);if(pan)svg.style.cursor="grabbing";e.preventDefault();
  });
  svg.addEventListener("pointermove",e=>{
    if(gesture&&e.pointerId!==gesture.pointer)return;
    const p=world(e);$("coords").textContent="X "+Math.round(p[0])+"　Z "+Math.round(p[1])+" m";
    if(!gesture){
      if(tool==="place")preview=M.fromTemplate(template,...p.map(snap),{id:"preview",status:"planned"});
      else if(path.length)preview=p.map(snap);
      if(preview)queuePaint();return;
    }
    const dx=e.clientX-gesture.screen[0],dy=e.clientY-gesture.screen[1];
    if(!gesture.dragged&&Math.hypot(dx,dy)<4)return;gesture.dragged=true;
    if(gesture.feature){
      const f=gesture.feature;
      preview=M.place(f,{x:snap(f.x+p[0]-gesture.start[0]),z:snap(f.z+p[1]-gesture.start[1])});
    }else{
      const scale=gesture.view[2]/svg.clientWidth;view=[gesture.view[0]-dx*scale,gesture.view[1]-dy*scale,...gesture.view.slice(2)];
    }
    queuePaint();
  });
  svg.addEventListener("pointerup",e=>{
    if(!gesture||gesture.pointer!==e.pointerId)return;
    const g=gesture,p=preview;clearGesture();svg.style.cursor=tool==="pan"?"grab":"default";
    if(g.feature&&g.dragged&&p)replace(p);else if(!g.dragged&&!g.feature&&!g.pan)select(null);queuePaint();
  });
  svg.addEventListener("pointercancel",()=>{clearGesture();queuePaint();});
  svg.addEventListener("pointerleave",()=>{if(!gesture){preview=null;queuePaint();}});
  svg.addEventListener("dblclick",()=>{if(tool==="road"||tool==="water")finishPath();});
  svg.addEventListener("wheel",e=>{e.preventDefault();if(!gesture)zoom(e.deltaY<0?.82:1/.82,world(e));},{passive:false});
  function remove(){if(!obj())return;const id=chosen;chosen=null;commit({...doc,features:doc.features.filter(f=>f.id!==id)});}
  function duplicate(){const f=obj();if(f)append({...M.place(f,{x:f.x+3,z:f.z+3}),id:M.uid(),name:(f.name.slice(0,84)+" 副本"),status:"planned",origin:"本次复制"});}
  function download(name,blob){const a=make("a");a.href=URL.createObjectURL(blob);a.download=name.replace(/[\\/:*?"<>|]/g,"-");document.body.append(a);a.click();a.remove();setTimeout(()=>URL.revokeObjectURL(a.href),3000);}
  function exportMap(){
    const image=window.WU_EXPORT.diagram(doc,doc.features.filter(visible),{layers,labels:$("labels").checked,grid:$("grid").checked});
    download(doc.name+".svg",new Blob([image],{type:"image/svg+xml;charset=utf-8"}));notice("已导出当前可见图层的全村示意图。");
  }
  $("save").onclick=()=>{download(doc.name+".json",new Blob([JSON.stringify(doc,null,2)],{type:"application/json"}));notice("方案已导出，可用「打开方案」继续编辑。");};
  $("export").onclick=exportMap;$("import").onclick=()=>$("file").click();$("file").onchange=async e=>{
    const file=e.target.files[0];e.target.value="";if(!file)return;
    try{if(file.size>6*1024*1024)throw Error("方案文件大于 6 MB。");const incoming=M.checked(JSON.parse(await file.text()));
      if(mode==="imported"){commit(incoming);chosen=null;setTool("select");fit();refresh();}
      else{if(memory.imported&&!confirm("替换先前打开的方案？可以先保存旧方案的 JSON。"))return;memory.imported=incoming;addImportMode();setMode("imported");histories.imported=[];future.imported=[];refresh();}
      persist();notice("已打开「"+doc.name+"」。");
    }catch(err){notice(err instanceof SyntaxError?"文件不是有效的 JSON 方案。":err.message);}
  };
  $("plan").onchange=e=>{$("toast").hidden=true;setMode(e.target.value);persist();};
  $("reset").onclick=()=>{if(mode==="imported"){notice("要恢复导入方案，请重新打开原 JSON 文件。");return;}if(confirm("恢复此底图的初始布局？可以撤销此操作。")){chosen=null;setTool("select");commit(M.initial(mode));fit();}};
  $("undo").onclick=()=>recover(false);$("redo").onclick=()=>recover(true);$("plus").onclick=()=>zoom(.75);$("minus").onclick=()=>zoom(1/.75);$("fit").onclick=fit;
  $("finish").onclick=finishPath;$("cancel").onclick=()=>setTool("select");$("duplicate").onclick=duplicate;$("delete").onclick=remove;$("deselect").onclick=()=>select(null);
  document.querySelectorAll("[data-tool]").forEach(b=>b.onclick=()=>setTool(b.dataset.tool));
  document.querySelectorAll("[data-tab]").forEach(b=>b.onclick=()=>{tab=b.dataset.tab;document.querySelectorAll("[data-tab]").forEach(el=>el.classList.toggle("active",el===b));listUI();});
  $("search").oninput=listUI;
  $("library-list").onclick=e=>{
    const id=e.target.closest("[data-item]")?.dataset.item;if(!id)return;
    if(tab==="catalog")setTool("place",templates.get(id));else{const f=doc.features.find(x=>x.id===id);reveal(f);setTool("select");select(id);focusObject(f);}
    $("library").classList.remove("open");
  };
  $("plan-name").onchange=e=>{const name=e.target.value.trim();if(name&&name!==doc.name)commit({...doc,name});else refresh();};
  for(const id of ["feature-name","x","z","w","h","angle","status","notes"]){
    $(id).onchange=e=>{
      const f=obj();if(!f)return;const key=id==="feature-name"?"name":id;let value=e.target.value;
      if(["x","z","w","h","angle"].includes(key)){
        if(!value.trim()||!Number.isFinite(+value)||Math.abs(+value)>100000||(["w","h"].includes(key)&&+value<.1)){properties();return;}
        value=M.round(+value);
      }else{value=value.trim();if(key==="name"&&!value){properties();return;}}
      if(f[key]!==value)replace(M.place(f,{[key]:value}));
    };
  }
  $("layers").onchange=e=>{const k=e.target.dataset.layer;if(!k)return;if(e.target.checked)layers.add(k);else layers.delete(k);if(obj()?.kind===k&&!layers.has(k))select(null);queuePaint();};
  $("states").onchange=e=>{const k=e.target.dataset.state;if(e.target.checked)states.add(k);else states.delete(k);if(obj()&&!visible(obj()))select(null);queuePaint();};
  $("changes-only").onchange=()=>{if(obj()&&!visible(obj()))select(null);queuePaint();};
  $("grid").onchange=$("labels").onchange=queuePaint;
  for(const id of ["library","inspector"]){$("show-"+id).onclick=()=>{const other=id==="library"?"inspector":"library";$(other).classList.remove("open");$(id).classList.toggle("open");};}
  document.querySelectorAll(".drawer-close").forEach(b=>b.onclick=()=>b.closest("aside").classList.remove("open"));
  window.addEventListener("keydown",e=>{
    if(e.isComposing)return;
    const key=e.key.toLowerCase(),mod=e.ctrlKey||e.metaKey;
    if(mod&&key==="s"){e.preventDefault();if(e.target.matches("input,textarea"))e.target.blur();$("save").click();return;}
    if(e.target.matches("input,textarea,select"))return;
    if(mod&&["z","y"].includes(key)){e.preventDefault();recover(key==="y"||e.shiftKey);return;}
    if(mod)return;
    if(key==="escape"){clearGesture();setTool("select");select(null);}
    else if(key==="enter"&&(tool==="road"||tool==="water")){e.preventDefault();finishPath();}
    else if(key==="delete"||key==="backspace"){e.preventDefault();remove();}
    else if(key==="v")setTool("select");else if(key==="h")setTool("pan");else if(key==="0")fit();
    else if(key===" "&&e.target===svg){e.preventDefault();space=true;}
  });
  window.addEventListener("keyup",e=>{if(e.key===" ")space=false;});
  window.addEventListener("blur",()=>{space=false;clearGesture();queuePaint();});
  let previousSize=[0,0];
  new ResizeObserver(()=>{
    if(!view||!previousSize[0])fit();
    else{const width=svg.clientWidth,height=svg.clientHeight,center=[view[0]+view[2]/2,view[1]+view[3]/2],scale=view[2]/previousSize[0];view=[center[0]-width*scale/2,center[1]-height*scale/2,width*scale,height*scale];fullWidth*=width/previousSize[0];queuePaint();}
    previousSize=[svg.clientWidth,svg.clientHeight];
  }).observe(svg);
  try{loadLocal();setMode(mode);}catch(err){notice("地图未能加载："+err.message);console.error(err);}
})();
