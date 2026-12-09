// Run directly with Node, without a package install.
const assert = require("node:assert/strict");
global.window = global;
for (const source of ["baseline","catalog","model"]) require("./" + source + ".js");
const M = WU_MODEL;
const current = M.initial("current"), proposal = M.initial("proposal"), blank = M.initial("blank");
assert.equal(current.features.length, WU_BASELINE.features.length);
assert.equal(proposal.features.length, current.features.length + WU_CATALOG.additions.length);
assert.equal(blank.features.length, 0);
assert.equal(new Set(WU_CATALOG.templates.map(f => f.id)).size, WU_CATALOG.templates.length);
assert.equal(current.features.filter(M.isProposal).length, 0);
assert.equal(proposal.features.filter(M.isProposal).length, WU_CATALOG.additions.length);
for (const status of ["active","exterior","closed","planned"]) assert(proposal.features.some(f => f.status === status));
assert.deepEqual(M.checked(JSON.parse(JSON.stringify(proposal))), proposal);
const polygon = {x:2,z:1,w:4,h:2,angle:0,points:[[0,0],[4,0],[4,2],[0,2]]};
const moved = M.place(polygon,{x:4,z:2});
assert.deepEqual(moved.points, [[2,1],[6,1],[6,3],[2,3]]);
const turned = M.place(moved,{angle:90});
assert.deepEqual(M.box(turned.points), [3,0,2,4]);
assert.deepEqual(M.place(turned,{angle:0}).points, moved.points);
assert.deepEqual(M.box(M.roadOutline([[0,0],[10,0]],3)),[0,-1.5,10,3]);
assert.throws(() => M.checked({...current,features:[current.features[0],current.features[0]]}));
assert.throws(() => M.checked({...blank,bounds:[0,0,NaN,0]}));
assert.throws(() => M.checked({...current,features:[{...current.features[0],kind:"__proto__"}]}));
console.log("Map data and editing rules OK: " + current.features.length + " surveyed, " +
  WU_CATALOG.additions.length + " additions, " + WU_CATALOG.templates.length + " library items.");
