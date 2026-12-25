module main

import os
import velo.app
import velo.core
import velo.render3d

// Hamster Tuyet (Snow Hamster) — a slingshot snowball game written for the Velo engine.
// Drag the hamster ball back in the sling, release to launch, steer left/right while it
// rolls downhill smashing snowmen and fences for coins, then STOP the Coin Rush wheel.
//   velo run webgl     (browser / phone)
//   velo build webgl   (build/webgl — upload as is)
fn main() {
	mut game := app.new(
		title:      'Hamster Tuyet'
		assets_dir: os.join_path(os.dir(@FILE), 'assets')
		scene:      'scenes/main.scene'
		width:      720
		height:     1280
		scale_mode: 'expand'
		app_id:     'hamster-tuyet'
		background: core.rgba(135, 200, 245, 255)
	) or {
		eprintln(err)
		exit(1)
	}
	render3d.install(mut game) // 3D components (Transform3D, MeshRenderer3D, Camera3D, ...) + the 3D pass
	game.registry.register[GameController]()
	game.run()
}
