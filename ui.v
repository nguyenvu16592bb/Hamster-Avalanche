module main

import velo.core
import velo.render

// UI is built from code under the scene's Canvas, in a 720x1280 design space that is
// scaled/centered to the real screen every frame (see layout_ui in game.v), so buttons
// stay big and unclipped from 320px phones to landscape and PC.

struct Btn {
mut:
	id   string
	node &core.Node = unsafe { nil }
}

struct Popup {
mut:
	node &core.Node = unsafe { nil }
	label &render.Label = unsafe { nil }
	t    f32
	life f32 = 0.9
}

fn rgba(r int, g int, b int, a int) core.Color {
	return core.rgba(u8(r), u8(g), u8(b), u8(a))
}

fn (mut g GameController) ui_group(name string) &core.Node {
	mut n := core.Node.new(name)
	g.ui_root.add_child(mut n)
	g.groups[name] = n
	return n
}

fn (mut g GameController) add_label(mut parent core.Node, id string, text string, x f32, y f32, size int, color core.Color, align string) &render.Label {
	mut n := core.Node.new(id)
	n.position = core.vec2(x, y)
	n.add_component(&render.UITransform{
		size:   core.vec2(680, f32(size) * 1.5)
		anchor: core.vec2(if align == 'center' { f32(0.5) } else if align == 'right' { f32(1) } else { f32(0) }, 0.5)
	})
	mut l := n.add_component(&render.Label{
		text:           text
		size:           size
		color:          color
		align:          align
		valign:         'middle'
		shadow_color:   rgba(20, 40, 80, 200)
		shadow_offset:  core.vec2(2, 3)
		outline_color:  rgba(20, 40, 80, 160)
		outline_width:  2
	})
	parent.add_child(mut n)
	if id != '' {
		g.labels[id] = l
		g.label_nodes[id] = n
	}
	return l
}

fn (mut g GameController) add_panel(mut parent core.Node, x f32, y f32, w f32, h f32, color core.Color, radius f32) &core.Node {
	mut n := core.Node.new('Panel')
	n.position = core.vec2(x, y)
	n.add_component(&render.UITransform{
		size: core.vec2(w, h)
	})
	n.add_component(&render.Panel{
		color:        color
		radius:       radius
		border_color: rgba(255, 255, 255, 120)
		border_width: 3
	})
	parent.add_child(mut n)
	return n
}

fn (mut g GameController) add_btn(mut parent core.Node, id string, text string, x f32, y f32, w f32, h f32, color core.Color, size int) &core.Node {
	mut n := core.Node.new(id)
	n.position = core.vec2(x, y)
	n.add_component(&render.UITransform{
		size: core.vec2(w, h)
	})
	n.add_component(&render.Panel{
		color:        color
		radius:       h / 2.6
		border_color: rgba(255, 255, 255, 200)
		border_width: 4
	})
	n.add_component(&render.Button{})
	parent.add_child(mut n)
	g.add_label(mut n, '', text, 0, 0, size, core.white, 'center')
	g.btns << Btn{
		id:   id
		node: n
	}
	g.btn_nodes[id] = n
	return n
}

fn (mut g GameController) set_btn_text(id string, text string) {
	n := g.btn_nodes[id] or { return }
	for ch in n.children {
		if mut l := ch.get_component[render.Label]() {
			l.text = text
		}
	}
}

fn (mut g GameController) set_btn_color(id string, color core.Color) {
	n := g.btn_nodes[id] or { return }
	if mut p := n.get_component[render.Panel]() {
		p.color = color
	}
	// Button tint multiplies the panel color from a cached base; reset it by toggling
	if mut b := n.get_component[render.Button]() {
		b.has_base = false
	}
}

fn (mut g GameController) add_bar(mut parent core.Node, id string, x f32, y f32, w f32, h f32, fill core.Color) &render.ProgressBar {
	mut n := core.Node.new(id)
	n.position = core.vec2(x, y)
	n.add_component(&render.UITransform{
		size: core.vec2(w, h)
	})
	mut bar := n.add_component(&render.ProgressBar{
		progress:   0
		fill_color: fill
		back_color: rgba(15, 35, 70, 210)
		radius:     h / 2
	})
	parent.add_child(mut n)
	g.bars[id] = bar
	g.bar_nodes[id] = n
	return bar
}

fn (mut g GameController) set_label(id string, text string) {
	if mut l := g.labels[id] {
		l.text = text
	}
}

fn (mut g GameController) show_group(name string, on bool) {
	if mut n := g.groups[name] {
		n.active = on
	}
}

// popup: a rising POW!/combo/+coins label in the middle of the screen.
fn (mut g GameController) popup(text string, color core.Color, size int) {
	mut parent := g.groups['popups'] or { return }
	mut n := core.Node.new('Popup')
	n.position = core.vec2(360, 560)
	n.z_index = 50
	mut l := n.add_component(&render.Label{
		text:          text
		size:          size
		color:         color
		align:         'center'
		valign:        'middle'
		shadow_color:  rgba(120, 40, 0, 220)
		shadow_offset: core.vec2(3, 4)
		outline_color: rgba(90, 30, 0, 220)
		outline_width: 3
	})
	parent.add_child(mut n)
	g.popups << Popup{
		node:  n
		label: l
		t:     0
		life:  0.95
	}
}

fn (mut g GameController) update_popups(dt f32) {
	mut alive := []Popup{}
	for mut p in g.popups {
		p.t += dt
		if p.t >= p.life {
			p.node.destroy()
			continue
		}
		p.node.position.y -= 130 * dt
		k := 1 - p.t / p.life
		c := p.label.color
		p.label.color = core.rgba(c.r, c.g, c.b, u8(255 * k))
		alive << p
	}
	g.popups = alive
}

// ---------- Screen construction ----------

fn (mut g GameController) build_ui() {
	white := core.white
	yellow := rgba(255, 205, 60, 255)
	orange := rgba(245, 145, 40, 255)
	green := rgba(70, 190, 95, 255)
	blue := rgba(55, 140, 230, 255)
	red := rgba(230, 80, 80, 255)
	dark := rgba(18, 42, 84, 225)
	panel_c := rgba(22, 52, 102, 235)

	// Boot splash
	mut boot := g.ui_group('boot')
	g.add_panel(mut boot, 360, 640, 2600, 2600, rgba(30, 90, 160, 255), 0)
	g.add_label(mut boot, '', 'HAMSTER TUYẾT', 360, 470, 76, white, 'center')
	g.add_label(mut boot, '', 'Snow Hamster - Velo Engine', 360, 545, 34, rgba(200, 230, 255, 255), 'center')
	g.add_bar(mut boot, 'boot_bar', 360, 660, 520, 42, yellow)
	g.add_label(mut boot, 'boot_pct', 'Đang tải... 0%', 360, 730, 36, white, 'center')

	// Home / menu
	mut home := g.ui_group('home')
	g.add_label(mut home, '', 'HAMSTER', 360, 150, 92, white, 'center')
	g.add_label(mut home, '', 'TUYẾT', 360, 238, 92, yellow, 'center')
	g.add_label(mut home, 'home_world', 'Vùng 1 - Bản Sương', 360, 320, 36, white, 'center')
	g.add_label(mut home, 'home_best', 'Kỷ lục: 0m', 360, 372, 36, rgba(255, 240, 190, 255), 'center')
	g.add_btn(mut home, 'play', '▶  CHƠI', 360, 1010, 420, 130, green, 58)
	g.add_btn(mut home, 'go_shop', 'Nâng cấp', 150, 1150, 250, 92, orange, 36)
	g.add_btn(mut home, 'go_skins', 'Skin', 395, 1150, 200, 92, blue, 36)
	g.add_btn(mut home, 'go_worlds', 'World', 595, 1150, 190, 92, rgba(140, 90, 220, 255), 36)
	g.add_btn(mut home, 'go_quests', 'Nhiệm vụ', 150, 70, 250, 84, rgba(230, 120, 60, 255), 34)
	g.add_btn(mut home, 'go_settings', '⚙', 650, 185, 100, 84, dark, 44)
	g.add_label(mut home, '', 'Kéo bóng xuống ná - thả để phóng!', 360, 920, 32, white, 'center')

	// In-run HUD (sling + rolling)
	mut hud := g.ui_group('hud')
	g.add_label(mut hud, 'hud_dist', '0m', 360, 84, 72, white, 'center')
	g.add_label(mut hud, 'hud_world', 'Vùng 1 - Bản Sương · Đích 60m', 360, 142, 30, white, 'center')
	g.add_bar(mut hud, 'hud_progress', 360, 192, 560, 30, yellow)
	g.add_bar(mut hud, 'hud_boost', 360, 232, 560, 20, orange)
	g.add_label(mut hud, 'hud_power', '', 360, 300, 54, yellow, 'center')
	g.add_bar(mut hud, 'hud_power_bar', 360, 352, 520, 40, red)
	g.add_label(mut hud, 'hud_combo', '', 360, 430, 52, rgba(255, 160, 40, 255), 'center')
	g.add_label(mut hud, 'hud_speed', '0 km/h', 360, 1215, 44, white, 'center')
	g.add_label(mut hud, 'hud_hint', 'Kéo bóng xuống để bắn!', 360, 1120, 44, white, 'center')
	g.add_btn(mut hud, 'pause', '❚❚', 70, 80, 96, 84, dark, 36)
	g.add_btn(mut hud, 'sound', '♪', 70, 300, 96, 84, dark, 38)

	// Coin pill, always on top (home + run)
	mut top := g.ui_group('top')
	g.add_panel(mut top, 588, 72, 230, 84, rgba(255, 180, 40, 255), 42)
	g.add_label(mut top, 'coins', 'Xu 0', 588, 72, 44, rgba(90, 50, 0, 255), 'center')

	// Coin Rush
	mut rush := g.ui_group('rush')
	g.add_panel(mut rush, 360, 640, 2600, 2600, rgba(10, 25, 60, 120), 0)
	g.add_label(mut rush, '', 'CHỐT XU!', 360, 380, 72, yellow, 'center')
	g.add_label(mut rush, 'rush_coins', 'Xu: 0', 360, 470, 48, white, 'center')
	g.add_bar(mut rush, 'rush_bar', 360, 590, 560, 64, green)
	g.add_label(mut rush, 'rush_mult', 'x1.0', 360, 700, 84, white, 'center')
	g.add_btn(mut rush, 'stop', 'CHỐT', 360, 880, 420, 140, red, 64)
	g.add_label(mut rush, '', 'Bấm CHỐT (hoặc Space) để chốt hệ số nhân', 360, 1010, 30, white, 'center')

	// Result
	mut res := g.ui_group('result')
	g.add_panel(mut res, 360, 620, 620, 760, panel_c, 48)
	g.add_label(mut res, 'res_title', 'CHỐT ĐẸP!', 360, 330, 60, yellow, 'center')
	g.add_label(mut res, 'res_dist', '31m', 360, 440, 84, white, 'center')
	g.add_label(mut res, 'res_best', 'Kỷ lục: 31m', 360, 530, 40, rgba(255, 240, 190, 255), 'center')
	g.add_label(mut res, 'res_stats', '2 vật bị phá · combo x2', 360, 605, 38, white, 'center')
	g.add_label(mut res, 'res_coins', '+26 xu', 360, 685, 56, yellow, 'center')
	g.add_btn(mut res, 'again', 'BẮN TIẾP', 360, 800, 460, 110, green, 44)
	g.add_btn(mut res, 'res_home', 'Trang chủ', 360, 930, 340, 92, blue, 38)

	// Shop / upgrades
	mut shop := g.ui_group('shop')
	g.add_panel(mut shop, 360, 670, 680, 1060, panel_c, 44)
	g.add_label(mut shop, '', 'NÂNG CẤP', 360, 150, 60, yellow, 'center')
	for i in 0 .. 8 {
		y := f32(248 + i * 104)
		g.add_label(mut shop, 'up_name${i}', '', 60, y - 20, 31, white, 'left')
		g.add_label(mut shop, 'up_lvl${i}', '', 428, y - 20, 24, yellow, 'right')
		g.add_label(mut shop, 'up_desc${i}', '', 60, y + 20, 27, rgba(190, 220, 255, 255), 'left')
		g.add_btn(mut shop, 'buy${i}', '', 560, y, 230, 84, orange, 31)
	}
	g.add_btn(mut shop, 'shop_back', '← Quay lại', 140, 1125, 210, 92, blue, 32)
	g.add_btn(mut shop, 'page', 'Trang 1/2', 360, 1125, 210, 92, rgba(60, 160, 120, 255), 32)
	g.add_btn(mut shop, 'mode', 'Mua x1', 580, 1125, 210, 92, rgba(140, 90, 220, 255), 32)

	// Skins
	mut skins := g.ui_group('skins')
	g.add_panel(mut skins, 360, 670, 680, 1060, panel_c, 44)
	g.add_label(mut skins, '', 'SKIN BÓNG', 360, 150, 60, yellow, 'center')
	skin_names := ['Cổ điển', 'Hồng', 'Băng', 'Vàng', 'Tím', 'Bạc hà']
	for i in 0 .. 6 {
		x := f32(185 + (i % 2) * 350)
		y := f32(330 + (i / 2) * 230)
		g.add_btn(mut skins, 'skin${i}', skin_names[i], x, y, 300, 170, blue, 38)
	}
	g.add_btn(mut skins, 'skins_back', '← Quay lại', 360, 1120, 340, 96, blue, 38)

	// Worlds
	mut worlds := g.ui_group('worlds')
	g.add_panel(mut worlds, 360, 670, 680, 1060, panel_c, 44)
	g.add_label(mut worlds, '', 'CHỌN WORLD', 360, 150, 60, yellow, 'center')
	world_names := ['Vùng 1\nBản Sương', 'Vùng 2\nRừng Mận', 'Vùng 3\nĐêm Cực Quang']
	for i in 0 .. 3 {
		y := f32(360 + i * 250)
		g.add_btn(mut worlds, 'world${i}', world_names[i], 360, y, 560, 200, blue, 42)
	}
	g.add_btn(mut worlds, 'worlds_back', '← Quay lại', 360, 1120, 340, 96, blue, 38)

	// Quests / achievements
	mut quests := g.ui_group('quests')
	g.add_panel(mut quests, 360, 670, 680, 1060, panel_c, 44)
	g.add_label(mut quests, '', 'NHIỆM VỤ', 360, 150, 60, yellow, 'center')
	for i in 0 .. 4 {
		y := f32(320 + i * 185)
		g.add_label(mut quests, 'quest_text${i}', '', 80, y - 30, 36, white, 'left')
		g.add_label(mut quests, 'quest_prog${i}', '', 80, y + 28, 32, rgba(190, 220, 255, 255), 'left')
		g.add_btn(mut quests, 'claim${i}', 'Nhận', 560, y, 210, 96, green, 38)
	}
	g.add_btn(mut quests, 'quests_back', '← Quay lại', 360, 1120, 340, 96, blue, 38)

	// Settings
	mut settings := g.ui_group('settings')
	g.add_panel(mut settings, 360, 670, 680, 1060, panel_c, 44)
	g.add_label(mut settings, '', 'CÀI ĐẶT', 360, 150, 60, yellow, 'center')
	g.add_btn(mut settings, 'set_sound', 'Âm thanh: Bật', 360, 320, 520, 100, blue, 42)
	g.add_btn(mut settings, 'set_music', 'Nhạc nền: Bật', 360, 438, 520, 100, blue, 42)
	g.add_btn(mut settings, 'set_vibrate', 'Rung: Bật', 360, 556, 520, 100, blue, 42)
	g.add_btn(mut settings, 'set_quality', 'Chất lượng: Thấp', 360, 674, 520, 100, blue, 42)
	g.add_btn(mut settings, 'set_fx', 'Hiệu ứng: Bật', 360, 792, 520, 100, blue, 42)
	g.add_label(mut settings, '', 'Hamster Tuyết - bản Velo Engine\nKéo bóng xuống ná, thả để phóng.\nThấp: nhẹ cho máy yếu. Cao: bóng đổ thật.\nGiữ kéo để lái. Vuốt lên: nhảy. Chạm: tăng tốc.', 360, 940, 30, rgba(200, 225, 255, 255), 'center')
	g.add_btn(mut settings, 'settings_back', '← Quay lại', 360, 1120, 340, 96, blue, 38)

	// Pause overlay
	mut pause := g.ui_group('pause')
	g.add_panel(mut pause, 360, 640, 2600, 2600, rgba(8, 20, 48, 170), 0)
	g.add_label(mut pause, '', 'TẠM DỪNG', 360, 400, 68, white, 'center')
	g.add_btn(mut pause, 'resume', 'Tiếp tục', 360, 560, 440, 110, green, 46)
	g.add_btn(mut pause, 'restart', 'Chơi lại', 360, 720, 440, 110, orange, 46)
	g.add_btn(mut pause, 'pause_home', 'Trang chủ', 360, 880, 440, 110, blue, 46)

	g.ui_group('popups')
}
