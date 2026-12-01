extends StaticBody3D
## A cracked limb segment. Stand on it too long and it splits, shakes and drops into the void.
## It grows back after a while so the route can be tried again.

var stress := 0.0
var state := 0              ## 0 solid, 1 cracking, 2 fallen
var t := 0.0
var home: Transform3D
var mesh: MeshInstance3D
var shape: CollisionShape3D

const HOLD := 1.1
const SHAKE := 0.7
const REGROW := 14.0


func _ready() -> void:
	home = transform
	add_to_group("branch")


func _physics_process(delta: float) -> void:
	match state:
		0:
			var on: bool = G.player != null and G.player.floor_collider() == self
			if on:
				stress += delta
				if stress > HOLD:
					state = 1
					t = 0.0
					G.toast("Crack!", Color(1.0, 0.7, 0.4))
					G.sound("crack", global_position, 2.0)
			else:
				stress = max(stress - delta * 0.5, 0.0)
			if stress > 0.2:
				var j := stress * 0.02
				transform.origin = home.origin + Vector3(randf_range(-j, j), randf_range(-j, j), 0)
		1:
			t += delta
			var j := 0.05 + t * 0.06
			transform.origin = home.origin + Vector3(randf_range(-j, j), -t * 0.15, randf_range(-j, j))
			if t > SHAKE:
				state = 2
				t = 0.0
				shape.disabled = true
		2:
			t += delta
			if t < 4.0:
				transform.origin = home.origin + Vector3(0, -9.0 * t * t, 0)
				transform.basis = home.basis.rotated(Vector3(1, 0, 0.4).normalized(), t * 0.8)
				mesh.visible = true
			else:
				mesh.visible = false
			if t > REGROW:
				state = 0
				stress = 0.0
				transform = home
				shape.disabled = false
				mesh.visible = true
