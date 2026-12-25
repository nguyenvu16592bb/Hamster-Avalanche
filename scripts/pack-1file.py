"""Pack build/webgl into one HTML file (open straight from file:// on a phone).

GFX pass (local, not pushed):
- Light post-process overlay (2D canvas, pointer-events:none, no shaders):
  vignette, per-world color grade, sun/moon glow, aurora bands (world 3),
  speed streaks when rolling fast, POW flash on smash. Toggled by the
  in-game "Hiệu ứng" setting (hs_fx in the save); quality tier (hs_quality)
  also caps devicePixelRatio (Low 1.25 / High 2) before the game boots.
- MOSS image slots: if ../assets-moss/ (or ./assets-moss/) contains
  sky.* / snow.* / wood.* (png/jpg/webp), they are downscaled and embedded
  as soft-light texture overlays. Missing files = plain gradient fallback,
  build never breaks.
"""
import base64, glob, io, json, os, re, sys

root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
webgl = os.path.join(root, 'build/webgl')
js = open(glob.glob(os.path.join(webgl, 'game.*.js'))[0], encoding='utf-8').read()

# --- Haptics (restored from v3; GFX branch had only the Rung toggle) -------
# GameController.buzz(kind) in game.v is a no-op hook; replace its body in
# the built JS with a call into window.__hsBuzz (defined below), which calls
# navigator.vibrate and honours the Rung setting (this.vibrate_on/hs_vibrate).
buzz_re = re.compile(r"buzz\(([A-Za-z_$][\w$]*)\)\{[^{}]*\}")
js, n_buzz = buzz_re.subn(
    r"buzz(\1){window.__hsBuzz&&window.__hsBuzz(\1,this.vibrate_on)}", js)
if n_buzz != 1:
    sys.exit(f'pack-1file: buzz patch expected exactly 1 match, got {n_buzz} '
             '(game.v buzz() changed? update the patch, do not ship silent no-vibrate)')
print('pack-1file: buzz -> navigator.vibrate patch applied (1 site)')
assets = {}
for path in glob.glob(os.path.join(webgl, 'assets/**/*'), recursive=True):
    if os.path.isfile(path):
        rel = 'assets/' + os.path.relpath(path, os.path.join(webgl, 'assets'))
        assets[rel] = base64.b64encode(open(path, 'rb').read()).decode()


def moss_slot(name):
    """Return a data URI for assets-moss/<name>.* downscaled, or '' if absent."""
    for base in (os.path.join(os.path.dirname(root), 'assets-moss'),
                 os.path.join(root, 'assets-moss'),
                 os.path.join(os.path.dirname(root), 'assets-moss', 'raw')):
        for ext in ('png', 'jpg', 'jpeg', 'webp'):
            for path in sorted(glob.glob(os.path.join(base, f'{name}*.{ext}'))):
                try:
                    from PIL import Image
                    im = Image.open(path).convert('RGB')
                    im.thumbnail((768, 768))
                    buf = io.BytesIO()
                    im.save(buf, 'JPEG', quality=72)
                    data = buf.getvalue()
                    print(f'moss {name}: {path} -> {len(data)} B jpeg')
                    return 'data:image/jpeg;base64,' + base64.b64encode(data).decode()
                except Exception as e:  # no PIL / bad image: embed raw if small
                    raw = open(path, 'rb').read()
                    if len(raw) <= 900_000:
                        mime = 'image/png' if ext == 'png' else 'image/jpeg'
                        print(f'moss {name}: {path} raw {len(raw)} B ({e})')
                        return f'data:{mime};base64,' + base64.b64encode(raw).decode()
                    print(f'moss {name}: skipped {path} ({e})')
                    return ''
    print(f'moss {name}: absent, gradient fallback')
    return ''


moss = {k: moss_slot(k) for k in ('sky', 'snow', 'wood')}

html = '''<!doctype html>
<html lang="vi">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no, viewport-fit=cover">
<title>Hamster Tuyết</title>
<style>
html,body{margin:0;height:100%;background:#87c8f5;overflow:hidden}
#velo-canvas{display:none;position:fixed;inset:0;width:100vw;height:100dvh;outline:none;touch-action:none;user-select:none;-webkit-user-select:none;-webkit-tap-highlight-color:transparent}
#velo-loading{position:fixed;inset:0;z-index:10;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:14px;color:#fff;font:700 22px/1.4 system-ui,sans-serif;text-shadow:0 2px 6px rgba(0,60,120,.5)}
#velo-bar{width:min(320px,70vw);height:10px;border-radius:5px;background:rgba(0,40,90,.45);overflow:hidden}
#velo-progress{width:0;height:100%;background:#ffd23c;transition:width .15s}
#fx{position:fixed;inset:0;z-index:5;pointer-events:none}
.moss{position:fixed;left:0;right:0;z-index:4;pointer-events:none;background-size:cover;background-position:center;mix-blend-mode:soft-light;display:none}
#moss-sky{top:0;height:48dvh;opacity:.6;-webkit-mask-image:linear-gradient(#000 55%,transparent);mask-image:linear-gradient(#000 55%,transparent)}
#moss-snow{bottom:0;height:42dvh;opacity:.38;-webkit-mask-image:linear-gradient(transparent,#000 60%);mask-image:linear-gradient(transparent,#000 60%)}
#moss-wood{inset:0;height:100dvh;opacity:.18}
</style>
</head>
<body>
<canvas id="velo-canvas"></canvas>
<div class="moss" id="moss-sky"></div>
<div class="moss" id="moss-snow"></div>
<div class="moss" id="moss-wood"></div>
<canvas id="fx"></canvas>
<div id="velo-loading"><div>HAMSTER TUYẾT</div><div id="velo-bar"><div id="velo-progress"></div></div><div style="font-size:15px">Đang tải...</div></div>
<script>
// Haptics shim: game.v buzz(kind) is patched to call this (see above).
// `on` is the in-game Rung setting (hs_vibrate); off means no vibration.
window.__hsBuzzCalls = [];
window.__hsBuzz = (kind, on) => {
  const patterns = {pow: [35], combo: [30, 40, 70], launch: [25], stop: [70, 50, 70]};
  const pattern = patterns[kind] || [30];
  window.__hsBuzzCalls.push({kind, on: !!on, pattern});
  if (window.__hsBuzzCalls.length > 100) window.__hsBuzzCalls.shift();
  if (!on) return;
  try { if (navigator.vibrate) navigator.vibrate(pattern); } catch (e) {}
};
const __assets = __ASSETS__;
const __moss = __MOSS__;
// ---- save peek (quality / fx / world) + DPR cap by tier, before the game boots
function __save(){try{const o={};const raw=localStorage.getItem('hamster-tuyet/save')||'';
  for(const line of raw.split('\\n')){const m=line.match(/^\\s*(\\w+)\\s*=\\s*(.+?)\\s*$/);if(m)o[m[1]]=m[2];}return o;}catch(e){return{};}}
let __sv=__save();
const __realDpr=window.devicePixelRatio||1;
try{Object.defineProperty(window,'devicePixelRatio',{configurable:true,get(){
  const cap=(__sv.hs_quality==='1')?2:1.25;return Math.min(__realDpr,cap);}});}catch(e){}
for(const k in __moss){if(__moss[k]){const el=document.getElementById('moss-'+k);
  el.style.backgroundImage='url('+__moss[k]+')';el.style.display='block';}}
const __fetch = window.fetch.bind(window);
window.fetch = (url, opts) => {
  const u = String(url).split('?')[0];
  for (const k in __assets) {
    if (u.endsWith(k)) {
      const bin = atob(__assets[k]); const bytes = new Uint8Array(bin.length);
      for (let i = 0; i < bin.length; i++) bytes[i] = bin.charCodeAt(i);
      return Promise.resolve(new Response(bytes, {status: 200}));
    }
  }
  return __fetch(url, opts);
};
// ---- light post-process overlay: vignette + grade + glow + speed lines + POW flash
(function(){
  const cv=document.getElementById('fx'),ctx=cv.getContext('2d');
  let W=0,H=0,vig=null,flash=0,lastSmash=-1,t0=performance.now();
  const grades=['rgba(255,166,88,0.05)','rgba(90,220,170,0.04)','rgba(70,90,255,0.07)'];
  function resize(){W=cv.width=Math.round(innerWidth*0.6);H=cv.height=Math.round(innerHeight*0.6);
    cv.style.width=innerWidth+'px';cv.style.height=innerHeight+'px';
    vig=ctx.createRadialGradient(W/2,H*0.46,Math.min(W,H)*0.42,W/2,H*0.52,Math.max(W,H)*0.78);
    vig.addColorStop(0,'rgba(10,16,48,0)');vig.addColorStop(1,'rgba(10,16,48,0.28)');}
  addEventListener('resize',resize);resize();
  setInterval(()=>{__sv=__save();
    const sm=parseInt(__sv.hs_dbg_smashed||'-1',10);
    if(lastSmash>=0&&sm>lastSmash)flash=Math.min(1,flash+0.55*(sm-lastSmash));
    if(sm>=0)lastSmash=sm;},400);
  function frame(now){
    requestAnimationFrame(frame);
    const fxOn=__sv.hs_fx!=='false'&&__sv.hs_dbg_fx!=='0';
    document.querySelectorAll('.moss').forEach(el=>{if(el.style.backgroundImage)el.style.visibility=fxOn?'visible':'hidden';});
    if(!fxOn){ctx.clearRect(0,0,W,H);return;}
    const world=Math.min(2,Math.max(0,parseInt(__sv.hs_dbg_world||__sv.hs_world||'0',10)||0));
    const speed=parseInt(__sv.hs_dbg_speed||'0',10)||0;
    const t=(now-t0)/1000;
    ctx.clearRect(0,0,W,H);
    ctx.fillStyle=grades[world];ctx.fillRect(0,0,W,H);           // color grade theo world
    // sun / moon glow (additive-ish radial, goc tren phai)
    const gx=W*0.82,gy=H*0.10,gr=Math.max(W,H)*0.42;
    const glow=ctx.createRadialGradient(gx,gy,0,gx,gy,gr);
    const gc=world===2?'190,220,255':'255,205,120';
    glow.addColorStop(0,'rgba('+gc+',0.20)');glow.addColorStop(1,'rgba('+gc+',0)');
    ctx.globalCompositeOperation='lighter';ctx.fillStyle=glow;ctx.fillRect(0,0,W,H*0.6);
    if(world===2){ // aurora bands mem o world dem
      for(let i=0;i<2;i++){ctx.beginPath();
        for(let x=0;x<=W;x+=14){const y=H*(0.07+i*0.055)+Math.sin(x*0.012+t*0.7+i*2)*H*0.018;
          x===0?ctx.moveTo(x,y):ctx.lineTo(x,y);}
        ctx.strokeStyle=i?'rgba(150,130,255,0.20)':'rgba(90,255,180,0.24)';
        ctx.lineWidth=H*0.035;ctx.stroke();}
    }
    ctx.globalCompositeOperation='source-over';
    if(speed>55){ // vet toc do khi lan nhanh
      const a=Math.min(0.5,(speed-55)/90);
      ctx.strokeStyle='rgba(255,255,255,'+a+')';ctx.lineWidth=2;
      for(let i=0;i<14;i++){const side=i%2?1:-1;
        const y=((i*97+t*900)%H);const x=side<0?W*0.04:W*0.96;
        ctx.beginPath();ctx.moveTo(x,y);ctx.lineTo(x-side*W*0.10,y+H*0.05);ctx.stroke();}
    }
    if(flash>0.01){ // POW flash
      const fg=ctx.createRadialGradient(W/2,H*0.45,0,W/2,H*0.45,Math.max(W,H)*0.6);
      fg.addColorStop(0,'rgba(255,214,110,'+(0.30*flash)+')');fg.addColorStop(1,'rgba(255,214,110,0)');
      ctx.globalCompositeOperation='lighter';ctx.fillStyle=fg;ctx.fillRect(0,0,W,H);
      ctx.globalCompositeOperation='source-over';flash*=0.90;
    }
    ctx.fillStyle=vig;ctx.fillRect(0,0,W,H);                     // vignette
  }
  requestAnimationFrame(frame);
})();
</script>
<script type="module">
__JS__
</script>
</body>
</html>
'''
html = (html.replace('__ASSETS__', json.dumps(assets))
            .replace('__MOSS__', json.dumps(moss))
            .replace('__JS__', js.replace('</script', '<\\/script')))
out = os.path.join(root, 'hamster-tuyet-1file.html')
open(out, 'w', encoding='utf-8').write(html)
print(out, os.path.getsize(out))
