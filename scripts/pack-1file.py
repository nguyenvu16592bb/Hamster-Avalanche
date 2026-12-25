import base64, glob, json, os
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
webgl = os.path.join(root, 'build/webgl')
js = open(glob.glob(os.path.join(webgl, 'game.*.js'))[0], encoding='utf-8').read()
assets = {}
for path in glob.glob(os.path.join(webgl, 'assets/**/*'), recursive=True):
    if os.path.isfile(path):
        rel = 'assets/' + os.path.relpath(path, os.path.join(webgl, 'assets'))
        assets[rel] = base64.b64encode(open(path, 'rb').read()).decode()
html = '''<!doctype html>
<html lang="vi">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no, viewport-fit=cover">
<title>Hamster Tuyet</title>
<style>
html,body{margin:0;height:100%;background:#87c8f5;overflow:hidden}
#velo-canvas{display:none;position:fixed;inset:0;width:100vw;height:100dvh;outline:none;touch-action:none;user-select:none;-webkit-user-select:none;-webkit-tap-highlight-color:transparent}
#velo-loading{position:fixed;inset:0;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:14px;color:#fff;font:700 22px/1.4 system-ui,sans-serif;text-shadow:0 2px 6px rgba(0,60,120,.5)}
#velo-bar{width:min(320px,70vw);height:10px;border-radius:5px;background:rgba(0,40,90,.45);overflow:hidden}
#velo-progress{width:0;height:100%;background:#ffd23c;transition:width .15s}
</style>
</head>
<body>
<canvas id="velo-canvas"></canvas>
<div id="velo-loading"><div>HAMSTER TUYET</div><div id="velo-bar"><div id="velo-progress"></div></div><div style="font-size:15px">Dang tai...</div></div>
<script>
const __assets = __ASSETS__;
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
</script>
<script type="module">
__JS__
</script>
</body>
</html>
'''
html = html.replace('__ASSETS__', json.dumps(assets)).replace('__JS__', js.replace('</script', '<\\/script'))
out = os.path.join(root, 'hamster-tuyet-1file.html')
open(out, 'w', encoding='utf-8').write(html)
print(out, os.path.getsize(out))
