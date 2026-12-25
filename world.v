module main

import math
import rand
import velo.assets
import velo.core
import velo.model3d
import velo.render3d

// Bang mau ba vung + cac ham dat vat vao canh. Hinh khoi nam trong models.v.

struct Palette {
	top      core.Color
	fog      core.Color
	ground   core.Color
	track    core.Color
	ambient  f32
	sun      f32
}

fn palette(world int) Palette {
	return match world {
		1 { // Rung Man: suong ngoc buoi sang
			Palette{
				top:     core.rgba(70, 150, 160, 255)
				fog:     core.rgba(214, 238, 226, 255)
				ground:  core.rgba(214, 230, 222, 255)
				track:   core.rgba(240, 246, 238, 255)
				ambient: 0.68
				sun:     0.5
			}
		}
		2 { // Dem Cuc Quang
			Palette{
				top:     core.rgba(14, 18, 54, 255)
				fog:     core.rgba(62, 78, 140, 255)
				ground:  core.rgba(172, 188, 232, 255)
				track:   core.rgba(212, 224, 252, 255)
				ambient: 0.8
				sun:     0.45
			}
		}
		else { // Ban Suong: binh minh hong dao
			Palette{
				top:     core.rgba(112, 126, 190, 255)
				fog:     core.rgba(255, 214, 196, 255)
				ground:  core.rgba(240, 226, 236, 255)
				track:   core.rgba(255, 252, 252, 255)
				ambient: 0.72
				sun:     0.52
			}
		}
	}
}

fn mesh(mut parent core.Node, name string, shape string, pos core.Vec3, scale core.Vec3, rot core.Vec3, color core.Color) &core.Node {
	mut n := core.Node.new(name)
	n.add_component(&render3d.Transform3D{
		position: pos
		rotation: rot
		scale:    scale
	})
	n.add_component(&render3d.MeshRenderer3D{
		mesh:  shape
		color: color
	})
	parent.add_child(mut n)
	return n
}

fn group(mut parent core.Node, name string, pos core.Vec3) &core.Node {
	mut n := core.Node.new(name)
	n.add_component(&render3d.Transform3D{
		position: pos
	})
	parent.add_child(mut n)
	return n
}

fn tr(mut n core.Node) &render3d.Transform3D {
	return render3d.transform3d(mut n)
}

// model tra ve mesh da dung san; moi loai chi dung mot lan roi dung chung (tu dong instancing).
fn (mut g GameController) model(key string) &model3d.Model {
	if m := g.models[key] {
		return m
	}
	w := key.all_after('_').int()
	m := match key.all_before('_') {
		'house' { house_model(w) }
		'plum' { tree_model(w, 0) }
		'pine' { tree_model(w, 1) }
		'mountain' { mountain_model(w) }
		'aurora' { aurora_model(w) }
		'finish' { finish_model() }
		'record' { record_model() }
		'dot' { dot_model() }
		'ramp' { ramp_model() }
		'guard' { guard_model() }
		'slick' { slick_model() }
		'banner' { banner_model() }
		'straw' { straw_model() }
		'fence' { fence_model() }
		'pig' { pig_model() }
		'ice' { ice_model() }
		'coin' { coin_model() }
		'basket' { basket_model() }
		'hamster' { hamster_model() }
		'yarn' { yarn_model() }
		else { sling_model() }
	}
	g.models[key] = m
	return m
}

fn (mut g GameController) put(mut parent core.Node, name string, key string, pos core.Vec3, yaw f32, s f32) &core.Node {
	mut n := core.Node.new(name)
	n.add_component(&render3d.Transform3D{
		position: pos
		rotation: core.vec3(0, yaw, 0)
		scale:    core.vec3(s, s, s)
	})
	// GFX: chi vat phang (co/co quang/dich/doc/vet bang) moi can 2 mat; vat khoi kin 1 mat
	// giam fill-rate. Blob shadow re (1 billboard gop) thay shadow map o tier Thap;
	// vat nho/xa khong cast shadow map.
	base := key.all_before('_')
	flat := base in ['banner', 'aurora', 'finish', 'record', 'ramp', 'slick', 'dot']
	mut r := n.add_component(&render3d.MeshRenderer3D{
		texture:      assets.ref[assets.Texture]('hsv10020')
		double_sided: flat
	})
	r.shadow = base in ['house', 'plum', 'pine', 'straw', 'fence', 'pig', 'ice', 'basket', 'hamster', 'yarn']
	r.shadow_size = match base {
		'house' { f32(2.6) }
		'plum', 'pine' { f32(1.5) }
		'hamster', 'yarn' { f32(0.55) }
		'fence' { f32(1.1) }
		else { f32(0.8) }
	}
	if base in ['coin', 'dot', 'slick', 'aurora', 'banner', 'mountain', 'guard', 'finish', 'record'] {
		r.cast_shadow = false
	}
	r.set_model(g.model(key))
	parent.add_child(mut n)
	return n
}

fn (mut g GameController) make_house(mut parent core.Node, x f32, z f32, s f32) &core.Node {
	return g.put(mut parent, 'House', 'house_${g.world}', core.vec3(x, 0, z), if x > 0 { f32(50) } else { f32(-50) }, s * 0.95)
}

fn (mut g GameController) make_tree(mut parent core.Node, x f32, z f32, s f32) &core.Node {
	// Ban Suong va Rung Man nhieu cay hoa, Dem Cuc Quang nhieu thong
	plum := rand.f32() < [f32(0.5), 0.75, 0.3][g.world]
	return g.put(mut parent, 'Tree', if plum { 'plum_${g.world}' } else { 'pine_${g.world}' }, core.vec3(x, 0, z), rand.f32() * 360, s)
}

fn (mut g GameController) make_mountain(mut parent core.Node, x f32, z f32, s f32) &core.Node {
	return g.put(mut parent, 'Mountain', 'mountain_${g.world}', core.vec3(x, 0, z), rand.f32() * 40 - 20, s)
}

fn (mut g GameController) make_banner(mut parent core.Node, z f32) &core.Node {
	return g.put(mut parent, 'Banner', 'banner', core.vec3(0, 0, z), 0, 1.35)
}

// make_prop: vat tren duong chay (straw, fence, pig, ice, basket).
fn (mut g GameController) make_prop(mut parent core.Node, key string, x f32, z f32, yaw f32, s f32) &core.Node {
	return g.put(mut parent, key, key, core.vec3(x, 0, z), yaw, s)
}

fn (mut g GameController) make_coin(mut parent core.Node, x f32, z f32) &core.Node {
	mut n := g.put(mut parent, 'Coin', 'coin', core.vec3(x, 0.8, z), 0, 1.15)
	if mut r := n.get_component[render3d.MeshRenderer3D]() {
		r.emissive = core.rgba(120, 78, 8, 255)
		r.rim = 0.55
	}
	return n
}

// ---------- Bong va gian phong ----------

fn skin_colors() []core.Color {
	return [
		core.rgba(245, 200, 150, 255), // classic tan
		core.rgba(255, 150, 180, 255), // pink
		core.rgba(140, 210, 255, 255), // ice blue
		core.rgba(255, 215, 80, 255), // golden
		core.rgba(170, 140, 255, 255), // violet
		core.rgba(120, 235, 170, 255), // mint
	]
}

fn (mut g GameController) make_ball(mut parent core.Node, skin int) &core.Node {
	mut b := group(mut parent, 'Ball', core.vec3(0, 0.55, 0))
	mut roll := group(mut b, 'Roll', core.vec3(0, 0, 0))
	g.put(mut roll, 'Hamster', 'hamster', core.vec3(0, 0, 0), 0, 1)
	mut yarn := g.put(mut roll, 'Yarn', 'yarn', core.vec3(0, 0, 0), 0, 1)
	if mut r := yarn.get_component[render3d.MeshRenderer3D]() {
		r.color = skin_colors()[skin]
	}
	// lop tuyet bam to dan khi lan
	mesh(mut b, 'SnowShell', 'sphere', core.vec3(0, 0, 0), core.vec3(0.01, 0.01, 0.01), core.vec3(0, 0, 0),
		core.rgba(244, 246, 251, 255))
	return b
}

fn (mut g GameController) make_sling(mut parent core.Node) &core.Node {
	mut s := g.put(mut parent, 'Sling', 'sling', core.vec3(0, 0, 0), 0, 1)
	mesh(mut s, 'BandL', 'cube', core.vec3(-1.3, 1.2, 1.1), core.vec3(0.22, 0.3, 3.4), core.vec3(0, 38, 0),
		core.rgba(62, 88, 160, 255))
	mesh(mut s, 'BandR', 'cube', core.vec3(1.3, 1.2, 1.1), core.vec3(0.22, 0.3, 3.4), core.vec3(0, -38, 0),
		core.rgba(62, 88, 160, 255))
	return s
}

// stretch_band points a band box from a sling post to the ball.
fn stretch_band(mut band core.Node, from core.Vec3, to core.Vec3) {
	mut t := tr(mut band)
	mid := core.vec3((from.x + to.x) / 2, (from.y + to.y) / 2, (from.z + to.z) / 2)
	t.position = mid
	dx := to.x - from.x
	dz := to.z - from.z
	dy := to.y - from.y
	len := f32(math.sqrt(dx * dx + dy * dy + dz * dz))
	t.scale = core.vec3(0.22, 0.3, len)
	t.rotation.y = f32(math.atan2(dx, dz) * 180 / math.pi)
	t.rotation.x = f32(-math.atan2(dy, math.sqrt(dx * dx + dz * dz)) * 180 / math.pi)
}
