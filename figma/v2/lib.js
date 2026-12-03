
// ===== LoveStars v2 · Figma build helpers =====
const HEX = {'color/paper':'#FFF6EE','color/surface':'#FFFFFF','color/soft':'#FDEEE9','color/ink':'#2E2622','color/primary':'#E8627B','color/primary-deep':'#C14A60','color/sunny':'#F6C453','color/mint':'#7FBF9B','color/sky':'#8EC5E8','color/coral':'#E5604F','color/text-2':'#6B5D57','color/text-3':'#A89A93'};
const vars = await figma.variables.getLocalVariablesAsync();
const V = {}; for (const v of vars) V[v.name] = v;
function rgb(h){h=h.replace('#','');return {r:parseInt(h.slice(0,2),16)/255,g:parseInt(h.slice(2,4),16)/255,b:parseInt(h.slice(4,6),16)/255};}
function paints(name){const p={type:'SOLID',color:rgb(HEX[name])};return [figma.variables.setBoundVariableForPaint(p,'color',V[name])];}
function strokes(name){const p={type:'SOLID',color:rgb(HEX[name])};return [figma.variables.setBoundVariableForPaint(p,'color',V[name])];}
const tStyles = {}; for (const s of await figma.getLocalTextStylesAsync()) tStyles[s.name]=s;
const eStyles = {}; for (const s of await figma.getLocalEffectStylesAsync()) eStyles[s.name]=s;
await Promise.all([
  figma.loadFontAsync({family:'Smiley Sans',style:'Oblique'}),
  figma.loadFontAsync({family:'Noto Sans SC',style:'Regular'}),
  figma.loadFontAsync({family:'Noto Sans SC',style:'Bold'}),
  figma.loadFontAsync({family:'Noto Sans SC',style:'Medium'}),
]);
// txt(chars, style, color, wrapWidth?) -> TEXT
async function txt(chars, styleName, colorName, wrapW){
  const t = figma.createText();
  t.fontName = tStyles[styleName].fontName;
  t.characters = chars;
  t.fills = paints(colorName || 'color/ink');
  if (wrapW) { t.textAutoResize = 'HEIGHT'; t.resize(wrapW, t.height); }
  else { t.textAutoResize = 'WIDTH_AND_HEIGHT'; }
  await t.setTextStyleIdAsync(tStyles[styleName].id);
  return t;
}
// frame(w,h,{fill,stroke,strokeColor,radius,shadow,clip,name}) -> FRAME
async function frame(w,h,o){
  o = o || {};
  const f = figma.createFrame();
  f.resize(w,h);
  f.fills = o.fill ? paints(o.fill) : [];
  if (o.stroke){ f.strokes = strokes(o.strokeColor||'color/ink'); f.strokeWeight = o.stroke; f.strokeAlign='INSIDE'; }
  if (o.radius !== undefined) f.cornerRadius = o.radius;
  if (o.shadow) f.setEffectStyleIdAsync(eStyles[o.shadow].id);
  if (o.name) f.name = o.name;
  if (o.clip) f.clipsContent = true;
  return f;
}
function at(n,x,y){ n.x=x; n.y=y; return n; }
function center(parent, child){ child.x=(parent.width-child.width)/2; child.y=(parent.height-child.height)/2; return child; }
function row(parent, kids, opts){ // horizontal auto place
  opts = opts || {};
  let x = opts.x || 0; const y = opts.y || 0; const gap = opts.gap || 8;
  for (const k of kids){ k.x = x; k.y = y; parent.appendChild(k); x += k.width + gap; }
  return x;
}
// svg(name, width?) - imports an asset from the assets page by name
const assetPage = figma.root.children.find(p=>p.name.startsWith('04-v2'));
await assetPage.loadAsync();
const ASSETS = {};
for (const n of assetPage.children) ASSETS[n.name] = n;
async function svg(name, width){
  const src = ASSETS[name];
  if (!src) throw new Error('missing asset ' + name);
  const inst = src.createInstance ? src.createInstance() : src.clone();
  if (width) { const r = width / inst.width; inst.resize(width, inst.height * r); }
  inst.name = name;
  return inst;
}
// lay out a component set grid (variants default stack at 0,0)
function layoutSet(set, opts){
  opts = opts || {};
  const pad = opts.pad === undefined ? 24 : opts.pad;
  const gap = opts.gap === undefined ? 24 : opts.gap;
  let x = pad, y = pad, rowH = 0, maxX = 0;
  const perRow = opts.perRow || set.children.length;
  let i = 0;
  for (const c of set.children){
    if (i > 0 && i % perRow === 0){ x = pad; y += rowH + gap; rowH = 0; }
    c.x = x; c.y = y;
    x += c.width + gap;
    rowH = Math.max(rowH, c.height);
    maxX = Math.max(maxX, x - gap + pad);
    i++;
  }
  set.resize(maxX, y + rowH + pad);
  return set;
}
// page helpers
function pageByName(prefix){ return figma.root.children.find(p=>p.name.startsWith(prefix)); }

// comp(w,h,opts) -> COMPONENT styled like a box (use for variants)
async function comp(w,h,o){
  o = o || {};
  const c = figma.createComponent();
  c.resize(w,h);
  c.fills = o.fill ? paints(o.fill) : [];
  if (o.stroke){ c.strokes = strokes(o.strokeColor||'color/ink'); c.strokeWeight = o.stroke; c.strokeAlign='INSIDE'; }
  if (o.radius !== undefined) c.cornerRadius = o.radius;
  if (o.shadow) c.setEffectStyleIdAsync(eStyles[o.shadow].id);
  if (o.name) c.name = o.name;
  if (o.clip) c.clipsContent = true;
  return c;
}

// tint(instance, colorName) - recolor vector strokes/fills inside an icon instance
function tint(node, colorName){
  const stack = [node];
  while (stack.length){
    const n = stack.pop();
    if (n.type === 'VECTOR' || n.type === 'BOOLEAN_OPERATION' || n.type === 'ELLIPSE' || n.type === 'RECTANGLE' || n.type === 'POLYGON' || n.type === 'STAR'){
      try { if (n.strokes && n.strokes.length) n.strokes = strokes(colorName); } catch(e){}
      try { if (n.fills && n.fills.length) n.fills = paints(colorName); } catch(e){}
    }
    if ('children' in n) for (const c of n.children) stack.push(c);
  }
  return node;
}

// component instance helpers
async function inst(setId, variantName){
  const set = await figma.getNodeByIdAsync(setId);
  const v = set.children.find(c=>c.name===variantName);
  if (!v) throw new Error('variant missing: '+variantName+' in '+set.name);
  return v.createInstance();
}
function labelOf(n){ return n.findOne(k=>k.type==='TEXT'); }
async function btn(setId, variantName, text, width){
  const b = await inst(setId, variantName);
  const t = labelOf(b);
  if (t) t.characters = text;
  if (width) b.resize(width, b.height);
  return b;
}
async function tag(tone, text){
  const b = await inst('75:756', 'tone='+tone);
  const t = labelOf(b);
  if (t) t.characters = text;
  const t2 = labelOf(b);
  b.resize(Math.max(48, t2.width+20), 27);
  return b;
}
async function tabBar(badge){
  const b = await inst('75:839', badge ? 'badge=dot' : 'badge=none');
  b.x = 0; b.y = 761;
  return b;
}
async function navBar(title, withAction){
  const b = await frame(390,44,{fill:'color/paper',name:'Nav'});
  b.x = 0; b.y = 0;
  const back = await frame(36,36,{fill:'color/surface',stroke:2,radius:12,shadow:'v2/shadow/tag',name:'Back'});
  back.appendChild(center(back, await svg('ic-arrow-left',18)));
  b.appendChild(at(back,16,4));
  const t = await txt(title,'v2/Title/20','color/ink');
  b.appendChild(at(t,(390-t.width)/2,10));
  if (withAction){
    const act = await frame(36,36,{fill:'color/surface',stroke:2,radius:12,shadow:'v2/shadow/tag',name:'Action'});
    act.appendChild(center(act, await svg('ic-settings',18)));
    b.appendChild(at(act,338,4));
  }
  return b;
}
async function pageShell(name, x, y){
  const p = await frame(390,844,{fill:'color/paper',name,clip:true});
  p.x = x; p.y = y;
  pageByName('06-v2').appendChild(p);
  return p;
}
async function sectionTitle(parent, y, title, count, right){
  const h = await frame(358,24,{name:'Section/'+title});
  h.x = 16; h.y = y;
  const t = await txt(title,'v2/Title/20','color/ink');
  h.appendChild(at(t,0,0));
  if (count !== null && count !== undefined){
    const b = await frame(20,20,{fill:'color/primary',radius:10,stroke:1.5,name:'Badge'});
    b.appendChild(center(b, await txt(String(count),'v2/Caption/11','color/surface')));
    h.appendChild(at(b, t.width+8, 2));
  }
  if (right){
    const r = await txt(right,'v2/Label/13','color/text-2');
    h.appendChild(at(r, 358-r.width, 3));
  }
  parent.appendChild(h);
  return h;
}
