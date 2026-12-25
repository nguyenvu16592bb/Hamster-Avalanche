module main

import velo.model3d

// GFX pass (local): segment giam o vat nho/xa (xu, len, mai nha, cay, nui...), mat/hero giu nguyen.
// Mo hinh nguyen ban "Ban Suong": moi vat la MOT mesh low-poly to bang bang mau,
// nen nhe hon nhieu so voi ghep tu hang chuc node. Mat truoc cua vat huong ve -z (phia camera).


// dome: chop mai tron (nua khoi cau det) voi mep day.
fn dome(mut g Geo, y f32, rx f32, h f32, rz f32, n int, rows int, cols []int) {
	k := v3(0, y, 0)
	for j in 0 .. rows {
		a := f32(j) / f32(rows) * tau / 4
		b := f32(j + 1) / f32(rows) * tau / 4
		for i in 0 .. n {
			t := (f32(i) + f32(j % 2) * 0.5) / f32(n) * tau
			u := t + tau / f32(n)
			g.quadk(v3(cs(a) * rx * cs(t), y + sn(a) * h, cs(a) * rz * sn(t)), v3(cs(a) * rx * cs(u), y +
				sn(a) * h, cs(a) * rz * sn(u)), v3(cs(b) * rx * cs(u), y + sn(b) * h, cs(b) * rz * sn(u)),
				v3(cs(b) * rx * cs(t), y + sn(b) * h, cs(b) * rz * sn(t)), cols[(i + j) % cols.len], k)
		}
	}
}

// nha trinh tuong: tuong dat day, mai ra tron nhu cay nam, phu suong
fn house_model(world int) &model3d.Model {
	mut g := Geo{}
	g.cone(0, 0, 0, 2.7, 2.6, 0.5, 8, m_da1)
	g.push(v3(0, 0, 0), v3(0, 22.5, 0), 1)
	g.cone(0, 0.45, 0, 2.55, 2.25, 2.1, 8, m_dat1)
	g.cone(0, 1.45, 0, 2.42, 2.38, 0.14, 8, m_dat3)
	g.pop()
	dome(mut g, 2.3, 3.5, 2.6, 3.5, 10, 3, [m_ra1, m_ra2, m_ra3])
	g.cone(0, 2.08, 0, 3.3, 3.55, 0.28, 10, m_ra2)
	dome(mut g, 3.45, 3.05, 1.72, 3.05, 10, 3, if world == 2 { [m_tuyet2, m_bang3] } else { [
		m_tuyet, m_tuyet2] })
	g.cone(0, 5.05, 0, 0.35, 0.16, 0.5, 7, m_ra3)
	// cua go, hai o cua so tron am den
	g.box(0, 1.2, -2.3, 1.15, 1.75, 0.25, m_go1)
	g.box(0, 1.15, -2.44, 0.9, 1.5, 0.08, m_go2)
	g.ball(0.3, 1.15, -2.5, 0.07, 0.07, 0.07, 5, m_vang)
	for s in [f32(-1), f32(1)] {
		g.push(v3(s * 1.45, 1.55, -1.82), v3(-90, 0, 0), 1)
		g.pop()
		g.box(s * 1.42, 1.5, -1.88, 0.8, 0.8, 0.22, m_go1)
		g.box(s * 1.42, 1.5, -2.0, 0.6, 0.6, 0.08, m_cua)
		g.box(s * 1.42, 1.5, -2.05, 0.06, 0.6, 0.04, m_go1)
		// chum ngo phoi duoi hien
		for i in 0 .. 3 {
			g.ball(s * (0.75 + f32(i) * 0.22), 1.95 - f32(i % 2) * 0.12, -2.4, 0.09, 0.24, 0.09, 4, m_vang2)
		}
	}
	// dong cui
	for i in 0 .. 6 {
		g.push(v3(2.6, 0.25 + f32(i / 3) * 0.36, -1 + f32(i % 3) * 0.4), v3(0, 0, 90), 1)
		g.cone(0, -0.6, 0, 0.18, 0.18, 1.2, 5, if i % 2 == 0 { m_go2 } else { m_go1 })
		g.pop()
	}
	return g.model('nha${world}')
}

// kind 0: cay man no hoa; kind 1: bui thong tron phu suong
fn tree_model(world int, kind int) &model3d.Model {
	mut g := Geo{}
	mut r := Rng{
		s: 311 + world * 977 + kind * 131
	}
	if kind == 0 {
		c := match world {
			1 { [m_tuyet, m_hoa2, m_tuyet2] }
			2 { [m_dem1, m_dem2, m_bang2] }
			else { [m_hoa1, m_hoa2, m_hoa3] }
		}
		mut x, mut y := f32(0), f32(0)
		for i in 0 .. 4 {
			g.push(v3(x, y, 0), v3(0, 0, if i % 2 == 0 { f32(14) } else { f32(-16) }), 1)
			g.cone(0, 0, 0, 0.3 - f32(i) * 0.05, 0.25 - f32(i) * 0.05, 0.85, 6, m_go3)
			g.pop()
			x += if i % 2 == 0 { f32(-0.2) } else { f32(0.23) }
			y += 0.8
		}
		for i in 0 .. 5 {
			a := f32(i) * 72 + 20
			g.push(v3(0, 1.9 + f32(i % 2) * 0.5, 0), v3(0, a, 0), 1)
			g.push(v3(0, 0, 0), v3(0, 0, -58), 1)
			g.cone(0, 0, 0, 0.13, 0.06, 1.7, 5, m_go3)
			g.pop()
			g.ball(1.45, 1.1, 0, 0.85 + r.f() * 0.25, 0.62, 0.8, 6, c[i % 3])
			g.ball(1.15, 1.62, 0.2, 0.5, 0.34, 0.5, 5, if i % 2 == 0 { m_tuyet } else { c[1] })
			g.pop()
		}
		g.ball(0, 3.75, 0, 1.05, 0.8, 1.05, 7, c[0])
		g.ball(0.1, 4.35, 0, 0.7, 0.38, 0.7, 6, m_tuyet)
		for _ in 0 .. 12 {
			g.push(v3((r.f() - 0.5) * 4, 0.03, (r.f() - 0.5) * 4), v3(0, r.f() * 360, 0), 1)
			g.disc(0, 0.11, 5, c[0])
			g.pop()
		}
	} else {
		c := if world == 2 { m_dem1 } else { m_thong1 }
		d := if world == 2 { m_dem2 } else { m_thong2 }
		g.cone(0, 0, 0, 0.28, 0.22, 1, 7, m_go1)
		for i in 0 .. 4 {
			f := f32(i)
			w := 1.5 - f * 0.31
			g.ball(sn(f * 2.1) * 0.16, 1.35 + f * 0.92, cs(f * 2.1) * 0.16, w, 0.78 - f * 0.07, w, 8, if i % 2 == 0 { c } else { d })
			g.ball(sn(f * 2.1) * 0.16 + 0.1, 1.72 + f * 0.92, cs(f * 2.1) * 0.16, w * 0.8, 0.45 - f * 0.04,
				w * 0.8, 8, if i % 2 == 0 { m_tuyet } else { m_tuyet2 })
		}
	}
	return g.model('cay${world}_${kind}')
}

// nui da tai meo: cum cot da voi dung dung, dinh tron phu suong
fn mountain_model(world int) &model3d.Model {
	mut g := Geo{}
	c := if world == 2 { [m_nuid1, m_nuid2, m_nuid3] } else if world == 1 { [m_nui1, m_nui2, m_nui3] } else { [
		m_nui1, m_nui4, m_nui2] }
	xs := [f32(0), -7.5, 7, -13, 12.5, 2.5]
	hs := [f32(17), 12, 13.5, 7, 8, 9]
	for i in 0 .. 6 {
		h := hs[i]
		w := 3.4 + f32(i % 3) * 0.9
		z := f32(i % 2) * 3 - if i == 5 { f32(5) } else { f32(0) }
		g.push(v3(xs[i], 0, z), v3(0, f32(i) * 31, f32(i % 3 - 1) * 3), 1)
		g.cone(0, -2, 0, w * 1.45, w * 1.12, h * 0.45 + 2, 7, c[i % 3])
		g.cone(0, h * 0.45, 0, w * 1.12, w * 0.92, h * 0.35, 7, c[(i + 1) % 3])
		g.ball(0, h * 0.8, 0, w * 0.95, h * 0.17, w * 0.95, 7, c[i % 3])
		g.ball(0, h * 0.89, 0, w * 0.76, h * 0.115, w * 0.76, 7, if world == 2 { m_tuyet2 } else { m_tuyet })
		g.pop()
	}
	return g.model('nui${world}')
}

// day co tho cam va den long giay cang ngang duong
fn banner_model() &model3d.Model {
	mut g := Geo{}
	for s in [f32(-1), f32(1)] {
		g.push(v3(s * 9, 0, 0), v3(0, 0, s * -4), 1)
		for i in 0 .. 5 {
			g.cone(0, f32(i) * 1.7, 0, 0.19 - f32(i) * 0.02, 0.17 - f32(i) * 0.02, 1.62, 6, if i % 2 == 0 { m_tre1 } else { m_tre2 })
		}
		g.pop()
		g.cone(s * 9, 0, 0, 1, 0.7, 0.55, 7, m_da2)
	}
	n := 18
	fc := [m_cham, m_do, m_vang, m_la, m_cam]
	for i in 0 .. n {
		a, b := f32(i) / f32(n) * 2 - 1, f32(i + 1) / f32(n) * 2 - 1
		ya, yb := 6.2 + a * a * 2, 6.2 + b * b * 2
		xa, xb := a * 9.4, b * 9.4
		g.quad(v3(xa, ya, -0.04), v3(xb, yb, -0.04), v3(xb, yb, 0.04), v3(xa, ya, 0.04), m_go3)
		k := v3((xa + xb) / 2, 7, 9)
		if i % 3 == 1 {
			m := (xa + xb) / 2
			g.ball(m, (ya + yb) / 2 - 0.65, 0, 0.42, 0.5, 0.42, 6, if i % 2 == 0 { m_cua2 } else { m_do })
			g.cone(m, (ya + yb) / 2 - 1.5, 0, 0.1, 0.03, 0.4, 5, m_vang)
		} else {
			g.quadk(v3(xa + 0.1, ya, 0), v3(xb - 0.1, yb, 0), v3(xb - 0.1, yb - 0.75, 0), v3(xa + 0.1, ya - 0.75, 0),
				fc[i % 5], k)
			g.trik(v3(xa + 0.1, ya - 0.75, 0), v3(xb - 0.1, yb - 0.75, 0), v3((xa + xb) / 2, (ya + yb) / 2 - 1.2, 0),
				fc[(i + 2) % 5], k)
		}
	}
	return g.model('co')
}

// ong rom: cay rom tuyet doi non, vat can de pha
fn straw_model() &model3d.Model {
	mut g := Geo{}
	g.cone(0, 0, 0, 0.72, 0.85, 0.7, 8, m_rom1)
	g.cone(0, 0.7, 0, 0.85, 0.42, 0.9, 8, m_rom2)
	g.cone(0, 0.62, 0, 0.89, 0.89, 0.13, 8, m_do)
	g.cone(0, 1.5, 0, 0.42, 0.36, 0.42, 8, m_rom1)
	g.cone(0, 1.85, 0, 0.95, 0.02, 0.52, 10, m_long1)
	g.cone(0, 2.05, 0, 0.6, 0, 0.36, 10, m_tuyet)
	for s in [f32(-1), f32(1)] {
		g.ball(s * 0.17, 1.72, -0.38, 0.07, 0.09, 0.05, 5, m_den)
		g.push(v3(s * 0.55, 1.2, 0), v3(0, 0, -s * 62), 1)
		g.cone(0, 0, 0, 0.12, 0.2, 0.7, 6, m_rom3)
		g.pop()
	}
	g.box(0, 1.57, -0.4, 0.2, 0.05, 0.05, m_go1)
	return g.model('rom')
}

// phen tre dan
fn fence_model() &model3d.Model {
	mut g := Geo{}
	for i in 0 .. 5 {
		x := f32(i) * 0.65 - 1.3
		g.cone(x, 0, 0, 0.09, 0.08, 1.35 + f32(i % 2) * 0.16, 5, m_tre2)
		g.ball(x, 1.4 + f32(i % 2) * 0.16, 0, 0.15, 0.09, 0.15, 5, m_tuyet)
	}
	for j in 0 .. 3 {
		for i in 0 .. 4 {
			z := if (i + j) % 2 == 0 { f32(-0.1) } else { f32(0.1) }
			g.box(f32(i) * 0.65 - 0.975, 0.32 + f32(j) * 0.37, z, 0.7, 0.24, 0.05, if (i + j) % 2 == 0 {
				m_tre1
			} else {
				m_tre3
			})
		}
	}
	return g.model('phen')
}

// lon ban quang khan
fn pig_model() &model3d.Model {
	mut g := Geo{}
	g.ball(0, 0.62, 0.15, 0.5, 0.48, 0.68, 8, m_lon1)
	g.ball(0, 0.78, -0.45, 0.38, 0.37, 0.36, 8, m_lon1)
	g.push(v3(0, 0.7, -0.74), v3(-90, 0, 0), 1)
	g.cone(0, 0, 0, 0.18, 0.16, 0.16, 8, m_mui)
	g.pop()
	for s in [f32(-1), f32(1)] {
		g.ball(s * 0.07, 0.7, -0.91, 0.03, 0.045, 0.02, 4, m_den)
		g.ball(s * 0.17, 0.9, -0.74, 0.06, 0.07, 0.04, 6, m_trang)
		g.ball(s * 0.17, 0.9, -0.775, 0.035, 0.045, 0.02, 5, m_den)
		g.push(v3(s * 0.25, 1.05, -0.42), v3(-20, 0, -s * 35), 1)
		g.cone(0, 0, 0, 0.14, 0, 0.3, 4, m_lon2)
		g.pop()
		for z in [f32(-0.2), f32(0.5)] {
			g.cone(s * 0.27, 0, z, 0.1, 0.13, 0.35, 6, m_mui)
		}
	}
	g.push(v3(0, 0.7, -0.22), v3(78, 0, 0), 1)
	g.cone(0, -0.09, 0, 0.47, 0.47, 0.18, 9, m_cham2)
	g.cone(0, -0.03, 0, 0.49, 0.49, 0.06, 9, m_vang)
	g.pop()
	g.push(v3(0, 0.8, 0.8), v3(45, 0, 20), 1)
	g.cone(0, 0, 0, 0.05, 0.02, 0.28, 5, m_mui)
	g.pop()
	return g.model('lon')
}

// cum bang nhon
fn ice_model() &model3d.Model {
	mut g := Geo{}
	hs := [f32(1.7), 1.1, 1.25, 0.8, 0.9]
	for i in 0 .. 5 {
		a := f32(i) * 1.35
		d := if i == 0 { f32(0) } else { f32(0.48) }
		g.push(v3(cs(a) * d, -0.1, sn(a) * d), v3(sn(a) * d * 45, f32(i) * 25, -cs(a) * d * 45), 1)
		w := 0.3 + hs[i] * 0.1
		g.cone(0, 0, 0, w, w * 1.1, hs[i] * 0.65, 6, if i % 2 == 0 { m_bang2 } else { m_bang1 })
		g.cone(0, hs[i] * 0.65, 0, w * 1.1, 0, hs[i] * 0.45, 6, if i % 2 == 0 { m_bang1 } else { m_bang3 })
		g.pop()
	}
	g.ball(0, 0.03, 0, 1.05, 0.26, 0.95, 8, m_tuyet)
	return g.model('bang')
}

// dong bac hoa nam canh
fn coin_model() &model3d.Model {
	mut g := Geo{}
	for i in 0 .. 5 {
		a := f32(i) / 5 * tau + 0.3
		g.ball(cs(a) * 0.21, sn(a) * 0.21, 0, 0.17, 0.17, 0.075, 5, if i % 2 == 0 { m_vang } else { m_vang2 })
	}
	g.ball(0, 0, 0, 0.17, 0.17, 0.13, 6, m_cam)
	return g.model('xu')
}

// gui may dung cam
fn basket_model() &model3d.Model {
	mut g := Geo{}
	for j in 0 .. 4 {
		r0 := 0.34 + f32(j) * 0.06
		g.cone(0, f32(j) * 0.22, 0, r0, r0 + 0.06, 0.22, 8, if j % 2 == 0 { m_ra1 } else { m_go2 })
	}
	g.cone(0, 0.86, 0, 0.62, 0.62, 0.1, 8, m_do)
	for i in 0 .. 6 {
		a := f32(i) / 5 * tau
		d := if i == 5 { f32(0) } else { f32(0.31) }
		g.ball(cs(a) * d, 1.02 + if i == 5 { f32(0.16) } else { f32(0) }, sn(a) * d, 0.2, 0.19, 0.2, 6, if i % 2 == 0 { m_cam } else { m_vang2 })
	}
	g.push(v3(0, 1.3, 0), v3(0, 20, 40), 1)
	g.ball(0.12, 0.04, 0, 0.16, 0.03, 0.08, 6, m_la)
	g.pop()
	return g.model('gui')
}

// hamster long xam kem, mu len, mat huong ve camera
fn hamster_model() &model3d.Model {
	mut g := Geo{}
	g.ball(0, 0.02, 0, 0.43, 0.42, 0.42, 10, m_long2)
	g.ball(0, -0.06, -0.1, 0.36, 0.33, 0.36, 9, m_long1)
	g.ball(0, 0.04, -0.4, 0.1, 0.075, 0.07, 7, m_trang)
	g.ball(0, 0.09, -0.46, 0.05, 0.035, 0.035, 6, m_hong)
	for s in [f32(-1), f32(1)] {
		g.ball(s * 0.16, 0.15, -0.36, 0.062, 0.075, 0.045, 7, m_den)
		g.ball(s * 0.145, 0.18, -0.398, 0.02, 0.024, 0.014, 4, m_trang)
		g.ball(s * 0.25, 0.02, -0.33, 0.1, 0.085, 0.07, 7, m_long1)
		g.ball(s * 0.27, 0.05, -0.375, 0.05, 0.03, 0.03, 5, m_hong)
		g.ball(s * 0.34, 0.3, -0.02, 0.1, 0.12, 0.05, 7, m_long3)
		g.ball(s * 0.34, 0.3, -0.055, 0.06, 0.075, 0.03, 6, m_hong)
		g.ball(s * 0.13, -0.19, -0.38, 0.065, 0.05, 0.075, 6, m_hong)
	}
	// mu len soc cham do co qua bong
	for j in 0 .. 3 {
		w := [f32(0.33), 0.29, 0.2, 0.06]
		g.cone(0, 0.3 + f32(j) * 0.1, 0, w[j], w[j + 1], 0.1, 9, if j % 2 == 0 { m_cham2 } else { m_do })
	}
	g.cone(0, 0.25, 0, 0.36, 0.36, 0.09, 9, m_tuyet)
	g.ball(0, 0.66, 0, 0.1, 0.1, 0.1, 6, m_vang)
	return g.model('hamster')
}

// cuon len: cac vong soi len quan quanh hamster (to mau theo skin)
fn yarn_model() &model3d.Model {
	mut g := Geo{}
	for b in 0 .. 5 {
		rot := [v3(0, 0, 0), v3(0, 0, 62), v3(0, 0, -62), v3(90, 0, 28), v3(90, 0, -28)][b]
		g.push(v3(0, 0, 0), rot, 1)
		n := 16
		for l in 0 .. 2 {
			off := f32(l) * 0.075 - 0.0375
			for i in 0 .. n {
				a, c := f32(i) / f32(n) * tau, f32(i + 1) / f32(n) * tau
				k := v3((cs(a) + cs(c)) * 0.255, off, (sn(a) + sn(c)) * 0.255)
				r0, r1 := f32(0.49), f32(0.535)
				col := if (i + l) % 2 == 0 { m_trang } else { m_tuyet2 }
				p0, p1 := v3(cs(a) * r0, off - 0.035, sn(a) * r0), v3(cs(c) * r0, off - 0.035, sn(c) * r0)
				q0, q1 := v3(cs(a) * r1, off, sn(a) * r1), v3(cs(c) * r1, off, sn(c) * r1)
				s0, s1 := v3(cs(a) * r0, off + 0.035, sn(a) * r0), v3(cs(c) * r0, off + 0.035, sn(c) * r0)
				g.quadk(p0, p1, q1, q0, col, k)
				g.quadk(q0, q1, s1, s0, col, k)
				g.quadk(p0, p1, s1, s0, col, v3(k.x * 3, k.y, k.z * 3))
			}
		}
		g.pop()
	}
	return g.model('len')
}

// hai tru da xep doi den da, noi buoc dai tho cam
fn sling_model() &model3d.Model {
	mut g := Geo{}
	for s in [f32(-1), f32(1)] {
		for j in 0 .. 5 {
			w := 0.62 - f32(j) * 0.07
			g.push(v3(s * 2.6 + sn(f32(j) * 2) * 0.05, f32(j) * 0.34, 2.2), v3(0, f32(j) * 37, 0), 1)
			g.cone(0, 0, 0, w, w * 0.92, 0.33, 6, [m_da1, m_da2, m_da3][j % 3])
			g.pop()
		}
		g.cone(s * 2.6, 1.42, 2.2, 0.42, 0.42, 0.26, 8, m_cham)
		g.cone(s * 2.6, 1.5, 2.2, 0.44, 0.44, 0.09, 8, m_vang)
		g.box(s * 2.6, 2.0, 2.2, 0.42, 0.5, 0.42, m_cua)
		g.cone(s * 2.6, 2.24, 2.2, 0.56, 0.1, 0.34, 4, m_da3)
		g.ball(s * 2.6, 2.6, 2.2, 0.15, 0.1, 0.15, 6, m_tuyet)
		g.ball(s * 2.6, 0.04, 2.2, 1, 0.2, 1, 8, m_tuyet)
	}
	return g.model('gian')
}

// rem cuc quang uon luon; row 0..3 tu mep duoi len tren (moi hang mo dan)
fn aurora_model(row int) &model3d.Model {
	mut g := Geo{}
	k := v3(0, 0, 900)
	h := f32(3.6)
	for i in 0 .. 32 {
		a, b := f32(i) / 32, f32(i + 1) / 32
		xa, xb := a * 150 - 75, b * 150 - 75
		za, zb := sn(a * 13) * 7, sn(b * 13) * 7
		ya := sn(a * 9) * 3 + sn(a * 23) * 1.2 + f32(row) * h
		yb := sn(b * 9) * 3 + sn(b * 23) * 1.2 + f32(row) * h
		g.quadk(v3(xa, ya, za), v3(xb, yb, zb), v3(xb, yb + h, zb), v3(xa, ya + h, za), m_trang, k)
	}
	return g.model('cucquang${row}')
}

// vach dich: tam tho cam trai ngang duong, hai coc tre treo chieng
fn finish_model() &model3d.Model {
	mut g := Geo{}
	for i in 0 .. 16 {
		x := f32(i) * 0.82 - 6.15
		g.box(x, 0.02, 0, 0.82, 0.05, 1.9, if i % 2 == 0 { m_cham } else { m_cham2 })
		// hoa van qua tram
		c := [m_vang, m_do, m_trang, m_la][i % 4]
		g.quad(v3(x - 0.34, 0.06, 0), v3(x, 0.06, -0.62), v3(x + 0.34, 0.06, 0), v3(x, 0.06, 0.62), c)
		g.quad(v3(x - 0.15, 0.08, 0), v3(x, 0.08, -0.27), v3(x + 0.15, 0.08, 0), v3(x, 0.08, 0.27), m_cham)
	}
	for z in [f32(-0.98), f32(0.98)] {
		g.box(0, 0.04, z, 13.2, 0.07, 0.16, m_do)
	}
	for s in [f32(-1), f32(1)] {
		for i in 0 .. 3 {
			g.cone(s * 6.9, f32(i) * 1.05, 0, 0.17, 0.14, 1, 7, if i % 2 == 0 { m_tre1 } else { m_tre2 })
		}
		g.box(s * 6.35, 3.05, 0, 1.5, 0.13, 0.13, m_go1)
		g.push(v3(s * 5.95, 2.25, 0), v3(90, 0, 0), 1)
		g.cone(0, -0.08, 0, 0.62, 0.62, 0.16, 10, m_vang2)
		g.ball(0, 0, 0, 0.2, 0.17, 0.2, 6, m_vang)
		g.pop()
		g.ball(s * 6.9, 0.05, 0, 0.7, 0.24, 0.7, 7, m_tuyet)
	}
	return g.model('dich')
}

// moc ky luc: hai chong da cam co duoi nheo
fn record_model() &model3d.Model {
	mut g := Geo{}
	for s in [f32(-1), f32(1)] {
		for j in 0 .. 3 {
			w := 0.55 - f32(j) * 0.12
			g.ball(s * 6.7, 0.2 + f32(j) * 0.36, 0, w, 0.24, w, 7, [m_da1, m_da2, m_da3][j])
		}
		g.cone(s * 6.7, 0.9, 0, 0.06, 0.05, 2.1, 6, m_tre2)
		k := v3(s * 5, 2, 5)
		g.trik(v3(s * 6.7, 2.95, 0), v3(s * 6.7, 2.1, 0), v3(s * 4.9, 2.65, 0), m_cam, k)
		g.trik(v3(s * 6.7, 2.75, -0.02), v3(s * 6.7, 2.3, -0.02), v3(s * 5.7, 2.55, -0.02), m_vang, k)
	}
	for i in 0 .. 13 {
		g.push(v3(f32(i) - 6, 0.05, 0), v3(0, 45, 0), 1)
		g.box(0, 0, 0, 0.3, 0.05, 0.3, m_cam)
		g.pop()
	}
	return g.model('kyluc')
}

// cham ngam huong phong
fn dot_model() &model3d.Model {
	mut g := Geo{}
	g.disc(0, 0.24, 10, m_do)
	return g.model('cham')
}

// doc tre: tam phen nghieng de bong bay len
fn ramp_model() &model3d.Model {
	mut g := Geo{}
	for i in 0 .. 7 {
		x := f32(i) * 0.46 - 1.38
		c := if i % 2 == 0 { m_tre1 } else { m_tre3 }
		k := v3(x, -1, 0)
		g.quadk(v3(x - 0.22, 0.04, -1.5), v3(x + 0.22, 0.04, -1.5), v3(x + 0.22, 1.05, 1.3), v3(x - 0.22, 1.05, 1.3), c, k)
	}
	for j in 0 .. 3 {
		f := f32(j) * 0.42 + 0.08
		g.box(0, 0.1 + f * 1.01, -1.5 + f * 2.8, 3.3, 0.08, 0.16, m_do)
	}
	for s in [f32(-1), f32(1)] {
		g.cone(s * 1.45, 0, 1.25, 0.12, 0.1, 1.15, 6, m_tre2)
		g.ball(s * 1.45, 1.2, 1.25, 0.17, 0.12, 0.17, 6, m_tuyet)
	}
	return g.model('doc')
}

// den nho bay quanh bong: moi den la mot lan che cho
fn guard_model() &model3d.Model {
	mut g := Geo{}
	g.ball(0, 0, 0, 0.13, 0.16, 0.13, 6, m_cua2)
	g.cone(0, 0.13, 0, 0.09, 0.05, 0.06, 6, m_do)
	g.cone(0, -0.3, 0, 0.02, 0.05, 0.15, 5, m_do)
	return g.model('den')
}

// vet bang tron: lan qua duoc day them da
fn slick_model() &model3d.Model {
	mut g := Geo{}
	for i in 0 .. 5 {
		z := f32(i) * 1.5 - 3
		g.push(v3(sn(f32(i) * 1.9) * 0.18, 0.02 + f32(i % 2) * 0.006, z), v3(0, f32(i) * 33, 0), 1)
		g.disc(0.01, 1.35, 9, if i % 2 == 0 { m_bang3 } else { m_bang1 })
		g.pop()
		g.push(v3(sn(f32(i) * 2.3) * 0.5, 0.05, z), v3(0, 24, 0), 1)
		g.quad(v3(-0.05, 0, -0.5), v3(0.05, 0, -0.5), v3(0.05, 0, 0.5), v3(-0.05, 0, 0.5), m_trang)
		g.pop()
	}
	return g.model('bangtron')
}
