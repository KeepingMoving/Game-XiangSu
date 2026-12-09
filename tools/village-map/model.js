"use strict";
// World X and Z are expressed in metres. Polygon vertices are stored in world space.
window.WU_MODEL = (() => {
  const kinds = {house:"民居院落", shop:"店铺作坊", public:"公共建筑", farm:"田地生产", water:"河流水域", road:"道路通道", landmark:"地标设施", zone:"区域边界"};
  const statuses = {active:"可使用 / 通行", exterior:"仅外观", closed:"封闭", planned:"待建设"};
  const colors = {house:"#aa8269",shop:"#c68f60",public:"#738b80",farm:"#abb778",water:"#74a8b4",road:"#c6b792",landmark:"#89885f",zone:"#ac9e86"};
  const isProposal = feature => feature.origin !== "0.9.0 实测";
  const copy = value => JSON.parse(JSON.stringify(value));
  const uid = () => "edit-" + (globalThis.crypto?.randomUUID?.() || Date.now().toString(36) + "-" + Math.random().toString(36).slice(2));
  const round = v => Math.round(v*1000)/1000 + 0; // Normalise -0 in metre coordinates.
  const finite = v => Number.isFinite(v) && Math.abs(v)<=100000;
  function box(points) {
    let left=Infinity, right=-Infinity, top=Infinity, bottom=-Infinity;
    for(const [x,z] of points){left=Math.min(left,x);right=Math.max(right,x);top=Math.min(top,z);bottom=Math.max(bottom,z);}
    return [left,top,right-left,bottom-top].map(round);
  }
  function corners(f) {
    if(f.points) return f.points;
    const r=(f.angle||0)*Math.PI/180, c=Math.cos(r), s=Math.sin(r);
    return [[-1,-1],[1,-1],[1,1],[-1,1]].map(([a,b])=>[f.x+c*a*f.w/2-s*b*f.h/2,f.z+s*a*f.w/2+c*b*f.h/2]);
  }
  function boundsOf(features,base){
    const pts=base ? [[base[0],base[1]],[base[0]+base[2],base[1]+base[3]]] : [];
    for(const f of features){const [x,z,w,h]=box(corners(f));pts.push([x,z],[x+w,z+h]);}
    return pts.length ? box(pts) : [-50,-50,100,100];
  }
  function place(f, changes) {
    const next={...f,...changes};
    if(f.points && ["x","z","w","h","angle"].some(k=>Object.hasOwn(changes,k))) {
      const radians=((next.angle||0)-(f.angle||0))*Math.PI/180,c=Math.cos(radians),s=Math.sin(radians);
      next.points=f.points.map(([x,z])=>{
        const dx=(x-f.x)*next.w/f.w, dz=(z-f.z)*next.h/f.h;
        return [round(next.x+c*dx-s*dz),round(next.z+s*dx+c*dz)];
      });
      const [x,z,w,h]=box(next.points);
      Object.assign(next,{x:round(x+w/2),z:round(z+h/2),w:Math.max(.01,w),h:Math.max(.01,h)});
    }
    return next;
  }
  function checked(raw){
    const invalid=()=>{throw Error("方案数据无效。请打开从地图工坊保存的 JSON 文件。");};
    if(raw?.format!=="wu-village-map" || raw.version!==1 || typeof raw.name!=="string" || !raw.name.trim() || raw.name.length>80) invalid();
    if(!Array.isArray(raw.bounds)||raw.bounds.length!==4||!raw.bounds.every(finite)||raw.bounds[2]<=0||raw.bounds[3]<=0) invalid();
    if(!Array.isArray(raw.features)||raw.features.length>5000) invalid();
    const ids=new Set();
    const features=raw.features.map(f=>{
      if(!f||typeof f.id!=="string"||!f.id||f.id.length>140||ids.has(f.id)||typeof f.name!=="string"||!f.name.trim()||f.name.length>90||!Object.hasOwn(kinds,f.kind)||!Object.hasOwn(statuses,f.status)) invalid();
      if(![f.x,f.z,f.w,f.h,f.angle??0].every(finite)||f.w<=0||f.h<=0) invalid();
      ids.add(f.id);
      const clean={id:f.id,name:f.name.trim(),kind:f.kind,status:f.status,x:f.x,z:f.z,w:f.w,h:f.h,angle:f.angle||0};
      for(const key of ["group","notes","origin"]){if(f[key]!==undefined){if(typeof f[key]!=="string"||f[key].length>1800) invalid();clean[key]=f[key];}}
      if(f.points!==undefined){
        if(!Array.isArray(f.points)||f.points.length<3||f.points.length>6000||f.points.some(p=>!Array.isArray(p)||p.length!==2||!p.every(finite))) invalid();
        clean.points=f.points.map(p=>p.slice());
      }
      return clean;
    });
    return {format:"wu-village-map",version:1,name:raw.name.trim(),bounds:raw.bounds.slice(),features};
  }
  function fromTemplate(template, x, z, extra={}) {
    return {name:template.name,kind:template.kind,w:template.w,h:template.h,status:template.status||"planned",
      group:template.group||kinds[template.kind],notes:template.notes||"",angle:0,origin:"本次摆放",x,z,id:uid(),...extra};
  }
  function initial(mode){
    const base=window.WU_BASELINE, catalog=window.WU_CATALOG;
    const features=mode==="blank"?[]:base.features.map(f=>({...copy(f),origin:"0.9.0 实测"}));
    if(mode==="proposal"){
      const templates=new Map(catalog.templates.map(t=>[t.id,t]));
      for(const a of catalog.additions){
        const t=templates.get(a.template);
        if(!t) throw Error("布局草案缺少建筑模板："+a.template);
        const {template,...extra}=a;
        features.push(fromTemplate(t,a.x,a.z,{...extra,origin:"布局提案"}));
      }
    }
    const names={current:"吴家村 · 游戏现状",proposal:"吴家村 · 完整布局草案",blank:"我的新村图"};
    return checked({format:"wu-village-map",version:1,name:names[mode],bounds:base.bounds,features});
  }
  function roadOutline(path,width){
    const normals=[];
    for(let i=1;i<path.length;i++){const dx=path[i][0]-path[i-1][0],dz=path[i][1]-path[i-1][1],d=Math.hypot(dx,dz);normals.push([-dz/d,dx/d]);}
    const left=[],right=[];
    path.forEach(([x,z],i)=>{
      const a=normals[Math.max(0,i-1)], b=normals[Math.min(i,normals.length-1)];
      const sx=a[0]+b[0], sz=a[1]+b[1],den=Math.max(.6,1+a[0]*b[0]+a[1]*b[1]);
      const nx=(sx||sz?sx/den:b[0])*width/2,nz=(sx||sz?sz/den:b[1])*width/2;
      left.push([round(x+nx),round(z+nz)]);right.push([round(x-nx),round(z-nz)]);
    });
    return left.concat(right.reverse());
  }
  return {kinds,statuses,colors,isProposal,copy,uid,round,box,corners,boundsOf,place,checked,initial,fromTemplate,roadOutline};
})();
