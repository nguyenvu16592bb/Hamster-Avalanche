# Hamster Tuyet (Snow Hamster) — Velo Engine

**Chơi luôn trên điện thoại:** https://nguyenvu16592bb.github.io/Hamster-Avalanche/

Game kéo ná phóng bóng hamster lăn tuyết, viết bằng **Velo Engine** (ngôn ngữ V,
kiến trúc Node + Component + Scene), dựa trên gameplay video Hamster Avalanche đã quay.
Đồ hoạ là bộ model nguyên bản "Bản Sương" (bản vùng cao mùa sương giá), dựng bằng
code trong `models.v`: nhà trình tường mái rạ, cây mận, thông tròn, núi đá tai mèo, dây cờ
thổ cẩm, ông rơm, phên tre, lợn bản, cụm băng, gùi cam, đồng hoa bạc, hamster đội mũ len
trong cuộn len, trụ đá treo đèn. Mỗi vật là một mesh tô bằng `assets/sprites/palette.png`.

## Cách chơi (điện thoại)

Mở `hamster-tuyet-1file.html` bằng Chrome là chơi ngay, không cần mạng/server.
- Kéo bóng xuống trong ná (thanh POWER), thả để phóng.
- Sau khi phóng, giữ kéo trái/phải (hoặc A/D) lái bóng lăn, đâm ông rơm/phên tre/lợn bản
  lấy combo + xu, tránh cụm băng.
- Cuối lượt bấm STOP (hoặc Space) ở Coin Rush để chốt hệ số nhân xu.
- Xu dùng nâng cấp 16 loại x 50 cấp (2 trang) (lực ná, bóng to, nam châm, combo, lăn xa, vỏ cứng, thưởng đích, đồng quý), mua x1/x10/tối đa, mua skin,
  mở vùng 2 Rừng Mận / vùng 3 Đêm Cực Quang; có nhiệm vụ, cài đặt, tạm dừng.
- Tiến độ lưu tự động (localStorage qua `scene.store` của Velo).

- Vuốt lên để nhảy, chạm nhanh để tăng tốc (phím: mũi tên lên / Space). Không có nút trên màn hình.
- Rơi từ trên cao dậm vỡ vật quanh bóng; vệt băng trơn đẩy thêm đà; lợn vàng chạy trốn thưởng lớn;
  cứ 8 combo liền thì cuồng nhiệt: đuôi cực quang, phá cả băng, xu nhân đôi.
- Vạch đích ở 60, 140, 240, 360, 500 m...: mỗi vạch thưởng xu và đẩy thêm đà.
  Mốc cờ cam đánh dấu kỷ lục của bạn.

## Cấu trúc project Velo

```
main.v                  app.new(720x1280, expand) + render3d.install + đăng ký GameController
game.v                  GameController: state machine boot/home/sling/roll/rush/result/shop/...
world.v                 bảng màu 3 vùng + đặt model vào cảnh
models.v                hình khối của từng model
geo.v                   bộ dựng mesh low-poly
scripts/make-palette.py tạo palette.png + palette.v
ui.v                    dựng UI Canvas (Panel/Button/Label/ProgressBar) theo design 720x1280
assets/scenes/main.scene  Environment3D + Sun + Camera3D + World + Game + HUD Canvas
assets/sounds/*.wav     âm thanh tự tổng hợp (phóng/POW/xu/click/thắng/STOP)
velo.toml               tên/id/version app
scripts/make-audio.py   tạo nhạc nền 4 bài + âm thanh (nguyên bản)
scripts/pack-1file.py   đóng gói build/webgl thành 1 file HTML mở thẳng file://
tests/play-test.mjs     test chơi thật headless 2 lượt + mọi scene + audit khổ màn hình
```

Đã đọc repo Velo tại `~/workspace/.velo-check/velo` (README mục 3D/WebGL/UI/Audio,
`examples/demo3d` main.v/game.v/main.scene, `core/component.v`, `core/node.v`,
`core/input.v` touch giả lập chuột, `core/store.v`, `render/ui.v`, `render3d/components.v`)
và project cũ `~/workspace/Velo3dTownDefend/demo3d`. API dùng: `app.new`,
`render3d.install`, `registry.register[T]`, `core.Component` lifecycle `start/update`,
`Node.new/add_child/add_component[T]/get_component[T]`, `Transform3D/MeshRenderer3D/
Camera3D/Environment3D/DirectionalLight3D/Particles3D`, UI `Canvas/UITransform/Panel/
Button/Label/ProgressBar`, `audio.AudioSource`, `scene.store` lưu localStorage,
`input.mouse/mouse_pressed/mouse_released/axis_x/was_pressed` (chạm = chuột).

## Build lại

Cần V compiler (`v`) + Node.js trên PATH (hai thứ này nằm NGOÀI zip) và Python 3 + Pillow
cho pack MOSS. Engine + CLI nằm trong zip: `../engine/velo` và `../tools/velo`
(chạy từ thư mục gốc của zip đã giải nén):

```bash
cd project
VELO_HOME=$PWD/../engine/velo ../tools/velo build webgl --release
python3 scripts/pack-1file.py   # -> hamster-tuyet-1file.html (gồm ảnh MOSS ở ../assets-moss/)
node tests/play-test.mjs        # chơi thật headless + audit khổ màn hình
node tests/dau-audit.mjs        # Home/Cài đặt/Nâng cấp/Nhiệm vụ ở 360/390/412
node tests/vibrate-test.mjs     # rung thật (navigator.vibrate) + tắt Rung thì im
```

`velo build webgl` dịch mã V sang JavaScript chạy trên WebGL runtime TypeScript của
engine (kể cả render3d) — đây là bản build thật bằng Velo, không phải viết lại JS tay.
Desktop/Android/iOS: `velo run`, `velo build android`... theo README của engine
(chưa build APK trong vòng này).

## Gói Android

`android/` chứa mã nguồn vỏ Android (WebView chạy `hamster-tuyet-1file.html`, không cần mạng) và
`build-apk.sh`. **Zip này KHÔNG chứa khóa ký `hamster-tuyet.jks` hay mật khẩu** (đã loại khi copy);
muốn build APK ký như bản cũ phải dùng khóa gốc giữ riêng. Tăng `versionCode` trong
`AndroidManifest.xml` mỗi lần cập nhật.

## Bản GFX local (2026-12-25, chưa đẩy GitHub)

- Cài đặt có **Chất lượng Thấp/Cao** (mặc định Thấp cho máy yếu, save cũ giữ nguyên)
  và **Hiệu ứng Bật/Tắt**, lưu trong save (`hs_quality`/`hs_fx`).
  Thấp: tắt shadow map (dùng blob shadow), spawn/culling gần hơn, LOD ẩn hàng rào/cây xa,
  fog đậm hơn, DPR cap 1.25. Cao: shadow map 1024, tầm xa đầy đủ, DPR cap 2.
- Post-process nhẹ trong bản 1-file (overlay 2D, không shader nặng): vignette,
  color grade theo world, glow mặt trời/trăng, cực quang world 3, vệt tốc độ, flash POW.
  Trong engine: tuyết rơi Particles3D, fog theo tier, blob shadow, emissive/rim xu + đèn.
- Ảnh MOSS: đặt `sky.*`/`snow.*`/`wood.*` vào `../assets-moss/` (hoặc `assets-moss/raw/`)
  rồi chạy lại `scripts/pack-1file.py` — tự nén/nhúng soft-light; không có thì fallback gradient.
- Build bản này cần engine có Skybox3D/shadow map: dùng bản copy
  `~/workspace/hamster-gfx/engine/velo` + CLI `~/workspace/hamster-gfx/tools/velo`
  (engine `~/.velo-check` cũ thiếu Skybox3D, build sẽ lỗi). Bản copy này KHÔNG chứa
  khóa ký Android (`.jks`/mật khẩu đã loại khi copy).


## Bản GFX + dấu + rung (2026-12-25 tối, đã đẩy GitHub Pages)

Hợp nhất UI tiếng Việt có dấu của bản v3 (sáng 25/12) vào bản đồ họa GFX
(MOSS + post-process + Chất lượng Thấp/Cao + Hiệu ứng + model nhẹ + nhạc + save
giữ nguyên; diff so với GFX chỉ là chuỗi chữ + buzz). Phát hiện khi hợp nhất:
bản GFX/live chỉ có nút Rung bật/tắt, hàm `buzz()`/`navigator.vibrate` của v3
đã mất — bản này khôi phục đủ: phóng [25], POW [35], combo [30,40,70],
CHỐT [70,50,70], tắt Rung (`hs_vibrate`) thì không rung.
Kiểm headless: play-test 32/32, dau-audit 360/390/412 33/33, vibrate 7/7,
0 pageerror. Chưa kiểm SPARK 20 thật, chưa đẩy GitHub/Pages.
