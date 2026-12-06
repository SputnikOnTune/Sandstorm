class_name HealthBar
extends MeshInstance3D
## A small health bar that floats over a big enemy and always faces the camera.
## It only shows while the enemy is within reach of the player's auto-gun
## (decided 2026-12-06: bars far down the road were clutter).
## One quad with a shader: dark back, coloured fill (green → yellow → red), thin
## border. It's drawn over the fog so it stays readable in the sandstorm.

const SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never, shadows_disabled;
uniform float fill : hint_range(0.0, 1.0) = 1.0;
uniform float flash = 0.0;
uniform vec2 px = vec2(0.02, 0.12);   // border thickness in UV units (x, y)

void vertex() {
	// Billboard: keep the node's position and scale, face the camera.
	mat4 m = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	// Grow with distance so it never shrinks below a readable size on screen.
	float dist = length((VIEW_MATRIX * MODEL_MATRIX[3]).xyz);
	float grow = max(1.0, dist / 18.0);
	m = m * mat4(vec4(length(MODEL_MATRIX[0].xyz) * grow, 0, 0, 0), vec4(0, length(MODEL_MATRIX[1].xyz) * grow, 0, 0), vec4(0, 0, 1, 0), vec4(0, 0, 0, 1));
	MODELVIEW_MATRIX = VIEW_MATRIX * m;
}

void fragment() {
	vec2 uv = UV;
	bool border = uv.x < px.x || uv.x > 1.0 - px.x || uv.y < px.y || uv.y > 1.0 - px.y;
	vec3 col;
	if (border) {
		col = vec3(0.08, 0.06, 0.05);
	} else if ((uv.x - px.x) / (1.0 - 2.0 * px.x) <= fill) {
		vec3 good = vec3(0.35, 0.85, 0.25);
		vec3 mid = vec3(0.95, 0.8, 0.2);
		vec3 bad = vec3(0.95, 0.2, 0.15);
		col = fill > 0.5 ? mix(mid, good, (fill - 0.5) * 2.0) : mix(bad, mid, fill * 2.0);
		col = mix(col, vec3(1.0), flash);
	} else {
		col = vec3(0.22, 0.17, 0.14);
	}
	ALBEDO = col;
	ALPHA = 0.92;
}
"""

static var _shader: Shader

var _mat: ShaderMaterial
var _shown_fill: float = 1.0
var _flash: float = 0.0
## Set when the enemy is wrecked: never shown again.
var gone: bool = false
var _car: Car = null


## `width` in metres; the bar is 1/8 as tall.
func setup(width: float) -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	mesh = quad
	scale = Vector3(width, maxf(0.18, width * 0.14), 1.0)
	_mat = ShaderMaterial.new()
	_mat.shader = _shader
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sorting_offset = 10.0   # draw after the dust and smoke around it


## Within the player's auto-gun range (no player car, e.g. in the test arena: always).
func _in_reach() -> bool:
	if _car == null or not is_instance_valid(_car):
		_car = get_tree().get_first_node_in_group("player_car") as Car
		if _car == null:
			return true
	var reach: float = _car.weapons.gun_range if _car.weapons != null else 60.0
	return (get_parent() as Node3D).global_position.distance_to(_car.model.global_position) <= reach


func set_fill(share: float) -> void:
	share = clampf(share, 0.0, 1.0)
	if share < _shown_fill:
		_flash = 1.0
	_shown_fill = share
	_mat.set_shader_parameter("fill", share)


func _process(delta: float) -> void:
	visible = not gone and _in_reach()
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta * 6.0)
		_mat.set_shader_parameter("flash", _flash)
