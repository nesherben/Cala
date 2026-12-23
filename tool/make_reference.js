// Ejecuta el motor de docs/prototipo/cala.html y guarda imágenes de referencia
// (RGB comprimido) en test/fixtures/. Uso: node tool/make_reference.js
// CAPAS: quita del prototipo las que aún no existen en Dart. Al portar una capa,
// borrar aquí su recorte y volver a generar.
const fs = require('fs'), path = require('path'), zlib = require('zlib');
const root = path.join(__dirname, '..');
let js = fs.readFileSync(path.join(root, 'docs/prototipo/cala.html'), 'utf8')
  .match(/<script>\{([\s\S]*)\}<\/script>/)[1];
const cut = (from, to) => {
  const a = js.indexOf(from), b = js.indexOf(to, a);
  if (a < 0 || b < 0) throw Error('No encuentro ' + from);
  js = js.slice(0, a) + js.slice(b);
};
cut('if(night>.3&&cur.cl<.8)for(const[a,b,c]of stars)', '// sol y luna');
cut('// montes lejanos', '// mar\n');
cut('// barca', '// trama');
js = js.slice(0, js.indexOf('let last=0;const loop'));
const W = 165, H = 200, out = path.join(root, 'test/fixtures');
const el = { style: { setProperty() {} }, getContext: () => ({
  createImageData: (w, h) => ({ data: new Uint8ClampedArray(w * h * 4) }), putImageData() {} }),
  getBoundingClientRect: () => ({ width: W * 2, height: H * 2 }) };
const document = { getElementById: () => el, querySelector: () => el, documentElement: el };
const codes = { clear: 0, partly: 2, cloudy: 3, fog: 45, rain: 61, snow: 71, storm: 95 };
const run = new Function('document', 'matchMedia', 'devicePixelRatio', 'job', js + `
  size();
  data={h:{code:[],cloud:[],wind:[],temp:[]},d:[{sr:7.6,ss:18.4}]};day=0;
  return (h,code,cloud,wind,ms)=>{hour=h;data.h.code[h]=code;data.h.cloud[h]=cloud;data.h.wind[h]=wind;data.h.temp[h]=12;
    Object.assign(cur,{h:12,cl:0,rain:0,snow:0,fog:0,storm:0,pal:null,sr:7.5,ss:18.5});frame(ms,true);return [img.data,W,H]};`);
const frame = run(document, () => ({ matches: false }), 1);
for (const [sky, code] of Object.entries(codes)) for (const h of [2, 8, 13, 18]) {
  const cloud = { clear: 5, partly: 45, fog: 60 }[sky] ?? 95;
  const [d, w, ht] = frame(h, code, cloud, sky === 'storm' ? 38 : 12, 4000);
  if (w !== W || ht !== H) throw Error('Tamaño inesperado ' + w + 'x' + ht);
  const rgb = Buffer.alloc(W * H * 3);
  for (let i = 0; i < W * H; i++) for (let k = 0; k < 3; k++) rgb[i * 3 + k] = d[i * 4 + k];
  fs.writeFileSync(path.join(out, `${sky}_${h}.rgb.gz`), zlib.gzipSync(rgb));
}
console.log('Referencias generadas en', out);
