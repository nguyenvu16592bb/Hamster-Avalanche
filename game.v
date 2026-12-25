module main

import math
import rand
import velo.assets
import velo.audio
import velo.core
import velo.model3d
import velo.render
import velo.render3d

// GameController — the whole game state machine as one Velo component:
// boot -> home -> sling -> roll -> coin rush -> result, plus shop/skins/worlds/quests/settings.
// The 3D village is spawned/recycled around the ball; UI panels are toggled per state.

const st_boot = 0
const st_home = 1
const st_sling = 2
const st_roll = 3
const st_rush = 4
const st_result = 5
const st_shop = 6
const st_skins = 7
const st_worlds = 8
const st_quests = 9
const st_settings = 10

const ent_snowman = 0
const ent_fence = 1
const ent_penguin = 2
const ent_coin = 3
const ent_rock = 4
const ent_gift = 5
const ent_deco = 6
const ent_ramp = 7
const ent_slick = 8
const ent_gold = 9 // lon vang chay truoc bong

struct Ent {
mut:
	node &core.Node = unsafe { nil }
	kind int
	x    f32
	z    f32
	r    f32
	hit  bool
	spin f32
	y    f32 // do cao (xu tren khong)
	vx   f32 // tu di chuyen ngang
	vz   f32
}

pub struct GameController {
	core.Component
pub mut:
	state      int = st_boot
	boot_t     f32
	time       f32
	// saved data (mirrored to scene.store)
	coins      int
	best       int
	ups        [16]int
	shop_page  int
	buy_mode   int // 0: x1, 1: x10, 2: toi da
	tiers      [4]int // bac nhiem vu, tang mai
	best_combo int
	music_on   bool = true
	music_now  string
	rolling    bool
	coin_run   int
	coin_time  f32
	mark_time  f32 = -9
	heading    f32 // goc bay sau khi ban (radian, + la sang trai man hinh)
	hop        f32 // do cao khi nhay
	hop_v      f32
	hop_wait   f32
	dash_n     int // so lan tang toc con lai
	dash_t     f32
	guard_n    int // so den che cho con lai
	guards     []&core.Node
	revived    bool
	ui_press   bool
	press_t    f32
	press_f    int
	press_pos  core.Vec2
	path_paid  int
	fever_t    f32 // cuong nhiet: combo cao, pha moi thu, xu nhan doi
	fever_at   int
	trail_pts  []core.Vec3
	trail_segs []&core.Node
	trail_off  int
	spark      &render3d.Particles3D = unsafe { nil }
	spark_node &core.Node = unsafe { nil }
	stretch_p  f32
	skin       int
	skins_own  int = 1
	world      int
	worlds_own int = 1
	quests_done int
	total_smash int
	total_coins int
	sound_on   bool = true
	vibrate_on bool = true
	quality    int // 1 high, 0 low (mac dinh Thap cho may yeu; save cu giu nguyen)
	fx_on      bool = true // hieu ung overlay/tuyet/glow, tat duoc trong Cai dat
	snow_node  &core.Node = unsafe { nil }
	snow_fx    &render3d.Particles3D = unsafe { nil }
	cull_t     f32
	// run state
	dist       f32
	ball_x     f32
	ball_z     f32
	ball_y     f32
	speed      f32
	lat_vel    f32
	combo      int
	combo_t    f32
	smashed    int
	run_coins  int
	power      f32
	aim        f32
	dragging   bool
	drag_start core.Vec2
	rush_t     f32
	rush_mult  f32 = 1
	paused     bool
	shake      f32
	// scene refs
	world_node &core.Node = unsafe { nil }
	camera     &core.Node = unsafe { nil }
	ball       &core.Node = unsafe { nil }
	sling      &core.Node = unsafe { nil }
	ground     &core.Node = unsafe { nil }
	track      &core.Node = unsafe { nil }
	aurora     &core.Node = unsafe { nil }
	dots       []&core.Node
	leg        int // so vach dich da qua trong luot nay
	leg_built  int // so vach dich da dung trong canh
	max_combo  int
	leg_shown  int = -1
	rec_built  bool
	rec_passed bool
	sling_t    f32 // thoi gian tu luc bong roi day, de day nay lai
	ui_root    &core.Node = unsafe { nil }
	ents       []Ent
	spawn_z    f32
	// ui refs
	groups      map[string]&core.Node
	labels      map[string]&render.Label
	label_nodes map[string]&core.Node
	btn_nodes   map[string]&core.Node
	bars        map[string]&render.ProgressBar
	bar_nodes   map[string]&core.Node
	frame_no    int
	state_frame int
	press_frame int
	btns        []Btn
	popups      []Popup
	sounds      map[string]&audio.AudioSource
	models      map[string]&model3d.Model
}

fn (mut g GameController) start() {
	g.load_save()
	g.world_node = g.scene().find('World') or { g.node }
	g.camera = g.scene().find('Camera') or { g.node }
	mut hud := g.scene().find('HUD') or { g.node }
	mut ui := core.Node.new('UI')
	hud.add_child(mut ui)
	g.ui_root = ui
	g.build_ui()
	g.build_sounds()
	g.build_track()
	g.rebuild_ball()
	g.sling = g.make_sling(mut g.world_node)
	for i in 0 .. 6 {
		g.dots << g.put(mut g.world_node, 'Dot', 'dot', core.vec3(0, 0.05, 0), 0, 1 - f32(i) * 0.1)
	}
	for i in 0 .. 34 {
		mut n := mesh(mut g.world_node, 'Trail', 'cube', core.vec3(0, 0, 0), core.vec3(1, 1, 1), core.vec3(0, 0, 0), rgba(255, 255, 255, 255))
		if mut r := n.get_component[render3d.MeshRenderer3D]() {
			r.unlit = true
			r.cast_shadow = false
		}
		n.active = false
		g.trail_segs << n
	}
	for _ in 0 .. 6 {
		mut gd := g.put(mut g.world_node, 'Guard', 'guard', core.vec3(0, 0, 0), 0, 1.3)
		if mut r := gd.get_component[render3d.MeshRenderer3D]() {
			r.emissive = rgba(140, 70, 10, 255)
			r.rim = 0.7
		}
		// glow gia: disc additive quanh den (1 draw/den, toi da 6)
		mut glow := mesh(mut gd, 'Glow', 'disc', core.vec3(0, 0, 0), core.vec3(0.85, 0.85, 0.85), core.vec3(90, 0, 0), rgba(255, 170, 60, 46))
		if mut r := glow.get_component[render3d.MeshRenderer3D]() {
			r.blend = 'additive'
			r.unlit = true
			r.cast_shadow = false
			r.double_sided = true
		}
		g.guards << gd
	}
	g.spark_node = group(mut g.world_node, 'Spark', core.vec3(0, 0, 0))
	g.spark = g.spark_node.add_component(&render3d.Particles3D{
		emitting:   false
		lifetime:   0.8
		speed:      1.6
		spread:     180
		gravity:    core.vec3(0, -1.5, 0)
		size_start: 0.26
		size_end:   0.04
		spin:       200
	})
	// tuyet roi (Particles3D preset snow, di theo bong trong update_camera)
	g.snow_node = group(mut g.world_node, 'SnowFx', core.vec3(0, 0, 0))
	g.snow_fx = g.snow_node.add_component(&render3d.Particles3D{
		preset:        'snow'
		rate:          14
		max_particles: 160
	})
	g.apply_fx()
	g.reset_run()
	g.set_state(st_boot)
}

fn (mut g GameController) load_save() {
	st := g.scene().store
	g.coins = st.get_int('hs_coins', 120)
	g.best = st.get_int('hs_best', 0)
	for i in 0 .. 16 {
		g.ups[i] = st.get_int('hs_up${i}', 0)
	}
	g.skin = st.get_int('hs_skin', 0)
	g.skins_own = st.get_int('hs_skins', 1)
	g.world = st.get_int('hs_world', 0)
	g.worlds_own = st.get_int('hs_worlds', 1)
	g.quests_done = st.get_int('hs_quests', 0)
	g.total_smash = st.get_int('hs_smash', 0)
	g.total_coins = st.get_int('hs_total_coins', 0)
	g.best_combo = st.get_int('hs_combo', if g.quests_done & 16 != 0 { 5 } else { 0 })
	for i in 0 .. 4 {
		// ban luu cu: nhiem vu da nhan tinh la bac 1
		g.tiers[i] = st.get_int('hs_tier${i}', if g.quests_done & (1 << i) != 0 { 1 } else { 0 })
	}
	g.music_on = st.get_bool('hs_music', true)
	g.sound_on = st.get_bool('hs_sound', true)
	g.vibrate_on = st.get_bool('hs_vibrate', true)
	g.quality = st.get_int('hs_quality', 0)
	g.fx_on = st.get_bool('hs_fx', true)
}

fn (mut g GameController) save() {
	mut st := g.scene().store
	st.set_int('hs_coins', g.coins)
	st.set_int('hs_best', g.best)
	for i in 0 .. 16 {
		st.set_int('hs_up${i}', g.ups[i])
	}
	st.set_int('hs_skin', g.skin)
	st.set_int('hs_skins', g.skins_own)
	st.set_int('hs_world', g.world)
	st.set_int('hs_worlds', g.worlds_own)
	st.set_int('hs_quests', g.quests_done)
	st.set_int('hs_smash', g.total_smash)
	st.set_int('hs_total_coins', g.total_coins)
	st.set_int('hs_combo', g.best_combo)
	for i in 0 .. 4 {
		st.set_int('hs_tier${i}', g.tiers[i])
	}
	st.set_bool('hs_music', g.music_on)
	st.set_bool('hs_sound', g.sound_on)
	st.set_bool('hs_vibrate', g.vibrate_on)
	st.set_int('hs_quality', g.quality)
	st.set_bool('hs_fx', g.fx_on)
	st.save() or {}
}

fn (mut g GameController) build_sounds() {
	ids := {
		'launch': 'hsv10001'
		'pow':    'hsv10002'
		'coin':   'hsv10003'
		'click':  'hsv10004'
		'win':    'hsv10005'
		'stop':   'hsv10006'
		'chieng':   'hsv10040'
		'keo_day':  'hsv10041'
		'bang':     'hsv10042'
		'nang_cap': 'hsv10043'
		'nhac_nha': 'hsv10030'
		'nhac_v1':  'hsv10031'
		'nhac_v2':  'hsv10032'
		'nhac_v3':  'hsv10033'
		'lan':      'hsv10044'
	}
	for name, id in ids {
		mut n := core.Node.new('Sfx_${name}')
		mut src := n.add_component(&audio.AudioSource{
			clip:          assets.ref[assets.AudioClip](id)
			play_on_start: false
			looping:       name.starts_with('nhac') || name == 'lan'
			bus:           if name.starts_with('nhac') { 'music' } else { 'sfx' }
			fade_out:      if name.starts_with('nhac') { f32(0.6) } else { f32(0) }
			volume:        if name.starts_with('nhac') { f32(0.42) } else { f32(0.9) }
		})
		g.node.add_child(mut n)
		g.sounds[name] = src
	}
}

fn (mut g GameController) sfx(name string) {
	if !g.sound_on {
		return
	}
	if mut s := g.sounds[name] {
		s.play()
	}
}

// buzz: haptic feedback hook (kind: 'pow' | 'combo' | 'launch' | 'stop'),
// restored from the v3 build (the GFX branch only kept the Rung toggle).
// Velo has no JS interop, so on web scripts/pack-1file.py replaces this
// method's body in the built JS with a navigator.vibrate call that honours
// vibrate_on (saved as hs_vibrate). No-op on non-web targets.
fn (mut g GameController) buzz(kind string) {
	if g.vibrate_on && kind == '' {
		return
	}
}

// coin_note: nhat xu lien tiep thi not cao dan
fn (mut g GameController) coin_note() {
	g.coin_run = if g.time - g.coin_time < 0.7 { g.coin_run + 1 } else { 0 }
	g.coin_time = g.time
	if mut s := g.sounds['coin'] {
		s.pitch = [f32(1), 1.122, 1.26, 1.498, 1.682, 2][math.min(g.coin_run, 5)]
	}
	g.sfx('coin')
}

// update_audio: chon nhac theo man hinh/vung, tieng lan theo toc do.
fn (mut g GameController) update_audio() {
	mut want := ''
	if g.music_on && g.state != st_boot {
		want = if g.state in [st_sling, st_roll, st_rush] { 'nhac_v${g.world + 1}' } else { 'nhac_nha' }
	}
	if want != g.music_now {
		if mut old := g.sounds[g.music_now] {
			old.stop()
		}
		g.music_now = want
		if mut s := g.sounds[want] {
			s.play()
		}
	}
	if mut s := g.sounds[want] {
		s.volume = if g.paused { f32(0.14) } else { f32(0.42) }
	}
	if mut r := g.sounds['lan'] {
		on := g.sound_on && g.state == st_roll && !g.paused
		if on && !g.rolling {
			r.volume = 0
			r.play()
		} else if !on && g.rolling {
			r.stop()
		}
		g.rolling = on
		r.volume = math.min(g.speed / 60, f32(0.5))
		r.pitch = 0.7 + math.min(g.speed / 40, f32(1.1))
	}
	// keo day: moi nac 20% luc keu mot tieng
	if g.state == st_sling {
		if g.power > g.stretch_p + 0.2 {
			g.stretch_p = g.power
			if mut k := g.sounds['keo_day'] {
				k.pitch = 0.8 + g.power * 0.6
			}
			g.sfx('keo_day')
		} else if g.power < g.stretch_p - 0.2 {
			g.stretch_p = g.power
		}
	} else {
		g.stretch_p = 0
	}
}

// ---------- Track / world building ----------

fn (mut g GameController) build_track() {
	p := palette(g.world)
	if g.ground != unsafe { nil } {
		g.ground.destroy()
	}
	if g.track != unsafe { nil } {
		g.track.destroy()
	}
	mut ground := core.Node.new('Ground')
	ground.add_component(&render3d.Transform3D{
		position: core.vec3(0, -0.06, 0)
		scale:    core.vec3(160, 1, 500)
	})
	ground.add_component(&render3d.MeshRenderer3D{
		mesh:      'grid'
		grid_cells: if g.quality == 1 { 36 } else { 24 }
		color:     p.ground
		pattern:   'noise'
	})
	g.world_node.add_child(mut ground)
	g.ground = ground
	mut track := core.Node.new('Track')
	track.add_component(&render3d.Transform3D{
		position: core.vec3(0, -0.02, 0)
		scale:    core.vec3(13, 1, 500)
	})
	track.add_component(&render3d.MeshRenderer3D{
		mesh:      'grid'
		grid_cells: 4 // track khong pattern: grid day chi ton tri (60x60x2=7200 -> 32)
		color:     p.track
	})
	g.world_node.add_child(mut track)
	g.track = track
	// environment follows the world palette
	root := g.scene().root
	if mut env := root.get_component[render3d.Environment3D]() {
		env.sky = p.fog
		env.fog_color = p.fog
		env.ground = p.ground
		env.ambient = p.ambient
		// suong mu xa: tier Thap dam hon de che pop-in khi culling gan hon
		env.fog_density = if g.quality == 1 { f32(0.0062) } else { f32(0.0085) }
	}
	if n := g.scene().find('Sky') {
		if mut sky := n.get_component[render3d.Skybox3D]() {
			sky.top = p.top
			sky.horizon = p.fog
			sky.bottom = p.fog
			sky.cloud_color = if g.world == 2 { core.rgba(70, 90, 160, 255) } else { core.rgba(255, 246, 240, 255) }
		}
	}
	if n := g.scene().find('Sun') {
		if mut sun := n.get_component[render3d.DirectionalLight3D]() {
			sun.intensity = p.sun
			// shadow map 2048 moi frame rat nang tren may yeu: Thap tat (dung blob shadow),
			// Cao 1024/38m thay 2048/45m
			sun.shadows = g.quality == 1
			sun.shadow_resolution = 1024
			sun.shadow_distance = 38
		}
	}
	// dai cuc quang cua vung dem: nut rieng di theo bong
	if g.aurora != unsafe { nil } {
		g.aurora.destroy()
		g.aurora = unsafe { nil }
	}
	if g.world == 2 {
		g.aurora = group(mut g.world_node, 'AuroraRoot', core.vec3(0, 0, 0))
		for i in 0 .. 2 {
			for row in 0 .. 4 {
				mut rib := g.put(mut g.aurora, 'Rem', 'aurora_${row}', core.vec3(f32(i) * 24 - 12, 24 + f32(i) * 13, 120 + f32(i) * 14), f32(i) * 14 - 7, 1)
				if mut r := rib.get_component[render3d.MeshRenderer3D]() {
					al := u8([90, 62, 36, 15][row])
					r.color = if i == 0 { core.rgba(90, 255, 180, al) } else { core.rgba(150, 130, 255, al) }
					r.blend = 'additive'
					r.unlit = true
					r.cast_shadow = false
				}
			}
		}
	}
}

fn (mut g GameController) clear_ents() {
	for mut e in g.ents {
		e.node.destroy()
	}
	g.ents = []Ent{}
	g.spawn_z = -14
}

// finish_at: vi tri vach dich thu n (60, 140, 240, 360, 500... m), moi chang dai hon chang truoc.
fn finish_at(n int) int {
	return if n <= 0 { 0 } else { 60 * n + 10 * n * (n - 1) }
}

fn (mut g GameController) spawn_marks() {
	for f32(finish_at(g.leg_built + 1)) < g.ball_z + g.view_ahead() {
		g.leg_built++
		z := f32(finish_at(g.leg_built))
		n := g.put(mut g.world_node, 'Finish', 'finish', core.vec3(0, 0, z), 0, 1)
		g.ents << Ent{ node: n, kind: ent_deco, x: 0, z: z, r: 0 }
	}
	if !g.rec_built && g.best > 12 && f32(g.best) < g.ball_z + g.view_ahead() {
		g.rec_built = true
		n := g.put(mut g.world_node, 'Record', 'record', core.vec3(0, 0, f32(g.best)), 0, 1)
		g.ents << Ent{ node: n, kind: ent_deco, x: 0, z: f32(g.best), r: 0 }
	}
}

// near_mark: khong dat vat can sat vach dich
fn (g &GameController) near_mark(z f32) bool {
	for n in 1 .. g.leg_built + 1 {
		if math.abs(f32(finish_at(n)) - z) < 4 {
			return true
		}
	}
	return false
}

fn (mut g GameController) cross_marks() {
	if g.dist >= f32(finish_at(g.leg + 1)) {
		g.leg++
		if g.leg % 2 == 0 {
			g.dash_n++ // cu hai vach dich hoi mot lan tang toc
		}
		bonus := int(f32(30 + g.leg * 20) * (1 + 0.25 * f32(g.ups[6])))
		g.run_coins += bonus
		g.speed += 4.5 / (1 + f32(g.leg) * 0.25)
		g.shake = 0.25
		g.sfx('chieng')
		g.clear_popups()
		g.mark_time = g.time
		g.popup('VỀ ĐÍCH ${finish_at(g.leg)}m!  +${bonus} xu', rgba(255, 220, 80, 255), 54)
		for sx in [f32(-5), f32(5)] {
			g.burst(core.vec3(sx, 2.4, g.ball_z + 3), rgba(255, 210, 80, 255))
		}
	}
	if g.best > 12 && !g.rec_passed && int(g.dist) > g.best {
		g.rec_passed = true
		g.sfx('win')
		g.popup('KỶ LỤC MỚI!', rgba(255, 160, 70, 255), 60)
	}
}

fn (mut g GameController) spawn_ahead() {
	g.spawn_marks()
	for g.spawn_z < g.ball_z + g.view_ahead() {
		z := g.spawn_z
		g.spawn_z += 6
		// side decoration: houses, trees, fences, mountains, cable cars
		for side in [f32(-1), f32(1)] {
			roll := rand.f32()
			x := side * (10.5 + rand.f32() * 4)
			if roll < 0.34 {
				h := g.make_house(mut g.world_node, x, z + rand.f32() * 3, 0.9 + rand.f32() * 0.5)
				g.ents << Ent{ node: h, kind: ent_deco, x: x, z: z, r: 0 }
			} else if roll < 0.78 {
				t := g.make_tree(mut g.world_node, x, z + rand.f32() * 4, 0.9 + rand.f32() * 0.9)
				g.ents << Ent{ node: t, kind: ent_deco, x: x, z: z, r: 0 }
			} else {
				f := g.make_prop(mut g.world_node, 'fence', side * 7.6, z + 2, 90, 1.25)
				g.ents << Ent{ node: f, kind: ent_deco, x: side * 7.6, z: z, r: 0 }
			}
			if rand.f32() < 0.3 {
				t2 := g.make_tree(mut g.world_node, side * (17 + rand.f32() * 8), z + rand.f32() * 5, 1.3 + rand.f32())
				g.ents << Ent{ node: t2, kind: ent_deco, x: side * 20, z: z, r: 0 }
			}
		}
		idx := int((z + 14) / 6 + 0.5)
		if idx % 4 == 0 {
			m := g.make_mountain(mut g.world_node, if idx % 8 == 0 { f32(-44) } else { f32(44) }, z + 26, 1 + rand.f32() * 0.7)
			g.ents << Ent{ node: m, kind: ent_deco, x: 38, z: z + 26, r: 0 }
		}
		if idx % 9 == 5 {
			c := g.make_banner(mut g.world_node, z + 10)
			g.ents << Ent{ node: c, kind: ent_deco, x: 0, z: z + 10, r: 0 }
		}
		if z < 8 || g.near_mark(z) {
			continue // keep the sling area clear
		}
		// gameplay objects on the track
		hard := math.min(z / 900, f32(1)) // cang xa cang dong va cang nhanh
		roll := rand.f32()
		x := rand.f32() * 9 - 4.5
		if roll < 0.30 {
			n := g.make_prop(mut g.world_node, 'straw', x, z, rand.f32() * 40 - 20, 1)
			g.ents << Ent{ node: n, kind: ent_snowman, x: x, z: z, r: 0.85 }
		} else if roll < 0.48 {
			n := g.make_prop(mut g.world_node, 'fence', x, z, 0, 1)
			g.ents << Ent{ node: n, kind: ent_fence, x: x, z: z, r: 1.25 }
		} else if roll < 0.60 {
			n := g.make_prop(mut g.world_node, 'pig', x, z, rand.f32() * 90 - 45, 1.1)
			g.ents << Ent{ node: n, kind: ent_penguin, x: x, z: z, r: 0.7, vx: if rand.f32() < 0.35 + hard * 0.5 { (1.2 + hard * 2.2) * if rand.f32() < 0.5 { f32(1) } else { f32(-1) } } else { f32(0) } }
		} else if roll < 0.70 {
			n := g.make_prop(mut g.world_node, 'ice', x, z, rand.f32() * 90, 0.9 + rand.f32() * 0.4)
			g.ents << Ent{ node: n, kind: ent_rock, x: x, z: z, r: 1.0, vx: if rand.f32() < hard * 0.5 { f32(1.4) } else { f32(0) } }
		} else if roll < 0.79 {
			n := g.make_prop(mut g.world_node, 'ramp', x * 0.8, z, 0, 1)
			g.ents << Ent{ node: n, kind: ent_ramp, x: x * 0.8, z: z, r: 0.9 }
			// vong cung xu tren khong, chi an duoc khi bay
			for i in 0 .. 7 {
				f := f32(i) / 6
				cz := z + 4 + f * 13
				cy := 1.3 + 2.2 * f32(math.sin(f * math.pi))
				c := g.make_coin(mut g.world_node, x * 0.8, cz)
				g.ents << Ent{ node: c, kind: ent_coin, x: x * 0.8, z: cz, r: 0.65, y: cy }
			}
		} else if roll < 0.83 + soft(g.ups[15], 0.15, 20) {
			n := g.make_prop(mut g.world_node, 'basket', x, z, 0, 1)
			g.ents << Ent{ node: n, kind: ent_gift, x: x, z: z, r: 0.8 }
		}
		if rand.f32() < 0.1 {
			sx := rand.f32() * 8 - 4
			n := g.make_prop(mut g.world_node, 'slick', sx, z + 3, 0, 1)
			g.ents << Ent{ node: n, kind: ent_slick, x: sx, z: z + 3, r: 1.3 }
		}
		if z > 40 && rand.f32() < 0.025 + soft(g.ups[15], 0.04, 20) {
			mut n := g.make_prop(mut g.world_node, 'pig', -x, z, 180, 1.25)
			if mut mr := n.get_component[render3d.MeshRenderer3D]() {
				mr.emissive = rgba(190, 130, 10, 255)
			}
			g.ents << Ent{ node: n, kind: ent_gold, x: -x, z: z, r: 0.9 }
		}
		if hard > 0.35 && rand.f32() < hard * 0.4 {
			hx := rand.f32() * 9 - 4.5
			n := g.make_prop(mut g.world_node, 'straw', hx, z + 3, 0, 1)
			g.ents << Ent{ node: n, kind: ent_snowman, x: hx, z: z + 3, r: 0.85 }
		}
		// a short line of coins to steer through
		if rand.f32() < 0.62 + soft(g.ups[15], 0.36, 20) {
			cx := rand.f32() * 8 - 4
			for i in 0 .. 4 {
				cz := z + f32(i) * 1.7
				n := g.make_coin(mut g.world_node, cx, cz)
				g.ents << Ent{ node: n, kind: ent_coin, x: cx, z: cz, r: 0.65 }
			}
		}
	}
	// recycle behind the ball
	mut alive := []Ent{}
	for mut e in g.ents {
		if e.z < g.ball_z - if g.quality == 1 { f32(30) } else { f32(18) } {
			e.node.destroy()
		} else {
			alive << e
		}
	}
	g.ents = alive
}

fn (mut g GameController) rebuild_ball() {
	if g.ball != unsafe { nil } {
		g.ball.destroy()
	}
	g.ball = g.make_ball(mut g.world_node, g.skin)
}

fn (mut g GameController) reset_run() {
	g.dist = 0
	g.ball_x = 0
	g.ball_z = 0
	g.speed = 0
	g.lat_vel = 0
	g.combo = 0
	g.combo_t = 0
	g.max_combo = 0
	g.leg = 0
	g.leg_built = 0
	g.rec_built = false
	g.rec_passed = false
	g.sling_t = 0
	g.heading = 0
	g.hop = 0
	g.hop_v = 0
	g.hop_wait = 0
	g.dash_t = 0
	g.dash_n = 1 + g.ups[11] / 10
	g.guard_n = if g.ups[13] > 0 { 1 + g.ups[13] / 10 } else { 0 }
	g.revived = false
	g.path_paid = 0
	g.fever_t = 0
	g.fever_at = 0
	g.trail_pts = []core.Vec3{}
	g.smashed = 0
	g.run_coins = 0
	g.power = 0
	g.aim = 0
	g.dragging = false
	g.paused = false
	g.clear_ents()
	g.spawn_ahead()
	g.place_ball()
}

fn (mut g GameController) ball_radius() f32 {
	mut r := f32(0.52) + soft(g.ups[1], 0.5, 15) + math.min(g.dist * 0.0016, f32(0.5))
	if r > 1.4 {
		r = 1.4
	}
	return r
}

fn (mut g GameController) place_ball() {
	r := g.ball_radius()
	g.ball_y = r + g.hop
	mut t := tr(mut g.ball)
	t.position = core.vec3(g.ball_x, g.ball_y, g.ball_z)
	s := r / 0.52
	t.scale = core.vec3(s, s, s)
	// snow shell grows with distance
	if mut shell := g.ball.find('SnowShell') {
		k := math.min(g.dist / 170, f32(1)) * 0.98
		tr(mut shell).scale = core.vec3(k, k, k)
	}
	g.place_bands()
}

// place_bands: day bam theo bong toi khi bong bay qua hai tru, roi nay lai va dung.
fn (mut g GameController) place_bands() {
	if g.sling == unsafe { nil } {
		return
	}
	resting := g.state == st_home || g.state == st_sling || g.state == st_boot
	g.sling.active = resting || (g.state == st_roll && g.ball_z < 24)
	mut p := core.vec3(g.ball_x, g.ball_y + 0.25, g.ball_z)
	if !resting && g.ball_z > 2.2 {
		p = core.vec3(0, 1.5, 2.2 + f32(math.sin(g.sling_t * 26) * math.exp(-g.sling_t * 4)) * 1.3)
	}
	if mut bl := g.sling.find('BandL') {
		stretch_band(mut bl, core.vec3(-2.6, 1.55, 2.2), p)
	}
	if mut br := g.sling.find('BandR') {
		stretch_band(mut br, core.vec3(2.6, 1.55, 2.2), p)
	}
}

// place_dots: hang cham chi huong va luc phong
fn (mut g GameController) place_dots() {
	show := g.state == st_sling && g.power > 0.12
	for i, mut d in g.dots {
		d.active = show
		if show {
			f := f32(i + 1) * (0.7 + g.power * 1.1)
			tr(mut d).position = core.vec3(g.ball_x + f32(math.sin(aim_angle(g.aim))) * (f + 1), 0.05, g.ball_z + (f + 1) * f32(math.cos(aim_angle(g.aim))))
		}
	}
}

// ---------- State / screens ----------

fn world_name(w int) string {
	return match w {
		1 { 'Vùng 2 - Rừng Mận' }
		2 { 'Vùng 3 - Đêm Cực Quang' }
		else { 'Vùng 1 - Bản Sương' }
	}
}

fn (mut g GameController) set_state(s int) {
	g.state = s
	g.state_frame = g.frame_no // a tap that opened this screen must not click its buttons on release
	g.show_group('boot', s == st_boot)
	g.show_group('home', s == st_home)
	g.show_group('hud', s == st_sling || s == st_roll)
	g.show_group('rush', s == st_rush)
	g.show_group('result', s == st_result)
	g.show_group('shop', s == st_shop)
	g.show_group('skins', s == st_skins)
	g.show_group('worlds', s == st_worlds)
	g.show_group('quests', s == st_quests)
	g.show_group('settings', s == st_settings)
	g.show_group('top', s != st_boot)
	g.show_group('pause', g.paused)
	g.refresh_labels()
	g.place_ball()
	g.place_dots()
}

const max_level = 50

const up_names = ['Lực ná', 'Bóng to', 'Nam châm xu', 'Thưởng combo', 'Lăn xa', 'Vỏ cứng', 'Thưởng đích', 'Đồng quý',
	'Đuôi sáng', 'Tay lái', 'Giữ combo', 'Tăng tốc', 'Nhảy cao', 'Đèn che chở', 'Hồi sức', 'May mắn']
const trail_names = ['Vệt tuyết', 'Thổ cẩm', 'Hoa mận', 'Đom đóm', 'Cực quang']

fn jump_height(l int) f32 {
	v := 7.2 + soft(l, 4, 20)
	return v * v / 38
}

fn upgrade_cost(lvl int) int {
	return 40 + lvl * 30 + lvl * lvl * 5
}

// soft: tac dung tang deu luc dau, cham dan ve sau, tien toi top.
fn soft(lvl int, top f32, half f32) f32 {
	return top * f32(lvl) / (f32(lvl) + half)
}

// plan_buy: so cap mua duoc va tong gia theo che do mua hien tai.
fn (g &GameController) plan_buy(i int) (int, int) {
	want := [1, 10, max_level][g.buy_mode]
	mut n, mut sum := 0, 0
	for n < want && g.ups[i] + n < max_level {
		c := upgrade_cost(g.ups[i] + n)
		if n > 0 && sum + c > g.coins {
			break
		}
		sum += c
		n++
	}
	return n, sum
}

// up_effect: dong mo ta tac dung hien tai trong cua hang.
fn (g &GameController) up_effect(i int) string {
	l := g.ups[i]
	return match i {
		0 { 'Tốc độ +${int(soft(l, 2, 20) * 100)}%' }
		1 { 'Bóng to +${int(soft(l, 0.5, 15) * 190)}%' }
		2 { 'Tầm hút ${1.1 + soft(l, 5, 14):.1f}m' }
		3 { 'Combo +${l * 8}%' }
		4 { 'Ma sát -${int((1 - 1 / (1 + 0.04 * f32(l))) * 100)}%' }
		5 { 'Va chạm nhẹ -${int((1 - 1 / (1 + 0.07 * f32(l))) * 100)}%' }
		6 { 'Thưởng vạch +${l * 25}%' }
		7 { 'Mỗi đồng ${2 + l / 2} xu' }
		8 { if l == 0 { 'Mỗi 10m +0 xu' } else { 'Mỗi 10m +${1 + l / 3} xu' } }
		9 { 'Lái nhạy +${int(soft(l, 1.2, 20) * 100)}%' }
		10 { 'Giữ combo ${2.6 + f32(l) * 0.08:.1f}s' }
		11 { '${1 + l / 10} lần, +${int((6 + soft(l, 8, 20)) * 3.6)} km/h' }
		12 { 'Cao ${jump_height(l):.1f}m' }
		13 { if l == 0 { 'Chưa có đèn' } else { 'Che ${1 + l / 10} cú đâm băng' } }
		14 { if l == 0 { 'Chưa mở' } else { 'Lăn tiếp ${int((7 + soft(l, 16, 20)) * 3.6)} km/h' } }
		else { 'Gùi và xu +${int(soft(l, 0.36, 20) * 160)}%' }
	}
}

fn skin_cost(i int) int {
	return [0, 100, 180, 350, 500, 700][i]
}

fn world_cost(i int) int {
	return [0, 300, 800][i]
}

fn (mut g GameController) refresh_labels() {
	g.set_label('coins', 'Xu ${g.coins}')
	g.set_label('home_world', world_name(g.world))
	g.set_label('home_best', 'Kỷ lục: ${g.best}m')
	g.set_label('hud_world', '${world_name(g.world)} · Đích ${finish_at(g.leg + 1)}m')
	g.leg_shown = g.leg
	for i in 0 .. 8 {
		u := g.shop_page * 8 + i
		n, price := g.plan_buy(u)
		g.set_label('up_name${i}', if u == 8 { 'Đuôi: ${trail_names[math.min(g.ups[8] / 10, 4)]}' } else { up_names[u] })
		g.set_label('up_lvl${i}', 'Cấp ${g.ups[u]}/${max_level}')
		g.set_label('up_desc${i}', g.up_effect(u))
		g.set_btn_text('buy${i}', if n == 0 { 'TỐI ĐA' } else if n > 1 { '+${n}: ${price}' } else { 'Xu ${price}' })
		g.set_btn_color('buy${i}', if n > 0 && g.coins >= price { rgba(245, 145, 40, 255) } else { rgba(120, 125, 140, 255) })
	}
	g.set_btn_text('page', 'Trang ${g.shop_page + 1}/2')
	g.set_btn_text('mode', ['Mua x1', 'Mua x10', 'Mua tối đa'][g.buy_mode])
	g.set_btn_text('set_music', if g.music_on { 'Nhạc nền: Bật' } else { 'Nhạc nền: Tắt' })
	skin_names := ['Cổ điển', 'Hồng', 'Băng', 'Vàng', 'Tím', 'Bạc hà']
	for i in 0 .. 6 {
		owned := g.skins_own & (1 << i) != 0
		label := if g.skin == i {
			'${skin_names[i]}\n✓ Đang dùng'
		} else if owned {
			'${skin_names[i]}\nChọn'
		} else {
			'${skin_names[i]}\nXu ${skin_cost(i)}'
		}
		g.set_btn_text('skin${i}', label)
		c := skin_colors()[i]
		g.set_btn_color('skin${i}', if g.skin == i { rgba(70, 190, 95, 255) } else { core.rgba(c.r, c.g, c.b, 255) })
	}
	world_names := ['Vùng 1\nBản Sương', 'Vùng 2\nRừng Mận', 'Vùng 3\nĐêm Cực Quang']
	for i in 0 .. 3 {
		owned := g.worlds_own & (1 << i) != 0
		label := if g.world == i {
			'${world_names[i]}\n✓ Đang chơi'
		} else if owned {
			'${world_names[i]}\nChọn'
		} else {
			'${world_names[i]}\nXu ${world_cost(i)}'
		}
		g.set_btn_text('world${i}', label)
		g.set_btn_color('world${i}', if g.world == i { rgba(70, 190, 95, 255) } else if owned { rgba(55, 140, 230, 255) } else { rgba(120, 125, 140, 255) })
	}
	quests := g.quest_data()
	for i in 0 .. 4 {
		q := quests[i]
		g.set_label('quest_text${i}', q[0])
		g.set_label('quest_prog${i}', q[1])
		done := g.quest_done(i)
		g.set_btn_text('claim${i}', if done { 'Nhận Xu' } else { 'Chưa xong' })
		g.set_btn_color('claim${i}', if done { rgba(70, 190, 95, 255) } else { rgba(120, 125, 140, 255) })
	}
	g.set_btn_text('set_sound', if g.sound_on { 'Âm thanh: Bật' } else { 'Âm thanh: Tắt' })
	g.set_btn_text('set_vibrate', if g.vibrate_on { 'Rung: Bật' } else { 'Rung: Tắt' })
	g.set_btn_text('set_quality', if g.quality == 1 { 'Chất lượng: Cao' } else { 'Chất lượng: Thấp' })
	g.set_btn_text('set_fx', if g.fx_on { 'Hiệu ứng: Bật' } else { 'Hiệu ứng: Tắt' })
	g.set_btn_text('sound', if g.sound_on { '♪' } else { '✕' })
}

// Nhiệm vụ co vo han bac: nhan thuong xong thi len muc tieu cao hon.
fn (g &GameController) quest_target(i int) int {
	t := g.tiers[i]
	return match i {
		0 { 10 * (t + 1) * (t + 2) / 2 }
		1 { 100 + 80 * t }
		2 { 500 * (t + 1) * (t + 2) / 2 }
		else { 5 + 2 * t }
	}
}

fn (g &GameController) quest_value(i int) int {
	return [g.total_smash, g.best, g.total_coins, g.best_combo][i]
}

fn (g &GameController) quest_reward(i int) int {
	return [100, 150, 200, 250][i] * (g.tiers[i] + 1)
}

fn (g &GameController) quest_data() [][]string {
	names := ['Phá vật cản', 'Đi xa 1 lượt', 'Kiếm tổng xu', 'Đạt combo']
	mut out := [][]string{}
	for i in 0 .. 4 {
		out << ['${names[i]} - bậc ${g.tiers[i] + 1}', '${g.quest_value(i)}/${g.quest_target(i)} · thưởng ${g.quest_reward(i)} xu']
	}
	return out
}

fn (g &GameController) quest_done(i int) bool {
	return g.quest_value(i) >= g.quest_target(i)
}

// ---------- Buttons ----------

fn (mut g GameController) handle_buttons() {
	for b in g.btns {
		mut btn := b.node.get_component[render.Button]() or { continue }
		if !btn.clicked {
			continue
		}
		btn.clicked = false // consume: a stale click must never fire on a later screen
		if !b.node.is_active_in_hierarchy() || g.press_frame <= g.state_frame {
			continue
		}
		g.on_button(b.id)
	}
}

fn (mut g GameController) on_button(id string) {
	g.sfx('click')
	match id {
		'play' {
			g.reset_run()
			g.set_state(st_sling)
		}
		'go_shop' { g.set_state(st_shop) }
		'go_skins' { g.set_state(st_skins) }
		'go_worlds' { g.set_state(st_worlds) }
		'go_quests' { g.set_state(st_quests) }
		'go_settings' { g.set_state(st_settings) }
		'shop_back', 'skins_back', 'worlds_back', 'quests_back', 'settings_back', 'res_home' {
			g.reset_run()
			g.set_state(st_home)
		}
		'again' {
			g.reset_run()
			g.set_state(st_sling)
		}
		'pause' {
			if g.state == st_roll || g.state == st_sling {
				g.paused = true
				g.show_group('pause', true)
			}
		}
		'resume' {
			g.paused = false
			g.show_group('pause', false)
		}
		'restart' {
			g.paused = false
			g.reset_run()
			g.set_state(st_sling)
		}
		'pause_home' {
			g.paused = false
			g.reset_run()
			g.set_state(st_home)
		}
		'sound' {
			g.sound_on = !g.sound_on
			g.save()
			g.refresh_labels()
		}
		'stop' {
			if g.state == st_rush {
				g.finish_rush()
			}
		}
		'set_sound' {
			g.sound_on = !g.sound_on
			g.save()
			g.refresh_labels()
		}
		'page' {
			g.shop_page = 1 - g.shop_page
			g.refresh_labels()
		}
		'mode' {
			g.buy_mode = (g.buy_mode + 1) % 3
			g.refresh_labels()
		}
		'set_music' {
			g.music_on = !g.music_on
			g.save()
			g.refresh_labels()
		}
		'set_vibrate' {
			g.vibrate_on = !g.vibrate_on
			g.save()
			g.refresh_labels()
		}
		'set_quality' {
			g.quality = if g.quality == 1 { 0 } else { 1 }
			g.save()
			g.build_track() // ap fog/shadow/grid theo tier ngay
			g.apply_fx()
			g.refresh_labels()
		}
		'set_fx' {
			g.fx_on = !g.fx_on
			g.save()
			g.apply_fx()
			g.refresh_labels()
		}
		else {
			if id.starts_with('buy') {
				i := id[3..].int() + g.shop_page * 8
				n, price := g.plan_buy(i)
				if n == 0 {
					g.popup('Đã tối đa!', rgba(255, 220, 80, 255), 48)
				} else if g.coins >= price {
					g.coins -= price
					g.ups[i] += n
					g.sfx('nang_cap')
					g.save()
				} else {
					g.popup('Chưa đủ xu!', rgba(255, 120, 120, 255), 48)
				}
				g.refresh_labels()
			} else if id.starts_with('skin') {
				i := id[4..].int()
				if g.skins_own & (1 << i) != 0 {
					g.skin = i
					g.rebuild_ball()
					g.place_ball()
				} else if g.coins >= skin_cost(i) {
					g.coins -= skin_cost(i)
					g.skins_own |= 1 << i
					g.skin = i
					g.rebuild_ball()
					g.place_ball()
					g.sfx('win')
				} else {
					g.popup('Chưa đủ xu!', rgba(255, 120, 120, 255), 48)
				}
				g.save()
				g.refresh_labels()
			} else if id.starts_with('world') {
				i := id[5..].int()
				if g.worlds_own & (1 << i) != 0 {
					g.world = i
					g.build_track()
					g.reset_run()
				} else if g.coins >= world_cost(i) {
					g.coins -= world_cost(i)
					g.worlds_own |= 1 << i
					g.world = i
					g.build_track()
					g.reset_run()
					g.sfx('win')
				} else {
					g.popup('Chưa đủ xu!', rgba(255, 120, 120, 255), 48)
				}
				g.save()
				g.refresh_labels()
			} else if id.starts_with('claim') {
				i := id[5..].int()
				if g.quest_done(i) {
					reward := g.quest_reward(i)
					g.tiers[i]++
					g.coins += reward
					g.sfx('win')
					g.popup('+${reward} xu!', rgba(255, 205, 60, 255), 54)
					g.save()
				}
				g.refresh_labels()
			}
		}
	}
}

// ---------- Gameplay ----------

fn (mut g GameController) design_mouse() core.Vec2 {
	sc := g.scene()
	s := g.ui_scale()
	ox := sc.view_origin.x + (sc.view_size.x - 720 * s) / 2
	oy := sc.view_origin.y + (sc.view_size.y - 1280 * s) / 2
	m := g.input().mouse
	return core.vec2((m.x - ox) / s, (m.y - oy) / s)
}

fn (mut g GameController) ui_scale() f32 {
	sc := g.scene()
	return math.min(sc.view_size.x / 720, sc.view_size.y / 1280)
}

fn (mut g GameController) layout_ui() {
	sc := g.scene()
	s := g.ui_scale()
	g.ui_root.scale = core.vec2(s, s)
	g.ui_root.position = core.vec2(sc.view_origin.x + (sc.view_size.x - 720 * s) / 2,
		sc.view_origin.y + (sc.view_size.y - 1280 * s) / 2)
}

fn aim_angle(aim f32) f32 {
	return -aim * 0.42
}

fn (mut g GameController) launch() {
	g.speed = (7 + g.power * 15) * (1 + soft(g.ups[0], 2, 20))
	// na: keo sang mot ben, bong bay cheo sang ben kia theo dung goc cham ngam
	g.heading = aim_angle(g.aim)
	g.lat_vel = 0
	g.sling_t = 0
	g.state = st_roll
	g.set_state(st_roll)
	g.sfx('launch')
	g.buzz('launch')
	g.popup('${int(g.speed * 3.6)} km/h!', rgba(255, 255, 255, 255), 46)
}

fn (mut g GameController) burst(p core.Vec3, color core.Color) {
	if g.quality == 0 {
		return
	}
	mut n := core.Node.new('Burst')
	n.add_component(&render3d.Transform3D{
		position: p
	})
	n.add_component(&render3d.Particles3D{
		preset:      'explosion'
		speed:       4.5
		size_start:  0.3
		color_start: color
		color_alt:   rgba(255, 255, 255, 255)
		gravity:     core.vec3(0, -6, 0)
		burst:       28
	})
	g.world_node.add_child(mut n)
	g.ents << Ent{ node: n, kind: ent_deco, x: p.x, z: p.z + 6, r: 0 }
}

fn (mut g GameController) smash(mut e Ent) {
	e.hit = true
	g.combo++
	g.combo_t = 2.6 + f32(g.ups[10]) * 0.08
	if g.combo > g.max_combo {
		g.max_combo = g.combo
	}
	if g.combo > g.best_combo {
		g.best_combo = g.combo
	}
	g.smashed++
	g.total_smash++
	base := match e.kind {
		ent_snowman { 6 }
		ent_penguin { 8 }
		ent_gift { 25 }
		ent_gold { 60 + int(g.dist) / 10 }
		else { 4 }
	}
	mult := 1 + math.min(g.combo - 1, 12) * (0.5 + f32(g.ups[3]) * 0.08)
	gained := int(f32(base) * mult * if g.fever_t > 0 { f32(2) } else { f32(1) })
	if e.kind == ent_gold {
		g.sfx('win')
		g.dash_n++
	}
	// cuong nhiet: cu 8 combo lien tiep
	if g.fever_t > 0 {
		g.fever_at = g.combo // dang cuong nhiet thi khong tich them
	} else if g.combo >= g.fever_at + 8 {
		g.fever_at = g.combo
		g.fever_t = 4 + f32(g.ups[10]) * 0.05
		g.speed += 3
		g.sfx('nang_cap')
	}
	g.run_coins += gained
	g.speed *= 1 - 0.045 / (1 + 0.07 * f32(g.ups[5]))
	g.shake = 0.35
	g.sfx('pow')
	g.buzz(if g.combo >= 2 { 'combo' } else { 'pow' })
	quiet := g.time - g.mark_time < 1.2 // dang hien chu ve dich
	if g.combo < 2 && !quiet {
		g.popup('POW!', rgba(255, 170, 40, 255), 72)
	}
	if g.combo >= 2 && !quiet {
		g.popup('+${gained} xu', rgba(255, 220, 80, 255), 46)
	}
	g.burst(core.vec3(e.x, 1.1, e.z), rgba(255, 190, 80, 255))
	// knock the model over and sink it
	mut t := tr(mut e.node)
	t.rotation.x = -78
	t.position.y = -0.35
}

fn (mut g GameController) update_roll(dt f32) {
	inp := g.input()
	// steering: hold and drag left/right, or A/D / arrows
	mut steer := -inp.axis_x()
	if inp.mouse_pressed {
		g.ui_press = render.pointer_over_ui(g.scene(), inp.mouse)
		g.press_t = g.time
		g.press_f = g.frame_no
		g.press_pos = g.design_mouse()
	}
	if inp.mouse_down && !g.ui_press {
		dm := g.design_mouse()
		if g.dragging {
			steer -= (dm.x - g.drag_start.x) / 160
			if steer > 1.6 {
				steer = 1.6
			}
			if steer < -1.6 {
				steer = -1.6
			}
		} else {
			g.dragging = true
			g.drag_start = dm
		}
	} else {
		g.dragging = false
	}
	g.lat_vel += steer * 26 * (1 + soft(g.ups[9], 1.2, 20)) * dt
	if math.abs(steer) > 0.25 {
		g.heading *= math.max(f32(0), 1 - dt * 2.5) // lai tay thi goc ban nhuong cho tay lai
	}
	g.heading *= math.max(f32(0), 1 - dt * 0.7)
	g.lat_vel *= math.max(f32(0), 1 - dt * 3.2)
	g.ball_x += (g.lat_vel + g.speed * f32(math.sin(g.heading))) * dt
	if math.abs(g.ball_x) > 5.6 {
		// cham le duong: nay tro lai
		out := if g.ball_x > 0 { f32(1) } else { f32(-1) }
		g.ball_x = out * 5.6
		if g.heading * out > 0 {
			if g.heading * out > 0.12 {
				g.sfx('click')
				g.shake = 0.12
			}
			g.heading *= -0.55
		}
		g.lat_vel = 0
	}
	g.update_skills(dt)
	// downhill: gentle slope keeps speed, friction and smashing bleed it
	mut decel := f32(2.05) - math.min(g.dist * 0.004, f32(0.85))
	if g.speed < 6 {
		decel = 1.5
	}
	decel = decel / (1 + 0.04 * f32(g.ups[4])) + g.dist * 0.0007 // cang xa tuyet cang day
	g.speed -= decel * dt
	if g.speed < 0 {
		g.speed = 0
	}
	g.ball_z += g.speed * f32(math.cos(g.heading)) * dt
	g.dist = math.max(g.ball_z, f32(0))
	if g.ball_z > 2.2 {
		g.sling_t += dt
	}
	g.cross_marks()
	if g.combo_t > 0 {
		g.combo_t -= dt
		if g.combo_t <= 0 {
			g.combo = 0
			g.fever_at = 0
		}
	}
	// spin the ball + snow spray
	if mut roll := g.ball.find('Roll') {
		tr(mut roll).rotation.x += g.speed / g.ball_radius() * dt * 57.3
		tr(mut roll).rotation.z = -(g.lat_vel + g.speed * f32(math.sin(g.heading))) * 3
	}
	g.spawn_ahead()
	// collisions
	r := g.ball_radius()
	for mut e in g.ents {
		if e.hit || (e.vx == 0 && e.kind != ent_gold) || e.z > g.ball_z + 60 {
			continue
		}
		if e.kind == ent_gold {
			// thay bong toi gan thi bo chay ziczac, chay cham hon bong mot chut
			if e.z - g.ball_z < 26 {
				e.vz = math.min(g.speed * 0.72, f32(24))
			}
			e.z += e.vz * dt
			e.x += f32(math.cos(g.time * 2.3)) * 3.4 * dt
			e.x = math.max(math.min(e.x, f32(4.6)), f32(-4.6))
		} else {
			e.x += e.vx * dt
			if math.abs(e.x) > 5 {
				e.vx = if e.x > 0 { -math.abs(e.vx) } else { math.abs(e.vx) }
			}
		}
		mut t := tr(mut e.node)
		t.position.x = e.x
		t.position.z = e.z
		if e.kind == ent_penguin {
			t.rotation.y = if e.vx > 0 { f32(-90) } else { f32(90) }
		}
		if e.kind != ent_rock {
			t.position.y = f32(math.abs(math.sin(g.time * 11 + e.z * 0.1))) * 0.16
		}
	}
	magnet := f32(1.1) + soft(g.ups[2], 5, 14)
	for mut e in g.ents {
		if e.hit || e.kind == ent_deco {
			continue
		}
		mut dz := e.z - g.ball_z
		if dz < -2 || dz > if e.kind == ent_coin { f32(7) } else { f32(3) } {
			continue
		}
		mut dx := e.x - g.ball_x
		if e.kind == ent_coin {
			air := if e.y > 0 { math.abs(g.hop + 0.5 - e.y) < 1.5 } else { g.hop < 2.4 }
			if !air {
				continue
			}
			if dz * dz + dx * dx < magnet * magnet {
				k := math.min(f32(1), dt * 14)
				e.x -= dx * k
				e.z -= dz * k
				tr(mut e.node).position = core.vec3(e.x, if e.y > 0 { e.y } else { f32(0.8) }, e.z)
				dx = e.x - g.ball_x
				dz = e.z - g.ball_z
			}
			if dz * dz + dx * dx < 1.3 * 1.3 {
				e.hit = true
				e.node.destroy()
				g.run_coins += (2 + g.ups[7] / 2) * if g.fever_t > 0 { 2 } else { 1 }
				g.coin_note()
			}
			continue
		}
		if e.kind == ent_slick {
			if math.abs(dx) < 1.5 && math.abs(dz) < 2.6 && g.hop < 0.3 {
				e.hit = true
				g.speed += 3.2
				g.sfx('bang')
			}
			continue
		}
		if e.kind == ent_ramp {
			if dz * dz + dx * dx < (r + e.r) * (r + e.r) && g.hop < 0.6 {
				e.hit = true
				g.hop_v = 9.5 + soft(g.ups[12], 4, 20)
				g.speed += 1.5
				g.sfx('launch')
				g.clear_popups()
	g.mark_time = g.time
	g.popup('BAY LÊN!', rgba(160, 240, 190, 255), 50)
			}
			continue
		}
		if g.hop > if e.kind == ent_snowman { f32(1.9) } else { f32(1.1) } {
			continue // nhay qua
		}
		if dz * dz + dx * dx < (r + e.r) * (r + e.r) {
			if e.kind == ent_rock && (g.dash_t > 0 || g.fever_t > 0 || g.guard_n > 0) {
				if g.dash_t <= 0 && g.fever_t <= 0 {
					g.guard_n--
					g.clear_popups()
	g.mark_time = g.time
	g.popup('ĐÈN CHE CHỞ!', rgba(255, 220, 110, 255), 46)
				}
				g.sfx('bang')
				g.smash(mut e)
			} else if e.kind == ent_rock {
				e.hit = true
				g.heading = 0
				g.speed *= 1 - 0.48 / (1 + 0.07 * f32(g.ups[5]))
				g.combo = 0
				g.fever_at = 0
				g.lat_vel = if dx > 0 { f32(-4) } else { f32(4) }
				g.shake = 0.5
				g.sfx('bang')
				g.buzz('pow')
				g.popup('BĂNG! Chậm lại', rgba(255, 130, 130, 255), 46)
				g.burst(core.vec3(e.x, 0.8, e.z), rgba(200, 205, 220, 255))
			} else if g.speed > 2.2 {
				g.smash(mut e)
			} else {
				g.speed = 0
			}
		}
	}
	g.place_ball()
	g.push_trail()
	if g.speed <= 0.35 && g.ups[14] > 0 && !g.revived {
		g.revived = true
		g.speed = 7 + soft(g.ups[14], 16, 20)
		g.dash_t = 0.6
		g.sfx('nang_cap')
		g.clear_popups()
	g.mark_time = g.time
	g.popup('HỒI SỨC!', rgba(140, 255, 180, 255), 62)
	}
	if g.speed <= 0.35 {
		g.start_rush()
	}
}

// jump / dash: goi tu nut tren man hinh, cu chi (vuot len / cham nhanh) hoac phim.
fn (mut g GameController) jump() {
	if g.state != st_roll || g.paused || g.hop > 0.01 || g.hop_wait > 0 {
		return
	}
	g.hop_v = 7.2 + soft(g.ups[12], 4, 20)
	g.sfx('launch')
}

fn (mut g GameController) dash() {
	if g.state != st_roll || g.paused || g.dash_n <= 0 || g.dash_t > 0 {
		return
	}
	g.dash_n--
	g.dash_t = 1.1 + soft(g.ups[11], 0.9, 20)
	g.speed += 6 + soft(g.ups[11], 8, 20)
	g.shake = 0.2
	g.sfx('launch')
	g.clear_popups()
	g.mark_time = g.time
	g.popup('TĂNG TỐC!', rgba(140, 225, 255, 255), 58)
}

fn (mut g GameController) update_skills(dt f32) {
	inp := g.input()
	if inp.was_pressed(.up) || inp.was_pressed(.w) {
		g.jump()
	}
	if inp.was_pressed(.space) {
		g.dash()
	}
	if !g.ui_press && g.press_t > 0 && (inp.mouse_down || inp.mouse_released) {
		dm := g.design_mouse()
		dy := dm.y - g.press_pos.y
		dx := dm.x - g.press_pos.x
		if dy < -80 && math.abs(dx) < -dy {
			// vuot len: nhay ngay, khong can cho tha tay
			g.press_t = 0
			g.jump()
		} else if inp.mouse_released {
			quick := g.time - g.press_t < 0.35 || g.frame_no - g.press_f <= 5
			g.press_t = 0
			if quick && math.abs(dx) < 24 && math.abs(dy) < 24 {
				g.dash()
			}
		}
	}
	g.dash_t = math.max(f32(0), g.dash_t - dt)
	g.fever_t = math.max(f32(0), g.fever_t - dt)
	g.hop_wait = math.max(f32(0), g.hop_wait - dt)
	if g.hop_v != 0 || g.hop > 0 {
		g.hop += g.hop_v * dt
		g.hop_v -= 19 * dt
		if g.hop <= 0 {
			fall := -g.hop_v
			g.hop = 0
			g.hop_v = 0
			g.hop_wait = 0.25
			g.shake = 0.16
			g.sfx('stop')
			g.stomp(fall)
		}
	}
	// duoi sang: moi 10m lan duoc them xu
	if g.ups[8] > 0 {
		for g.path_paid < int(g.dist) / 10 {
			g.path_paid++
			g.run_coins += 1 + g.ups[8] / 3
		}
	}
}

// clear_popups: don chu cu truoc khi hien thong bao quan trong
fn (mut g GameController) clear_popups() {
	for mut p in g.popups {
		p.node.destroy()
	}
	g.popups = []Popup{}
}

// stomp: roi tu cao xuong pha vo vat can xung quanh; roi cang manh vung pha cang rong.
fn (mut g GameController) stomp(fall f32) {
	reach := 0.9 + fall * 0.16
	g.burst(core.vec3(g.ball_x, 0.3, g.ball_z), rgba(240, 246, 255, 255))
	for i in 0 .. g.ents.len {
		mut e := g.ents[i]
		if e.hit || e.kind !in [ent_snowman, ent_fence, ent_penguin, ent_gift] {
			continue
		}
		if math.abs(e.x - g.ball_x) < reach && math.abs(e.z - g.ball_z) < reach {
			g.smash(mut e)
			g.ents[i] = e
		}
	}
}

fn trail_colors(tier int) []core.Color {
	return match tier {
		1 { [rgba(62, 88, 160, 255), rgba(217, 64, 74, 255), rgba(255, 207, 74, 255), rgba(88, 168, 90, 255)] }
		2 { [rgba(247, 150, 182, 255), rgba(255, 211, 222, 255), rgba(232, 112, 150, 255), rgba(255, 190, 208, 255)] }
		3 { [rgba(255, 214, 90, 255), rgba(255, 176, 50, 255), rgba(255, 240, 160, 255), rgba(255, 196, 70, 255)] }
		4 { [rgba(90, 255, 190, 255), rgba(110, 200, 255, 255), rgba(170, 140, 255, 255), rgba(100, 240, 230, 255)] }
		else { [rgba(150, 196, 224, 255), rgba(172, 210, 232, 255), rgba(150, 196, 224, 255), rgba(190, 220, 238, 255)] }
	}
}

// push_trail: ghi lai duong bong vua di, goi trong tung buoc nho nen duong cong muot.
fn (mut g GameController) push_trail() {
	tier := if g.fever_t > 0 { 4 } else { math.min(g.ups[8] / 10, 4) }
	p := core.vec3(g.ball_x, 0.05 + g.hop + if g.hop > 0 { g.ball_radius() * 0.6 } else { f32(0) }, g.ball_z)
	if g.trail_pts.len == 0 || (p - g.trail_pts[0]).length() > 0.5 {
		g.trail_pts.prepend(p)
		g.trail_off++
		if g.trail_pts.len > 35 {
			g.trail_pts.delete_last()
		}
		if g.state == st_roll && g.quality == 1 && (tier > 0 || g.dash_t > 0) {
			cols := trail_colors(tier)
			g.spark.color_start = cols[g.trail_off % 4]
			g.spark.color_alt = cols[(g.trail_off + 1) % 4]
			c := cols[2]
			g.spark.color_end = rgba(c.r, c.g, c.b, 0)
			tr(mut g.spark_node).position = core.vec3(p.x, p.y + 0.35, p.z - 0.5)
			g.spark.emit(if g.dash_t > 0 { 3 } else { 1 })
		}
	}
}

// update_trail: dai duoi noi cac diem bong vua di qua; dai va rong dan theo cap Duoi sang.
fn (mut g GameController) update_trail() {
	lvl := g.ups[8]
	tier := if g.fever_t > 0 { 4 } else { math.min(lvl / 10, 4) }
	on := g.state == st_roll || g.state == st_rush
	cols := trail_colors(tier)
	count := math.min(12 + lvl / 2, if g.quality == 1 { 34 } else { 16 })
	mut width := g.ball_radius() * (0.34 + soft(lvl, 0.36, 20))
	if g.dash_t > 0 || g.fever_t > 0 {
		width *= 1.4
	}
	snow := palette(g.world).track
	for i, mut n in g.trail_segs {
		n.active = on && i < count && i + 1 < g.trail_pts.len
		if !n.active {
			continue
		}
		mut from := g.trail_pts[i]
		if i == 0 {
			from = core.vec3(g.ball_x, from.y, g.ball_z)
		}
		to := g.trail_pts[i + 1]
		d := from - to
		k := 1 - f32(i) / f32(count)
		mut t := tr(mut n)
		t.position = core.vec3((from.x + to.x) / 2, (from.y + to.y) / 2 + 0.0015 * f32(34 - i), (from.z + to.z) / 2)
		t.scale = core.vec3(width * 2 * k, 0.02, d.length() + 0.12)
		t.rotation.y = f32(math.atan2(d.x, d.z) * 180 / math.pi)
		t.rotation.x = f32(-math.atan2(d.y, math.sqrt(d.x * d.x + d.z * d.z)) * 180 / math.pi)
		if mut r := n.get_component[render3d.MeshRenderer3D]() {
			// moi mau keo dai vai doan, nhat dan vao mau tuyet ve phia cuoi
			c := cols[((g.trail_off - i + 4000) / 2) % 4]
			f := f32(i) / f32(count)
			q := f * f
			r.color = rgba(u8(f32(c.r) + (f32(snow.r) - f32(c.r)) * q), u8(f32(c.g) + (f32(snow.g) - f32(c.g)) * q), u8(f32(c.b) + (f32(snow.b) - f32(c.b)) * q), 255)
		}
	}
	for i, mut n in g.guards {
		n.active = i < g.guard_n && (g.state == st_roll || g.state == st_sling)
		if n.active {
			a := g.time * 2.6 + f32(i) * 6.2832 / f32(g.guard_n)
			w := g.ball_radius() + 0.55
			tr(mut n).position = core.vec3(g.ball_x + f32(math.cos(a)) * w, g.ball_y + 0.25 + f32(math.sin(a * 2)) * 0.12, g.ball_z + f32(math.sin(a)) * w)
		}
	}
}

fn (mut g GameController) start_rush() {
	g.rush_t = 0
	g.rush_mult = 1
	g.set_state(st_rush)
	g.set_label('rush_coins', 'Xu: ${g.run_coins}')
}

fn (mut g GameController) finish_rush() {
	g.sfx('stop')
	g.buzz('stop')
	gained := int(f32(g.run_coins) * g.rush_mult)
	g.coins += gained
	g.total_coins += gained
	d := int(g.dist)
	is_best := d > g.best
	if is_best {
		g.best = d
	}
	g.save()
	g.set_label('res_title', if g.rush_mult >= 2 { 'CHỐT ĐẸP!' } else { 'KẾT QUẢ' })
	g.set_label('res_dist', '${d}m')
	g.set_label('res_best', if is_best { '★ KỶ LỤC MỚI: ${g.best}m ★' } else { 'Kỷ lục: ${g.best}m' })
	g.set_label('res_stats', '${g.leg} vạch đích · phá ${g.smashed} · combo x${g.max_combo}')
	g.set_label('res_coins', '+${gained} xu (x${g.rush_mult:.1f})')
	g.set_state(st_result)
	g.sfx('win')
}

fn (mut g GameController) update_sling(dt f32) {
	inp := g.input()
	dm := g.design_mouse()
	if inp.mouse_pressed && !render.pointer_over_ui(g.scene(), inp.mouse) {
		g.dragging = true
		g.drag_start = dm
	}
	mut want_p, mut want_a := f32(0), f32(0)
	if g.dragging && inp.mouse_down {
		dy := dm.y - g.drag_start.y
		dx := dm.x - g.drag_start.x
		want_p = math.min(math.max(dy / 230, f32(0)), f32(1))
		// camera nhin ve +z nen ben phai man hinh la -x
		want_a = math.min(math.max(-dx / 230, f32(-1)), f32(1))
		k := math.min(f32(1), dt * 22)
		g.power += (want_p - g.power) * k
		g.aim += (want_a - g.aim) * k
	} else if g.dragging {
		// tha tay, ke ca khi ngon tay truot ra ngoai man hinh
		g.dragging = false
		if g.power > 0.12 {
			g.place_dots()
			g.launch()
			for mut d in g.dots {
				d.active = false
			}
			return
		}
	} else {
		k := math.min(f32(1), dt * 12)
		g.power -= g.power * k
		g.aim -= g.aim * k
	}
	g.ball_x = g.aim * 1.25
	g.ball_z = -g.power * 2.6
	g.place_ball()
	g.place_dots()
}

// view_ahead: tam spawn truoc bong theo tier (Thap spawn gan hon = it node/tri hon).
fn (g &GameController) view_ahead() f32 {
	return if g.quality == 1 { f32(105) } else { f32(74) }
}

// apply_fx: tuyet roi theo tier + cong tac hieu ung.
fn (mut g GameController) apply_fx() {
	if g.snow_fx != unsafe { nil } {
		g.snow_fx.emitting = g.fx_on
		g.snow_fx.rate = if g.quality == 1 { f32(34) } else { f32(14) }
		g.snow_fx.max_particles = if g.quality == 1 { 320 } else { 160 }
	}
	if g.snow_node != unsafe { nil } {
		g.snow_node.active = g.fx_on
	}
}

// update_culling: an vat ngoai tam nhin + LOD an trang tri nho o xa (fog che pop-in).
// Chay ~7 lan/giay, chi doi active khi can.
fn (mut g GameController) update_culling(dt f32) {
	g.cull_t -= dt
	if g.cull_t > 0 {
		return
	}
	g.cull_t = 0.14
	ahead := if g.quality == 1 { f32(98) } else { f32(68) }
	lod_far := if g.quality == 1 { f32(80) } else { f32(54) }
	for mut e in g.ents {
		dz := e.z - g.ball_z
		mut on := dz > -16 && dz < ahead
		if on && e.kind == ent_deco && dz > lod_far && e.node.name in ['Fence', 'Tree'] {
			on = false // LOD: hang rao/cay xa an han, nha/nui/co giu lai lam moc
		}
		if e.node.active != on {
			e.node.active = on
		}
	}
}

fn (mut g GameController) update_camera(dt f32) {
	mut t := tr(mut g.camera)
	mut want := core.vec3(0, 5, -10)
	mut look := core.vec3(0, 1.2, 6)
	match g.state {
		st_home, st_shop, st_skins, st_worlds, st_quests, st_settings, st_boot {
			a := f32(math.sin(g.time * 0.35) * 2.4)
			want = core.vec3(a, 3.4, -8.5)
			look = core.vec3(0, 1.1, 2)
		}
		st_sling {
			// camera dung yen de thay ro bong bi keo lui
			want = core.vec3(0, 3.9, -8.8)
			look = core.vec3(0, 1.0, 9)
		}
		else {
			// nghieng tam nhin theo huong bong dang re
			side := (g.lat_vel + g.speed * f32(math.sin(g.heading))) * 0.14
			want = core.vec3(g.ball_x * 0.55 - side, 5.4 + g.hop * 0.35, g.ball_z - 10)
			look = core.vec3(g.ball_x * 0.8 + side * 2, 0.9 + g.hop * 0.3, g.ball_z + 11)
		}
	}
	k := math.min(f32(1), dt * 5)
	t.position = t.position.lerp(want, k)
	if g.shake > 0 {
		g.shake -= dt
		t.position.x += (rand.f32() - 0.5) * g.shake * 0.5
		t.position.y += (rand.f32() - 0.5) * g.shake * 0.4
	}
	d := look - t.position
	t.rotation.y = f32(math.atan2(-d.x, -d.z) * 180 / math.pi)
	t.rotation.x = f32(math.atan2(d.y, math.sqrt(d.x * d.x + d.z * d.z)) * 180 / math.pi)
	t.rotation.z = 0
	// ground/track follow the ball so the run never ends
	if g.ground != unsafe { nil } {
		tr(mut g.ground).position.z = g.ball_z + 160
	}
	if g.aurora != unsafe { nil } {
		tr(mut g.aurora).position.z = g.ball_z
	}
	if g.track != unsafe { nil } {
		tr(mut g.track).position.z = g.ball_z + 160
	}
}

fn (mut g GameController) update_hud() {
	if g.state == st_sling {
		g.set_label('hud_dist', '0m')
		g.set_label('hud_power', if g.power > 0.02 { 'LỰC ${int(g.power * 100)}%' } else { '' })
		g.set_label('hud_hint', if g.dragging { '' } else { 'Kéo bóng xuống để bắn!' })
		g.set_label('hud_speed', '')
		g.set_label('hud_combo', '')
		if mut b := g.bars['hud_power_bar'] {
			b.progress = g.power
		}
		if mut bn := g.bar_nodes['hud_power_bar'] {
			bn.active = g.power > 0.02
		}
		if mut b := g.bars['hud_progress'] {
			b.progress = 0
		}
		if mut b := g.bars['hud_boost'] {
			b.progress = 0
		}
	} else if g.state == st_roll {
		g.set_label('hud_dist', '${int(g.dist)}m')
		g.set_label('hud_power', '')
		g.set_label('hud_hint', '')
		g.set_label('hud_speed', '${int(g.speed * 3.6)} km/h   ${g.ball_radius() * 2:.1f}m')
		g.set_label('hud_combo', if g.combo >= 2 { '${g.combo}x COMBO!' } else { '' })
		if mut b := g.bars['hud_power_bar'] {
			b.progress = 0
		}
		if mut bn := g.bar_nodes['hud_power_bar'] {
			bn.active = false
		}
		if mut b := g.bars['hud_progress'] {
			a := f32(finish_at(g.leg))
			b.progress = math.min((g.dist - a) / (f32(finish_at(g.leg + 1)) - a), f32(1))
		}
		if g.leg_shown != g.leg {
			g.leg_shown = g.leg
			g.set_label('hud_world', '${world_name(g.world)} · Đích ${finish_at(g.leg + 1)}m')
		}
		if mut b := g.bars['hud_boost'] {
			b.progress = math.min(g.speed / 24, f32(1))
		}
	}
	g.set_label('coins', 'Xu ${g.coins + if g.state == st_roll { g.run_coins } else { 0 }}')
}

pub fn (mut g GameController) update(dt f32) {
	g.time += dt
	g.frame_no++
	if g.input().mouse_pressed {
		g.press_frame = g.frame_no
	}
	g.layout_ui()
	g.handle_buttons()
	g.update_audio()
	g.update_popups(dt)
	inp := g.input()
	if (inp.was_pressed(.escape) || inp.was_pressed(.p)) && (g.state == st_roll || g.state == st_sling) {
		g.paused = !g.paused
		g.show_group('pause', g.paused)
	}
	if g.paused {
		g.update_camera(dt)
		return
	}
	match g.state {
		st_boot {
			g.boot_t += dt
			pct := math.min(g.boot_t / 0.9, f32(1))
			if mut b := g.bars['boot_bar'] {
				b.progress = pct
			}
			g.set_label('boot_pct', 'Đang tải... ${int(pct * 100)}%')
			if pct >= 1 {
				g.set_state(st_home)
			}
		}
		st_home, st_shop, st_skins, st_worlds, st_quests, st_settings {
			// idle ball bounce + slow spin on the home village
			g.ball_x = 0
			g.ball_z = 0
			g.place_ball()
			if mut roll := g.ball.find('Roll') {
				tr(mut roll).rotation.y = f32(math.sin(g.time * 0.8) * 24)
			}
			mut t := tr(mut g.ball)
			t.position.y = g.ball_radius() + f32(math.abs(math.sin(g.time * 2.2)) * 0.12)
		}
		st_sling {
			g.update_sling(dt)
			g.update_hud()
		}
		st_roll {
			z0 := g.ball_z
			steps := 1 + int(g.speed * dt / 0.5)
			for _ in 0 .. steps {
				if g.state == st_roll {
					g.update_roll(dt / f32(steps))
				}
			}
			tr(mut g.camera).position.z += (g.ball_z - z0) * 0.8
			g.update_hud()
		}
		st_rush {
			g.rush_t += dt
			// marker sweeps 0.5x .. 3x and back
			phase := g.rush_t * 0.85
			tri := f32(1 - math.abs(1 - 2 * (phase - math.floor(phase))))
			g.rush_mult = 0.5 + tri * 2.5
			if mut b := g.bars['rush_bar'] {
				b.progress = tri
				b.fill_color = if g.rush_mult >= 2 { rgba(255, 205, 60, 255) } else { rgba(70, 190, 95, 255) }
			}
			g.set_label('rush_mult', 'x${g.rush_mult:.1f}')
			if inp.was_pressed(.space) {
				g.finish_rush()
			}
		}
		else {}
	}
	// coin spin
	for mut e in g.ents {
		if e.kind == ent_coin && !e.hit {
			e.spin += dt * 220
			tr(mut e.node).rotation.y = e.spin
		}
	}
	g.update_trail()
	g.update_culling(dt)
	if g.snow_node != unsafe { nil } && g.fx_on {
		tr(mut g.snow_node).position = core.vec3(g.ball_x * 0.6, 0, g.ball_z + 14)
	}
	g.update_camera(dt)
	// debug/state mirror for automated tests (also handy in the browser console)
	mut st := g.scene().store
	st.set_int('hs_dbg_state', g.state)
	st.set_int('hs_dbg_dist', int(g.dist))
	st.set_int('hs_dbg_coins', g.coins)
	st.set_int('hs_dbg_run_coins', g.run_coins)
	st.set_int('hs_dbg_smashed', g.smashed)
	st.set_int('hs_dbg_quality', g.quality)
	st.set_int('hs_dbg_fx', if g.fx_on { 1 } else { 0 })
	st.set_int('hs_dbg_world', g.world)
	st.set_int('hs_dbg_speed', int(g.speed * 3.6))
}
