module main

import math
import velo.core
import velo.model3d

const tau = f32(2 * math.pi)

fn sn(a f32) f32 {
	return f32(math.sin(a))
}

fn cs(a f32) f32 {
	return f32(math.cos(a))
}

fn ab(a f32) f32 {
	return if a < 0 { -a } else { a }
}

fn lo(a f32, b f32) f32 {
	return if a < b { a } else { b }
}

fn hi(a f32, b f32) f32 {
	return if a > b { a } else { b }
}

fn clampf(v f32, a f32, b f32) f32 {
	return hi(a, lo(b, v))
}

fn mix(a f32, b f32, t f32) f32 {
	return a + (b - a) * t
}

fn v3(x f32, y f32, z f32) core.Vec3 {
	return core.vec3(x, y, z)
}

// Rng: số ngẫu nhiên lặp lại được theo hạt giống.
struct Rng {
mut:
	s int
}

fn (mut r Rng) f() f32 {
	r.s = (r.s * 1103 + 12289) % 1048573
	return f32(r.s) / 1048573
}

// Geo: gom các khối low-poly vào một mesh. Màu là số ô trong bảng màu.
struct Geo {
mut:
	d  model3d.MeshData
	m  core.Mat4 = core.Mat4.identity()
	st []core.Mat4
}

// push đặt hệ tọa độ con: tịnh tiến, xoay (độ), co giãn.
fn (mut g Geo) push(p core.Vec3, rot core.Vec3, s f32) {
	g.st << g.m
	g.m = g.m * core.Mat4.trs(p, core.Quat.yaw(rot.y).mul(core.Quat.axis_angle(v3(1, 0, 0), rot.x)).mul(core.Quat.axis_angle(v3(0,
		0, 1), rot.z)), v3(s, s, s))
}

fn (mut g Geo) pop() {
	g.m = g.st.pop()
}

fn (mut g Geo) emit(a0 core.Vec3, b0 core.Vec3, c0 core.Vec3, col int, k core.Vec3, has_k bool) {
	a := g.m.transform_point(a0)
	mut b := g.m.transform_point(b0)
	mut c := g.m.transform_point(c0)
	mut n := (b - a).cross(c - a).normalized()
	mut out := n.y
	if has_k {
		out = n.dot(a + b + c - g.m.transform_point(k).mul(3))
	}
	if out < 0 {
		t := b
		b = c
		c = t
		n = n.neg()
	}
	u := (f32(col % 8) + 0.5) / 8
	v := (f32(col / 8) + 0.5) / 16
	base := g.d.positions.len / 3
	for p in [a, b, c] {
		g.d.positions << p.x
		g.d.positions << p.y
		g.d.positions << p.z
		g.d.normals << n.x
		g.d.normals << n.y
		g.d.normals << n.z
		g.d.uvs << u
		g.d.uvs << v
	}
	g.d.indices << u32(base)
	g.d.indices << u32(base + 1)
	g.d.indices << u32(base + 2)
}

// tri: mặt ngửa lên trên; trik: mặt hướng ra xa tâm k.
fn (mut g Geo) tri(a core.Vec3, b core.Vec3, c core.Vec3, col int) {
	g.emit(a, b, c, col, v3(0, 0, 0), false)
}

fn (mut g Geo) trik(a core.Vec3, b core.Vec3, c core.Vec3, col int, k core.Vec3) {
	g.emit(a, b, c, col, k, true)
}

fn (mut g Geo) quad(a core.Vec3, b core.Vec3, c core.Vec3, d core.Vec3, col int) {
	g.tri(a, b, c, col)
	g.tri(a, c, d, col)
}

fn (mut g Geo) quadk(a core.Vec3, b core.Vec3, c core.Vec3, d core.Vec3, col int, k core.Vec3) {
	g.trik(a, b, c, col, k)
	g.trik(a, c, d, col, k)
}

fn (mut g Geo) box(x f32, y f32, z f32, w f32, h f32, d f32, col int) {
	k := v3(x, y, z)
	a, b, c := w / 2, h / 2, d / 2
	for s in [f32(-1), f32(1)] {
		g.quadk(v3(x + s * a, y - b, z - c), v3(x + s * a, y + b, z - c), v3(x + s * a, y + b, z + c), v3(x +
			s * a, y - b, z + c), col, k)
		g.quadk(v3(x - a, y + s * b, z - c), v3(x + a, y + s * b, z - c), v3(x + a, y + s * b, z + c), v3(x - a,
			y + s * b, z + c), col, k)
		g.quadk(v3(x - a, y - b, z + s * c), v3(x + a, y - b, z + s * c), v3(x + a, y + b, z + s * c), v3(x - a,
			y + b, z + s * c), col, k)
	}
}

fn (mut g Geo) cone(x f32, y f32, z f32, r0 f32, r1 f32, h f32, n int, col int) {
	k := v3(x, y + h / 2, z)
	for i in 0 .. n {
		a := f32(i) / f32(n) * tau
		b := f32(i + 1) / f32(n) * tau
		p0 := v3(x + cs(a) * r0, y, z + sn(a) * r0)
		p1 := v3(x + cs(b) * r0, y, z + sn(b) * r0)
		q0 := v3(x + cs(a) * r1, y + h, z + sn(a) * r1)
		q1 := v3(x + cs(b) * r1, y + h, z + sn(b) * r1)
		if r0 > 0 {
			g.trik(p0, p1, q1, col, k)
		}
		if r1 > 0 {
			g.trik(p0, q0, q1, col, k)
			g.trik(v3(x, y + h, z), q0, q1, col, k)
		}
	}
}

fn (mut g Geo) ball(x f32, y f32, z f32, rx f32, ry f32, rz f32, n int, col int) {
	m := if n / 2 > 3 { n / 2 + 1 } else { 4 }
	k := v3(x, y, z)
	at := fn [x, y, z, rx, ry, rz, n, m] (i int, j int) core.Vec3 {
		t := f32(i) / f32(n) * tau
		f := f32(j) / f32(m) * tau / 2
		return v3(x + rx * sn(f) * cs(t), y + ry * cs(f), z + rz * sn(f) * sn(t))
	}
	for j in 0 .. m {
		for i in 0 .. n {
			if j > 0 {
				g.trik(at(i, j), at(i + 1, j), at(i, j + 1), col, k)
			}
			if j < m - 1 {
				g.trik(at(i + 1, j), at(i + 1, j + 1), at(i, j + 1), col, k)
			}
		}
	}
}

fn (mut g Geo) disc(y f32, r f32, n int, col int) {
	for i in 0 .. n {
		a := f32(i) / f32(n) * tau
		b := f32(i + 1) / f32(n) * tau
		g.tri(v3(0, y, 0), v3(cs(a) * r, y, sn(a) * r), v3(cs(b) * r, y, sn(b) * r), col)
	}
}

fn (g &Geo) model(name string) &model3d.Model {
	mut m := &model3d.Model{
		name:   name
		meshes: [g.d]
	}
	m.compute_bounds()
	return m
}
