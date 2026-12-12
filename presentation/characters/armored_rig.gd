@tool
class_name ArmoredRig
extends CharacterRig
## Armoured soldier (default): the Quaternius Universal Base Characters
## "Superhero" body (CC0) as a dark undersuit, animated with the Universal
## Animation Library clips (CC0, same skeleton; rotations retargeted, pelvis
## height scaled), plus armour plates generated here
## from the skeleton's rest pose (helmet with visor, chest, pauldrons,
## gauntlets, thigh/shin plates, boots, backpack) and skinned rigidly to
## their bones in one mesh (2 surfaces: armour in the player's colour, gold
## visor). Animation: an AnimationTree layers upper-body aiming (blended by
## look pitch) and a shoot one-shot over lower-body locomotion.

const SCENE := "res://art/characters/ubc/Superhero_Male_FullBody.gltf"
const ANIM_SOURCE := "res://art/characters/ual/UAL1_Standard.glb"
const CLIPS := ["Idle", "Walk", "Jog_Fwd", "Sprint", "Crouch_Idle", "Crouch_Fwd", "Jump", "Pistol_Aim_Down",
		"Pistol_Aim_Neutral", "Pistol_Aim_Up", "Pistol_Shoot"]
const UPPER_BONES := ["spine_02", "spine_03", "neck_01", "Head", "clavicle_l", "upperarm_l", "lowerarm_l", "hand_l",
		"clavicle_r", "upperarm_r", "lowerarm_r", "hand_r"]
const LOOPING := ["Idle", "Walk", "Jog_Fwd", "Sprint", "Crouch_Idle", "Crouch_Fwd", "Jump", "Pistol_Idle",
		"Pistol_Aim_Down", "Pistol_Aim_Neutral", "Pistol_Aim_Up"]
const MAX_LEG_TWIST := deg_to_rad(35.0)
## The weapon in the right hand (hand-bone space).
const GRIP_EULER := Vector3(0.0, PI * 0.5, PI * 0.5)
const GRIP_OFFSET := Vector3(0.0, 0.08, 0.03)
const GRIP_SCALE := 2.6
## How much of the look pitch the head and upper spine follow.
const HEAD_PITCH := 0.72
const SPINE_PITCH := 0.45
## Third person: the weapon is shouldered, its handle this far from the
## right shoulder (look-direction axes: right, up, forward is -Z); the arms
## reach for it (HoldWeapon), the left hand to the model's Support marker.
const SHOULDER_TO_HANDLE := Vector3(0.01, -0.12, -0.45)
## Third person: the right elbow points out to the side, a little down and
## forward (skeleton space: the body faces +Z, its right is -X), as when
## shouldering a rifle; down and back, it folded the forearm into the torso.
const TP_RIGHT_ELBOW := Vector3(-1.0, -0.6, 0.35)
## Third person: the left elbow points out to the left and a little down
## and forward, keeping the forearm off the chest as it reaches across for
## the fore-end; down and back, it lay along the Sentinel's chest plate.
const TP_LEFT_ELBOW := Vector3(1.0, -0.5, 0.2)
## Holding a weapon the chest turns this far to the right from neutral forward
## (a bladed stance), bringing the left shoulder forward so the left hand
## reaches the fore-end without twisting the torso sideways.
const BLADE := deg_to_rad(46.0)
## A long gun comes back towards the shoulder at most this far (metres) for
## the left hand to reach its fore-end (_pull_back). Held this close in, the
## left hand reaches without; brought back, the right hand went into the
## bulkier chests. The slim characters still bring it back a little
## (_max_pull_back).
const MAX_PULL_BACK := 0.0
## Weapons held otherwise than shouldered: id -> [handle from the right
## shoulder (as SHOULDER_TO_HANDLE), chest turn]. The pistol is pushed out
## in front, both hands on it, the chest squarer.
const HOLDS := {&"mag_pistol": [Vector3(-0.08, -0.05, -0.45), deg_to_rad(14.0)]}
## Third-person weapon switch animation duration (seconds).
const SWITCH_SECONDS := 0.28
## Third-person recoil kickback (weapon back/up, pitch radians, spine pitch).
const RECOIL_KICK := Vector3(0.0, 0.018, 0.065)
const RECOIL_PITCH := 0.16
const RECOIL_TORSO_PITCH := 0.09
## Progressive weights for orienting the spine chain (lowest to chest) cleanly
## towards the aim direction, keeping subtle waist sway from locomotion.
const SPINE_WEIGHTS := [0.45, 0.78, 1.0]
## Third-person pistol support hand: wraps cleanly around the front/left of
## the right hand and grip (thumbs-forward two-handed pistol hold).
const PISTOL_SUPPORT_FINGERS := Vector3(0.85, -0.1, -0.5)
const PISTOL_SUPPORT_PALM := Vector3(0.4, 0.45, 0.8)
## Hand on the handle (_fp_hand): how far the fingers point down from the
## barrel and in across it (tan of the angles), and where the hand's palm
## centre goes relative to the handle (metres, weapon axes: right, up,
## back). Nearly level and turned in, the fingers wrap the grip's front
## below the trigger while the wrist sits low and out to the right; pointing
## down from the grip's middle, they put the wrist up in the receiver (and
## a bullpup's magazine). Slightly left of, below and behind the handle's
## middle: the knuckles close round a slim grip.
const FP_FINGER_DROP := 0.2
const FP_FINGER_IN := 0.3
const FP_PALM_AT := Vector3(-0.015, -0.005, 0.01)
## Third-person right hand on the pistol grip: seated slightly higher and
## forward so the thumb web locks behind the tang and the index finger reaches
## the trigger.
const TP_PALM_AT := Vector3(-0.005, 0.012, -0.016)
## The left hand cradling the fore-end from underneath (weapon axes): fingers
## forward and slightly across, palm facing up and into the fore-end so the
## fingers wrap up around its right side rather than sticking out past it.
const SUPPORT_FINGERS := Vector3(0.45, 0.15, -1.0)
const SUPPORT_PALM := Vector3(0.2, 1.0, 0.0)
const TP_SUPPORT_AT := Vector3(-0.005, -0.018, 0.0)
const FP_SUPPORT_AT := Vector3(0.0, -0.012, 0.0)
## The most a forearm rolls about its own axis (radians); the wrist takes
## the rest. The forearm turns whole from the elbow, so more twists the
## elbow's skin.
const MAX_FOREARM_TWIST := deg_to_rad(90.0)
## The support hand reaches at most this much of its arm's length; past it,
## it holds the weapon further back towards the handle (_within_reach)
## rather than stretching into the air in front of it.
const SUPPORT_REACH := 0.96
## First person: the top of each upper arm (this fraction, from the
## shoulder) is cut away with the body, so the stance never shows its edge.
const FP_SHOULDER_CUT := 0.4
## First person: the hands (and their fingers) are drawn this much smaller
## (_fp_hand_scale). Life-size gloves this near the eye dwarfed the weapon,
## and their fingers stood out round it.
const FP_HAND_SCALE := 0.75
## First person: the left hand cradles the fore-end from below (weapon
## axes): fingers forward and a little across, palm up and towards it, so
## from the eye the weapon hides it. Held against its side as in third
## person, the hand stood out beside the weapon.
const FP_SUPPORT_FINGERS := Vector3(0.3, 0.0, -1.0)
const FP_SUPPORT_PALM := Vector3(0.8, 0.6, 0.0)

static var _armor_cache: Dictionary = {}  ## "mesh"/"skin" built once per skeleton layout
static var _library: AnimationLibrary
static var _arms_cache: Dictionary = {}  ## source mesh instance id -> arms-only mesh

var _model: Node3D
var _skeleton: Skeleton3D
var _tree: AnimationTree
var _armor_mat := StandardMaterial3D.new()
var _visor_mat := StandardMaterial3D.new()
var _body_mat := StandardMaterial3D.new()
var _weapon_id: StringName = &""
var _weapon_node: Node3D
var _hand_scale := 1.0  ## _fp_hand_scale() once first person
var _twist: float = 0.0
var _color := Color.WHITE
var _glow: float = 0.0
var _flash: float = 0.0
var _state_name: String = ""
var _look_pitch: float = 0.0
var _move_blend := Vector2.ZERO
var _crouch_blend: float = 0.0
var _sprint_blend: float = 0.0
var _slide_blend: float = 0.0
## Procedural third-person firing recoil spring and weapon-switch transition.
var _recoil: float = 0.0
var _recoil_vel: float = 0.0
var _switch_t: float = 0.0
var _hold_offset := SHOULDER_TO_HANDLE
var _hold_blade: float = BLADE
var _hold_ready: bool = false
## The held weapon's transform in this rig's space, set by _hold_weapon.
var _weapon_local := Transform3D()
## The aim blend's vertical bounds (0 on MeshyRig: procedural spine pitch
## handles look pitch cleanly without retargeted aim-up/down distortion).
var _aim_up: float = 1.0
var _aim_down: float = -1.0
## The held weapon's Grip and Support markers (its own space).
var _grip_at := Vector3.ZERO
var _support_at := Vector3.ZERO
## Looked up once (_cache_bones), not by name every frame: the chest, its
## parent, the head, its parent, and per arm (right first) [upper arm,
## forearm, hand, upper arm's parent].
var _b_chest := -1
var _b_chest_parent := -1
var _b_spine := PackedInt32Array()  ## the chest and the two spine bones below it, lowest first
var _spine_rests: Array[Basis] = []
var _b_head := -1
var _b_head_parent := -1
var _head_rest := Basis()
var _arms: Array[PackedInt32Array] = []
## Per arm, skeleton space: [upper arm rest, forearm rest, hand rest] global
## rests, the shoulder's offset from its parent, the two bone lengths, and
## parent-relative local rest bases & bone axes for twist-free IK.
var _arm_rests: Array = []
## Animation detail (set_detail): the arms' IK, the bladed stance and the
## head levelling run only when `_ik`; the tree advances every `_anim_every`
## frames (0: never), `_anim_phase` frames apart from other characters.
var _ik := true
var _anim_every := 1
var _anim_phase := 0
var _anim_dt := 0.0
var _posed := false
var _hold: HoldWeapon


## Third person, after the clips: the arms hold the weapon rather than
## following the clips, whose two-handed pistol pose clasped both hands
## behind a rifle's grip; then the head is levelled (_level_head). One
## modifier, not two: each active one costs the skeleton a pass.
class HoldWeapon extends SkeletonModifier3D:
	var rig: ArmoredRig

	func _process_modification_with_delta(_delta: float) -> void:
		rig._hold_weapon()
		rig._level_head()


func setup(color: Color) -> void:
	_color = color
	_model = (load(SCENE) as PackedScene).instantiate()
	_model.rotation.y = PI  # faces +Z; Godot forward is -Z
	add_child(_model)
	_skeleton = _model.find_children("*", "Skeleton3D", true, false)[0]
	# Undersuit: the body, dark matte; face details sit under the helmet.
	_body_mat.albedo_color = Color(0.08, 0.09, 0.11)
	_body_mat.roughness = 0.75
	for mi: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		if mi.name in ["Eyes", "Eyebrows"]:
			mi.visible = false
		mi.material_override = _body_mat
	# Armour in the player's colour (desaturated, metallic) and a gold visor.
	_armor_mat.albedo_color = Color.from_hsv(color.h, color.s * 0.55, clampf(color.v * 0.8, 0.35, 0.85))
	_armor_mat.metallic = 0.55
	_armor_mat.roughness = 0.35
	_armor_mat.emission_enabled = true
	_armor_mat.emission = Color.WHITE
	_armor_mat.emission_energy_multiplier = 0.0
	_visor_mat.albedo_color = Color(1.0, 0.72, 0.25)
	_visor_mat.metallic = 1.0
	_visor_mat.roughness = 0.12
	_visor_mat.emission_enabled = true
	_visor_mat.emission = Color(1.0, 0.6, 0.2)
	_visor_mat.emission_energy_multiplier = 0.6
	var armor := MeshInstance3D.new()
	var built := _armor()
	armor.mesh = built.mesh
	armor.skin = built.skin
	armor.set_surface_override_material(0, _armor_mat)
	armor.set_surface_override_material(1, _visor_mat)
	_skeleton.add_child(armor)
	armor.skeleton = NodePath("..")
	_build_tree(_retargeted(_skeleton), UPPER_BONES)


# --- Armour mesh ---

func _armor() -> Dictionary:
	if _armor_cache.has("mesh"):
		return _armor_cache
	var sk := _skeleton
	var pos := func(bone: String) -> Vector3:
		return sk.get_bone_global_rest(sk.find_bone(bone)).origin
	# Model forward from the feet (heel -> ball).
	var fwd: Vector3 = ((pos.call("ball_l") - pos.call("foot_l")) * Vector3(1, 0, 1)).normalized()
	var pieces := []  ## [bone, Transform3D (skeleton space), Mesh, surface]
	var limb := func(bone: String, from: String, to: String, width: float, depth: float, frac: float, along: float, push: float) -> void:
		var a: Vector3 = pos.call(from)
		var b: Vector3 = pos.call(to)
		var axis := (b - a).normalized()
		var side := axis.cross(fwd).normalized()
		var front := side.cross(axis).normalized()
		var length := a.distance_to(b)
		# Rounded plates: a capsule squashed to the plate's width and depth.
		var cap := CapsuleMesh.new()
		cap.radius = 0.5
		cap.height = maxf(length * frac / width, 1.05)
		cap.radial_segments = 10
		cap.rings = 3
		var basis := Basis(side, axis, front).scaled(Vector3(width, width, depth))
		var center := a.lerp(b, along) + front * push
		pieces.append([bone, Transform3D(basis, center), cap, 0])
	# Torso
	var chest_c: Vector3 = pos.call("spine_03") + Vector3(0, 0.06, 0)
	var chest := SphereMesh.new()
	chest.radial_segments = 14
	chest.rings = 7
	chest.radius = 0.5
	chest.height = 1.0
	pieces.append(["spine_03", Transform3D(Basis.looking_at(-fwd).scaled(Vector3(0.54, 0.4, 0.38)), chest_c + fwd * 0.04), chest, 0])
	var collar := BoxMesh.new()
	collar.size = Vector3(0.34, 0.07, 0.27)
	pieces.append(["spine_03", Transform3D(Basis.looking_at(-fwd), chest_c + Vector3(0, 0.17, 0)), collar, 0])
	var abs_shell := SphereMesh.new()
	abs_shell.radius = 0.5
	abs_shell.height = 1.0
	abs_shell.radial_segments = 12
	abs_shell.rings = 6
	pieces.append(["spine_01", Transform3D(Basis.looking_at(-fwd).scaled(Vector3(0.36, 0.22, 0.28)), pos.call("spine_01") + fwd * 0.02), abs_shell, 0])
	var belt := CylinderMesh.new()
	belt.top_radius = 0.5
	belt.bottom_radius = 0.5
	belt.height = 1.0
	belt.radial_segments = 14
	belt.rings = 1
	pieces.append(["pelvis", Transform3D(Basis.looking_at(-fwd).scaled(Vector3(0.38, 0.08, 0.29)), pos.call("pelvis") + Vector3(0, 0.03, 0)), belt, 0])
	var cod := BoxMesh.new()
	cod.size = Vector3(0.12, 0.12, 0.06)
	pieces.append(["pelvis", Transform3D(Basis.looking_at(-fwd), pos.call("pelvis") + fwd * 0.12 - Vector3(0, 0.05, 0)), cod, 0])
	var pack := BoxMesh.new()
	pack.size = Vector3(0.32, 0.34, 0.1)
	pieces.append(["spine_03", Transform3D(Basis.looking_at(-fwd), chest_c - fwd * 0.17 - Vector3(0, 0.02, 0)), pack, 0])
	# Helmet: rounded shell and a wraparound visor.
	var head_c: Vector3 = pos.call("Head") + Vector3(0, 0.1, 0) + fwd * 0.015
	var helmet := SphereMesh.new()
	helmet.radius = 0.16
	helmet.height = 0.34
	helmet.radial_segments = 12
	helmet.rings = 6
	pieces.append(["Head", Transform3D(Basis.looking_at(-fwd).scaled(Vector3(1.0, 1.0, 1.1)), head_c), helmet, 0])
	var visor := SphereMesh.new()
	visor.radius = 0.5
	visor.height = 1.0
	visor.radial_segments = 12
	visor.rings = 6
	pieces.append(["Head", Transform3D(Basis.looking_at(-fwd).scaled(Vector3(0.25, 0.13, 0.16)), head_c + fwd * 0.1 + Vector3(0, 0.0, 0)), visor, 1])
	var jaw := BoxMesh.new()
	jaw.size = Vector3(0.17, 0.07, 0.1)
	pieces.append(["Head", Transform3D(Basis.looking_at(-fwd), head_c + fwd * 0.1 - Vector3(0, 0.08, 0)), jaw, 0])
	for s in ["l", "r"]:
		# Pauldrons sit over the shoulder joint.
		var sh: Vector3 = pos.call("upperarm_" + s)
		var pauldron := SphereMesh.new()
		pauldron.radius = 0.5
		pauldron.height = 1.0
		pauldron.radial_segments = 10
		pauldron.rings = 5
		pauldron.is_hemisphere = true
		pieces.append(["upperarm_" + s, Transform3D(Basis.looking_at(-fwd).scaled(Vector3(0.27, 0.24, 0.28)), sh + Vector3(0, 0.03, 0)), pauldron, 0])
		limb.call("upperarm_" + s, "upperarm_" + s, "lowerarm_" + s, 0.13, 0.13, 0.6, 0.55, 0.0)
		limb.call("lowerarm_" + s, "lowerarm_" + s, "hand_" + s, 0.13, 0.13, 0.7, 0.55, 0.0)
		limb.call("thigh_" + s, "thigh_" + s, "calf_" + s, 0.2, 0.2, 0.7, 0.45, 0.02)
		limb.call("calf_" + s, "calf_" + s, "foot_" + s, 0.15, 0.15, 0.62, 0.5, 0.025)
		var foot: Vector3 = pos.call("foot_" + s)
		var boot := BoxMesh.new()
		boot.size = Vector3(0.15, 0.12, 0.29)
		pieces.append(["foot_" + s, Transform3D(Basis.looking_at(-fwd), Vector3(foot.x, 0.06, foot.z) + fwd * 0.06), boot, 0])
	# One mesh, rigid weights: each piece follows its bone.
	var skin := Skin.new()
	var bind_of := {}
	var surfaces := [SurfaceTool.new(), SurfaceTool.new()]
	for st: SurfaceTool in surfaces:
		st.set_skin_weight_count(SurfaceTool.SKIN_4_WEIGHTS)
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in pieces:
		var bone: String = p[0]
		if not bind_of.has(bone):
			bind_of[bone] = skin.get_bind_count()
			skin.add_named_bind(bone, sk.get_bone_global_rest(sk.find_bone(bone)).affine_inverse())
		var arrays: Array = (p[2] as PrimitiveMesh).get_mesh_arrays()
		var xf: Transform3D = p[1]
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var st: SurfaceTool = surfaces[p[3]]
		for idx in indices:
			st.set_normal((xf.basis * normals[idx]).normalized())
			st.set_bones(PackedInt32Array([bind_of[bone], 0, 0, 0]))
			st.set_weights(PackedFloat32Array([1.0, 0.0, 0.0, 0.0]))
			st.add_vertex(xf * verts[idx])
	var mesh := ArrayMesh.new()
	for st: SurfaceTool in surfaces:
		st.index()
		st.commit(mesh)
	_armor_cache = {"mesh": mesh, "skin": skin}
	return _armor_cache


# --- Animation ---

## Layers `library` (the CLIPS, for this skeleton) in an AnimationTree; aim
## and shoot drive only `upper_bones`. Synthesizes lateral strafe and backpedal
## clips once per library so sideways movement uses a real 2D BlendSpace instead
## of twisting a forward run sideways.
func _build_tree(library: AnimationLibrary, upper_bones: Array) -> void:
	_ensure_directional_clips(library)
	var player := AnimationPlayer.new()
	_model.add_child(player)
	player.add_animation_library("", library)
	var bt := AnimationNodeBlendTree.new()
	var loco := AnimationNodeBlendSpace2D.new()
	loco.min_space = Vector2(-6.5, -6.0)
	loco.max_space = Vector2(6.5, 8.5)
	loco.sync = true
	for pt in [
		["Idle", Vector2(0.0, 0.0)],
		["Walk", Vector2(0.0, 2.0)],
		["Jog_Fwd", Vector2(0.0, 5.2)],
		["Sprint", Vector2(0.0, 8.0)],
		["Strafe_Left", Vector2(-5.2, 0.0)],
		["Strafe_Right", Vector2(5.2, 0.0)],
		["Jog_Back", Vector2(0.0, -5.0)],
	]:
		loco.add_blend_point(_clip(pt[0]), pt[1], -1, pt[0])
	bt.add_node("loco", loco)
	var loco_ts := AnimationNodeTimeScale.new()
	bt.add_node("loco_ts", loco_ts)
	bt.connect_node("loco_ts", 0, "loco")
	var crouch := AnimationNodeBlendSpace2D.new()
	crouch.min_space = Vector2(-3.5, -3.5)
	crouch.max_space = Vector2(3.5, 3.5)
	crouch.sync = true
	for pt in [
		["Crouch_Idle", Vector2(0.0, 0.0)],
		["Crouch_Fwd", Vector2(0.0, 2.6)],
		["Crouch_Left", Vector2(-2.6, 0.0)],
		["Crouch_Right", Vector2(2.6, 0.0)],
		["Crouch_Back", Vector2(0.0, -2.6)],
	]:
		crouch.add_blend_point(_clip(pt[0]), pt[1], -1, pt[0])
	bt.add_node("crouch", crouch)
	bt.add_node("air", _clip("Jump"))
	var state := AnimationNodeTransition.new()
	state.input_count = 3
	state.set_input_name(0, "ground")
	state.set_input_name(1, "crouch")
	state.set_input_name(2, "air")
	state.xfade_time = 0.15
	bt.add_node("state", state)
	bt.connect_node("state", 0, "loco_ts")
	bt.connect_node("state", 1, "crouch")
	bt.connect_node("state", 2, "air")
	var aim := AnimationNodeBlendSpace1D.new()
	aim.add_blend_point(_clip("Pistol_Aim_Down"), -1.0, -1, "down")
	aim.add_blend_point(_clip("Pistol_Aim_Neutral"), 0.0, -1, "neutral")
	aim.add_blend_point(_clip("Pistol_Aim_Up"), 1.0, -1, "up")
	bt.add_node("aim", aim)
	var upper := AnimationNodeBlend2.new()
	upper.filter_enabled = true
	var shoot := AnimationNodeOneShot.new()
	shoot.filter_enabled = true
	shoot.fadein_time = 0.03
	shoot.fadeout_time = 0.12
	var skel_path := String(_model.get_path_to(_skeleton))
	for b: String in upper_bones:
		upper.set_filter_path(NodePath(skel_path + ":" + b), true)
		shoot.set_filter_path(NodePath(skel_path + ":" + b), true)
	bt.add_node("upper", upper)
	bt.connect_node("upper", 0, "state")
	bt.connect_node("upper", 1, "aim")
	bt.add_node("shoot", shoot)
	bt.add_node("shoot_clip", _clip("Pistol_Shoot"))
	bt.connect_node("shoot", 0, "upper")
	bt.connect_node("shoot", 1, "shoot_clip")
	bt.connect_node("output", 0, "shoot")
	_tree = AnimationTree.new()
	_tree.tree_root = bt
	# Advanced by animate() (_advance), at a rate set_detail picks.
	_tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_model.add_child(_tree)
	_tree.root_node = NodePath("..")
	_tree.anim_player = _tree.get_path_to(player)
	_tree.set("parameters/upper/blend_amount", 1.0)
	_tree.active = true
	_hold = HoldWeapon.new()
	_hold.rig = self
	_skeleton.add_child(_hold)
	_skeleton.skeleton_updated.connect(_place_weapon)
	_cache_bones()


func _cache_bones() -> void:
	var sk := _skeleton
	_b_chest = sk.find_bone(_chest_bone())
	_b_chest_parent = sk.get_bone_parent(_b_chest)
	_b_spine = PackedInt32Array([_b_chest])
	for i in 2:
		var below := sk.get_bone_parent(_b_spine[0])
		if below >= 0:
			_b_spine.insert(0, below)
	_spine_rests.clear()
	for b: int in _b_spine:
		_spine_rests.append(sk.get_bone_global_rest(b).basis.orthonormalized())
	_b_head = sk.find_bone("Head")
	_b_head_parent = sk.get_bone_parent(_b_head)
	if _b_head >= 0:
		_head_rest = sk.get_bone_global_rest(_b_head).basis.orthonormalized()
	_arms.clear()
	_arm_rests.clear()
	for chain: Array in _arm_chains():
		var u := sk.find_bone(chain[0])
		var f := sk.find_bone(chain[1])
		var h := sk.find_bone(chain[2])
		_arms.append(PackedInt32Array([u, f, h, sk.get_bone_parent(u)]))
		var rests := [sk.get_bone_global_rest(u), sk.get_bone_global_rest(f), sk.get_bone_global_rest(h)]
		var ru_b: Basis = (rests[0] as Transform3D).basis.orthonormalized()
		var rf_b: Basis = (rests[1] as Transform3D).basis.orthonormalized()
		var u_axis_local := ru_b.inverse() * ((rests[1] as Transform3D).origin - (rests[0] as Transform3D).origin).normalized()
		var f_axis_local := rf_b.inverse() * ((rests[2] as Transform3D).origin - (rests[1] as Transform3D).origin).normalized()
		_arm_rests.append([rests[0], rests[1], rests[2], sk.get_bone_rest(u).origin,
				rests[0].origin.distance_to(rests[1].origin), rests[1].origin.distance_to(rests[2].origin),
				sk.get_bone_rest(u).basis.orthonormalized(), u_axis_local,
				sk.get_bone_rest(f).basis.orthonormalized(), f_axis_local])


## Animation detail, for characters far away or off screen (PlayerVisual):
## `ik` off leaves the arms and head in the clips' pose (the HoldWeapon
## modifier is off; the weapon still follows the aim); the tree advances
## every `anim_every` frames (0: paused), `phase` spreading those frames
## across characters.
func set_detail(ik: bool, anim_every: int, phase: int = 0) -> void:
	_ik = ik
	_anim_every = anim_every
	_anim_phase = phase
	if _hold != null:
		_hold.active = ik


func _advance(delta: float) -> void:
	_anim_dt += delta
	if not _tree.active or _anim_every <= 0:
		return
	if _posed and (Engine.get_process_frames() + _anim_phase) % _anim_every != 0:
		return
	_posed = true
	_tree.advance(_anim_dt)
	_anim_dt = 0.0
	if not _ik:
		_level_head()
		_hold_weapon()  # the modifier is off: keep the head level and weapon in hand
		_place_weapon()


## The animation-library clips for this body: rotations only, except the
## pelvis position, scaled to this body's hip height (keeps its proportions).
static func _retargeted(target: Skeleton3D) -> AnimationLibrary:
	if _library != null:
		return _library
	var src: Node = (load(ANIM_SOURCE) as PackedScene).instantiate()
	var src_player: AnimationPlayer = src.find_children("*", "AnimationPlayer", true, false)[0]
	var src_skel: Skeleton3D = src.find_children("*", "Skeleton3D", true, false)[0]
	var hips_src := src_skel.get_bone_global_rest(src_skel.find_bone("pelvis")).origin.y
	var hips_dst := target.get_bone_global_rest(target.find_bone("pelvis")).origin.y
	var ratio := hips_dst / maxf(hips_src, 0.01)
	_library = AnimationLibrary.new()
	for clip: String in CLIPS:
		if not src_player.has_animation(clip):
			continue
		var a: Animation = src_player.get_animation(clip).duplicate(true)
		for t in range(a.get_track_count() - 1, -1, -1):
			var type := a.track_get_type(t)
			var bone := String(a.track_get_path(t).get_concatenated_subnames())
			if type == Animation.TYPE_SCALE_3D or (type == Animation.TYPE_POSITION_3D and bone != "pelvis"):
				a.remove_track(t)
			elif type == Animation.TYPE_POSITION_3D:
				for k in a.track_get_key_count(t):
					a.track_set_key_value(t, k, (a.track_get_key_value(t, k) as Vector3) * ratio)
		if clip in LOOPING:
			a.loop_mode = Animation.LOOP_LINEAR
		_library.add_animation(clip, a)
	src.free()
	return _library


static func _clip(name: String) -> AnimationNodeAnimation:
	var a := AnimationNodeAnimation.new()
	a.animation = name
	return a


## Hips and [left, right] leg bone chains ([thigh, calf, foot, toe]) for
## synthesizing directional strafe and backpedal clips.
func _leg_bones() -> Dictionary:
	return {
		"hips": "pelvis",
		"legs": [["thigh_l", "calf_l", "foot_l", "ball_l"], ["thigh_r", "calf_r", "foot_r", "ball_r"]],
	}


## Adds lateral strafe and backpedal clips to `library` once per skeleton using
## two-bone leg IK, phase-locked with Jog_Fwd (left foot plants at phase 0,
## right foot at phase PI) so BlendSpace2D blends diagonals smoothly.
func _ensure_directional_clips(library: AnimationLibrary) -> void:
	if library.has_animation("Strafe_Left"):
		return
	var sk := _skeleton
	var skel_path := String(_model.get_path_to(sk))
	var spec := _leg_bones()
	var hips_name: String = spec["hips"]
	var hips_b := sk.find_bone(hips_name)
	if hips_b < 0:
		return
	var idle_ref: Animation = library.get_animation("Idle") if library.has_animation("Idle") else null
	var crouch_ref: Animation = library.get_animation("Crouch_Idle") if library.has_animation("Crouch_Idle") else idle_ref
	library.add_animation("Strafe_Left", _make_gait_clip(sk, skel_path, hips_name, spec["legs"], idle_ref, 1.0, false, false))
	library.add_animation("Strafe_Right", _make_gait_clip(sk, skel_path, hips_name, spec["legs"], idle_ref, -1.0, false, false))
	library.add_animation("Jog_Back", _make_gait_clip(sk, skel_path, hips_name, spec["legs"], idle_ref, 0.0, true, false))
	library.add_animation("Crouch_Left", _make_gait_clip(sk, skel_path, hips_name, spec["legs"], crouch_ref, 1.0, false, true))
	library.add_animation("Crouch_Right", _make_gait_clip(sk, skel_path, hips_name, spec["legs"], crouch_ref, -1.0, false, true))
	library.add_animation("Crouch_Back", _make_gait_clip(sk, skel_path, hips_name, spec["legs"], crouch_ref, 0.0, true, true))


## Synthesizes one looping gait clip in skeleton space (model faces +Z, model
## left is +X): `strafe_dir` = +1 left / -1 right, or `back` = true for backpedal.
static func _make_gait_clip(sk: Skeleton3D, skel_path: String, hips_name: String, legs: Array,
		ref_anim: Animation, strafe_dir: float, back: bool, crouched: bool) -> Animation:
	var length := 1.05 if crouched else (0.78 if back else 0.64)
	var frames := 24
	var out := Animation.new()
	out.length = length
	out.loop_mode = Animation.LOOP_LINEAR

	var hips_b := sk.find_bone(hips_name)
	var hips_parent := sk.get_bone_parent(hips_b)
	var hips_rest := sk.get_bone_global_rest(hips_b)
	var hips_parent_rest := sk.get_bone_global_rest(hips_parent).basis.orthonormalized() if hips_parent >= 0 else Basis.IDENTITY
	var h := maxf(hips_rest.origin.y, 0.01)

	# Copy upper-body / static reference tracks (excluding hips and legs we write).
	var driven := {hips_name: true}
	var leg_data := []
	for side_idx in 2:
		var chain: Array = legs[side_idx]
		for bn: String in chain:
			driven[bn] = true
		var u := sk.find_bone(chain[0])
		var f := sk.find_bone(chain[1])
		var a := sk.find_bone(chain[2])
		var toe := sk.find_bone(chain[3])
		var ru := sk.get_bone_global_rest(u)
		var rf := sk.get_bone_global_rest(f)
		var ra := sk.get_bone_global_rest(a)
		var ru_b := ru.basis.orthonormalized()
		var rf_b := rf.basis.orthonormalized()
		var u_axis := ru_b.inverse() * (rf.origin - ru.origin).normalized()
		var f_axis := rf_b.inverse() * (ra.origin - rf.origin).normalized()
		leg_data.append({
			"side": 1.0 if side_idx == 0 else -1.0,
			"u": u, "f": f, "a": a, "toe": toe,
			"names": chain,
			"hip_local": sk.get_bone_rest(u).origin,
			"l1": ru.origin.distance_to(rf.origin),
			"l2": rf.origin.distance_to(ra.origin),
			"rest_local_u": sk.get_bone_rest(u).basis.orthonormalized(),
			"u_axis": u_axis,
			"rest_local_f": sk.get_bone_rest(f).basis.orthonormalized(),
			"f_axis": f_axis,
			"foot_rest_origin": ra.origin,
			"foot_rest_basis": ra.basis.orthonormalized(),
			"toe_rest_rot": sk.get_bone_rest(toe).basis.orthonormalized().get_rotation_quaternion() if toe >= 0 else Quaternion.IDENTITY,
		})

	if ref_anim != null:
		for t in ref_anim.get_track_count():
			var path := ref_anim.track_get_path(t)
			var bn := String(path.get_concatenated_subnames())
			if driven.has(bn):
				continue
			if ref_anim.track_get_type(t) == Animation.TYPE_ROTATION_3D:
				var nt := out.add_track(Animation.TYPE_ROTATION_3D)
				out.track_set_path(nt, path)
				var q := ref_anim.rotation_track_interpolate(t, 0.0)
				out.rotation_track_insert_key(nt, 0.0, q)
				out.rotation_track_insert_key(nt, length, q)

	var hips_pos_tr := out.add_track(Animation.TYPE_POSITION_3D)
	out.track_set_path(hips_pos_tr, NodePath(skel_path + ":" + hips_name))
	var hips_rot_tr := out.add_track(Animation.TYPE_ROTATION_3D)
	out.track_set_path(hips_rot_tr, NodePath(skel_path + ":" + hips_name))
	var leg_tracks := []
	for ld: Dictionary in leg_data:
		var trs := []
		for bn: String in ld["names"]:
			if sk.find_bone(bn) >= 0:
				var tr := out.add_track(Animation.TYPE_ROTATION_3D)
				out.track_set_path(tr, NodePath(skel_path + ":" + bn))
				trs.append(tr)
			else:
				trs.append(-1)
		leg_tracks.append(trs)

	var stride_scale := 0.65 if crouched else 1.0
	for k in frames + 1:
		var frac := float(k) / float(frames)
		var time := length * frac
		var phi := TAU * frac
		# Athletic hip height with subtle double-frequency bounce per cycle.
		var bob := absf(sin(phi))
		var hips_y := h * (0.58 + 0.025 * bob) if crouched else h * (0.87 + 0.038 * bob)
		var hips_x := -strafe_dir * h * 0.03 * cos(phi)
		var hips_z := hips_rest.origin.z + (-h * 0.16 if crouched else (-h * 0.02 if back else 0.0))
		var hips_origin := Vector3(hips_rest.origin.x + hips_x, hips_y, hips_z)
		var hip_yaw := strafe_dir * deg_to_rad(10.0)
		var hip_pitch := deg_to_rad(22.0 if crouched else (5.0 if back else 9.0))
		var hip_roll := -strafe_dir * deg_to_rad(4.0)
		var hips_global_b := Basis(Vector3.UP, hip_yaw) * Basis(Vector3.RIGHT, hip_pitch) \
				* Basis(Vector3.BACK, hip_roll) * hips_rest.basis.orthonormalized()
		var hips_xf := Transform3D(hips_global_b, hips_origin)
		out.position_track_insert_key(hips_pos_tr, time, hips_origin)
		out.rotation_track_insert_key(hips_rot_tr, time, (hips_parent_rest.inverse() * hips_global_b).get_rotation_quaternion())

		for side_idx in 2:
			var ld: Dictionary = leg_data[side_idx]
			var trs: Array = leg_tracks[side_idx]
			var side: float = ld["side"]
			var p := phi if side_idx == 0 else (phi + PI)
			var c := cos(p)
			var swing := maxf(-sin(p), 0.0)
			var f_rest: Vector3 = ld["foot_rest_origin"]
			var target := f_rest
			if back:
				target.x = f_rest.x
				target.z = f_rest.z - h * 0.28 * stride_scale * c
				target.y = f_rest.y + h * (0.08 if crouched else 0.15) * swing
			else:
				# Side-shuffle: lead leg steps wide outward, trail leg gathers cleanly
				# toward center with slight front-back stagger so boots never cross.
				var is_lead := side * strafe_dir > 0.0
				var bias := (0.12 if is_lead else -0.02) * stride_scale
				var amp := 0.17 * stride_scale
				target.x = f_rest.x + strafe_dir * h * (bias + amp * c)
				target.z = f_rest.z + (h * 0.06 if is_lead else -h * 0.06) + h * 0.02 * sin(p)
				target.y = f_rest.y + h * (0.07 if crouched else 0.13) * swing

			var hip_pos := hips_xf * (ld["hip_local"] as Vector3)
			var l1: float = ld["l1"]
			var l2: float = ld["l2"]
			var to_target := target - hip_pos
			var d := clampf(to_target.length(), absf(l1 - l2) + 0.001, l1 + l2 - 0.001)
			var dir := to_target.normalized()
			var a_len := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
			var pole := Vector3(side * 0.25 + strafe_dir * 0.15, 0.08, 1.0).normalized()
			var bend := (pole - dir * pole.dot(dir)).normalized()
			var knee := hip_pos + dir * a_len + bend * sqrt(maxf(l1 * l1 - a_len * a_len, 0.0))
			var ankle := hip_pos + dir * d

			var base_u := hips_global_b * (ld["rest_local_u"] as Basis)
			var base_u_dir := (base_u * (ld["u_axis"] as Vector3)).normalized()
			var upper := Basis(Quaternion(base_u_dir, (knee - hip_pos).normalized())) * base_u
			out.rotation_track_insert_key(trs[0], time, (hips_global_b.inverse() * upper).get_rotation_quaternion())

			var base_f := upper * (ld["rest_local_f"] as Basis)
			var base_f_dir := (base_f * (ld["f_axis"] as Vector3)).normalized()
			var fore := Basis(Quaternion(base_f_dir, (ankle - knee).normalized())) * base_f
			out.rotation_track_insert_key(trs[1], time, (upper.inverse() * fore).get_rotation_quaternion())

			var foot_yaw := strafe_dir * deg_to_rad(12.0) + side * deg_to_rad(5.0)
			var foot_pitch := deg_to_rad(12.0) * swing
			var foot_b := Basis(Vector3.UP, foot_yaw) * Basis(Vector3.RIGHT, foot_pitch) * (ld["foot_rest_basis"] as Basis)
			out.rotation_track_insert_key(trs[2], time, (fore.inverse() * foot_b).get_rotation_quaternion())
			if trs[3] >= 0:
				out.rotation_track_insert_key(trs[3], time, ld["toe_rest_rot"])
	return out


func animate(state: PlayerSimState, delta: float, _height: float) -> void:
	var dt := minf(delta, 0.05)
	var flat := Vector3(state.velocity.x, 0.0, state.velocity.z)
	var speed := flat.length()
	var local := flat.rotated(Vector3.UP, -state.yaw)
	var sliding := state.move_state == PlayerSimState.Move.SLIDE
	var target := "ground"
	if state.move_state == PlayerSimState.Move.AIR:
		target = "air"
	elif state.stance != PlayerSimState.Stance.STAND or sliding:
		target = "crouch"
	if target != _state_name:
		_state_name = target
		_tree.set("parameters/state/transition_request", target)
	# Smooth 2D local velocity (x = right, y = forward) drives the 2D BlendSpaces
	# directly so strafing left/right and diagonals step cleanly in any direction.
	var want_move := Vector2.ZERO if sliding else Vector2(local.x, -local.z)
	_move_blend = _move_blend.lerp(want_move, minf(dt * 12.0, 1.0))
	_tree.set("parameters/loco/blend_position", _move_blend)
	var rate := clampf(speed / 5.2, 0.9, 1.25) if speed > 1.2 else 1.0
	_tree.set("parameters/loco_ts/scale", rate)
	_tree.set("parameters/crouch/blend_position", Vector2.ZERO if sliding else _move_blend)
	_tree.set("parameters/aim/blend_position", clampf(state.pitch / 1.2, _aim_down, _aim_up))
	_look_pitch = state.pitch
	_twist = 0.0
	_crouch_blend = lerpf(_crouch_blend, 1.0 if state.stance != PlayerSimState.Stance.STAND else 0.0, minf(dt * 12.0, 1.0))
	_sprint_blend = lerpf(_sprint_blend, 1.0 if (state.sprinting and state.move_state == PlayerSimState.Move.GROUND) else 0.0,
			minf(dt * 10.0, 1.0))
	_slide_blend = lerpf(_slide_blend, 1.0 if sliding else 0.0, minf(dt * 14.0, 1.0))
	_model.rotation.y = PI
	# Subtle tactical lean back into a slide, keeping the boots above the floor.
	_model.rotation.x = -deg_to_rad(14.0) * _slide_blend
	_model.position.y = 0.02 * _slide_blend
	# Procedural firing recoil spring and smooth weapon-hold / switch transitions.
	_recoil_vel += (-_recoil * 210.0 - _recoil_vel * 24.0) * dt
	_recoil = clampf(_recoil + _recoil_vel * dt, -0.12, 1.4)
	_switch_t = maxf(_switch_t - dt, 0.0)
	var target_hold: Array = HOLDS.get(_weapon_id, [SHOULDER_TO_HANDLE, BLADE])
	if not _hold_ready:
		_hold_offset = target_hold[0]
		_hold_blade = float(target_hold[1])
		_hold_ready = true
	else:
		var blend := minf(dt * 14.0, 1.0)
		_hold_offset = _hold_offset.lerp(target_hold[0] as Vector3, blend)
		_hold_blade = lerpf(_hold_blade, float(target_hold[1]), blend)
	if _flash > 0.0:
		_flash = maxf(_flash - delta * 8.0, 0.0)
		_apply_emission()
	_advance(delta)


## Keeps the head upright and facing the aim direction after the animation:
## undoes the legs' strafe twist and pitches smoothly with the look angle.
func _level_head() -> void:
	if _b_head < 0 or _b_head_parent < 0 or not _tree.active:
		return
	# The skeleton faces +Z (the model is turned to face -Z by PI + _twist), so
	# right in the aim frame is LEFT turned by -_twist.
	var upright := Basis(Vector3.UP, -_twist) * Basis(Vector3.LEFT, _look_pitch * HEAD_PITCH) * _head_rest
	var local := _skeleton.get_bone_global_pose(_b_head_parent).basis.orthonormalized().inverse() * upright
	_skeleton.set_bone_pose_rotation(_b_head, local.get_rotation_quaternion())


## Third person: the weapon where _hold_weapon put it, along the look
## direction. A child of the rig, so it moves with it between pose updates.
func _place_weapon() -> void:
	if _weapon_node != null and is_inside_tree():  # the skeleton updates once more while leaving
		_weapon_node.transform = _weapon_local


## The weapon shouldered along the aim, the right hand on its handle and the
## left on the fore-end. When `_ik` is off (far away), places the weapon at
## the right hand so it never floats detached in mid-air.
func _hold_weapon() -> void:
	if _weapon_node == null or not _tree.active or not is_inside_tree():
		return  # first person poses the arms itself (pose_first_person)
	var target_hold: Array = HOLDS.get(_weapon_id, [SHOULDER_TO_HANDLE, BLADE])
	if not _hold_ready:
		_hold_offset = target_hold[0]
		_hold_blade = float(target_hold[1])
		_hold_ready = true
	var to_rig := global_transform.affine_inverse() * _skeleton.global_transform
	if not _ik:
		# Far LOD: keep the weapon anchored to the right hand, pointed along aim.
		var hand_pos := to_rig * _skeleton.get_bone_global_pose(_arms[0][2]).origin
		var far_aim := Basis(Vector3.RIGHT, _look_pitch)
		var far_held := far_aim.scaled_local(Vector3.ONE * _grip_scale())
		_weapon_local = Transform3D(far_held, hand_pos - far_held * _grip_at)
		return
	# Orient the upper spine cleanly towards the aim direction with a moderate
	# bladed stance and smooth look pitch, undoing the legs' strafe twist and
	# avoiding the clips' stacked yaw/roll/hunch distortion.
	var torso_pitch := _look_pitch * SPINE_PITCH + _recoil * RECOIL_TORSO_PITCH \
			- deg_to_rad(8.0) * _crouch_blend - deg_to_rad(6.0) * _sprint_blend
	var n := _b_spine.size()
	for i in n:
		var bone := _b_spine[i]
		var parent := _skeleton.get_bone_parent(bone)
		if parent < 0:
			continue
		var frac := float(i + 1) / float(n)
		var w: float = SPINE_WEIGHTS[i] if i < SPINE_WEIGHTS.size() else 1.0
		var aim_rot := Basis(Vector3.UP, -_twist * frac) \
				* Basis(Vector3.LEFT, torso_pitch * frac) \
				* Basis(Vector3.UP, -_hold_blade * frac)
		var target_b := aim_rot * _spine_rests[i]
		var cur_b := _skeleton.get_bone_global_pose(bone).basis.orthonormalized()
		var final_b := target_b if w >= 0.999 else cur_b.slerp(target_b, w)
		var parent_b := _skeleton.get_bone_global_pose(parent).basis.orthonormalized()
		_skeleton.set_bone_pose_rotation(bone, (parent_b.inverse() * final_b).get_rotation_quaternion())
	# Keep both collarbones at rest so run/shoot clips don't pull the shoulders
	# into unnatural spikes or away from the fore-end.
	_skeleton.set_bone_pose_rotation(_arms[0][3], _skeleton.get_bone_rest(_arms[0][3]).basis.get_rotation_quaternion())
	_skeleton.set_bone_pose_rotation(_arms[1][3], _skeleton.get_bone_rest(_arms[1][3]).basis.get_rotation_quaternion())
	var shoulder := to_rig * _skeleton.get_bone_global_pose(_arms[0][0]).origin
	var sw := sin(PI * (_switch_t / SWITCH_SECONDS)) if _switch_t > 0.0 else 0.0
	var sprint := _sprint_blend * clampf(1.0 - absf(_recoil) * 4.0, 0.0, 1.0)
	var aim := Basis(Vector3.RIGHT, _look_pitch + _recoil * RECOIL_PITCH)
	if sw > 0.001 or sprint > 0.001:
		aim = aim * Basis.from_euler(Vector3(-0.42 * sw - 0.14 * sprint, 0.32 * sw + 0.34 * sprint, 0.18 * sw))
	var held := aim.scaled_local(Vector3.ONE * _grip_scale())
	var offset := _hold_offset + RECOIL_KICK * _recoil \
			+ Vector3(-0.03, -0.10, 0.05) * sw + Vector3(-0.04, -0.05, 0.02) * sprint
	var handle: Vector3 = shoulder + Basis(Vector3.RIGHT, _look_pitch) * offset
	handle -= aim * Vector3.FORWARD * _pull_back(handle, held * (_support_at - _grip_at), aim * Vector3.FORWARD, _max_pull_back())
	_weapon_local = Transform3D(held, handle - held * _grip_at)
	_pose_arms(_weapon_local, handle, _weapon_local * _support_at)


## Fire: procedural weapon & upper-body recoil kick.
func on_fire() -> void:
	var heavy: bool = _weapon_id in [&"arc_launcher", &"rail_sniper", &"scatter_gun"]
	var impulse := 18.0 if heavy else 11.0
	_recoil_vel = minf(_recoil_vel + impulse, 26.0)


func muzzle_position() -> Vector3:
	var m: Node3D = _weapon_node.get_node_or_null("Muzzle") if _weapon_node != null else null
	return m.global_position if m != null else Vector3.INF


func set_weapon(id: StringName) -> void:
	if id == _weapon_id or _skeleton == null:
		return
	var switching := _weapon_id != &""
	_weapon_id = id
	if switching:
		_switch_t = SWITCH_SECONDS
	hold_model(WeaponModels.instantiate(id))


## Holds weapon model `w` (from WeaponModels; null: empty hands).
func hold_model(w: Node3D) -> void:
	if _weapon_node != null:
		_weapon_node.queue_free()
		_weapon_node = null
	if w == null or _skeleton == null:
		return
	# Placed every pose (_place_weapon): the handle in the right hand, the
	# barrel where the player looks.
	add_child(w)
	_weapon_node = w
	_grip_at = (w.get_node("Grip") as Node3D).position
	_support_at = (w.get_node("Support") as Node3D).position
	# Compute an immediate valid placement so the new weapon never flashes at
	# the origin or at the previous weapon's hold for a frame.
	if _tree != null and _tree.active and is_inside_tree():
		var target_hold: Array = HOLDS.get(_weapon_id, [SHOULDER_TO_HANDLE, BLADE])
		if not _hold_ready:
			_hold_offset = target_hold[0]
			_hold_blade = float(target_hold[1])
			_hold_ready = true
		var to_rig := global_transform.affine_inverse() * _skeleton.global_transform
		var shoulder := to_rig * _skeleton.get_bone_global_pose(_arms[0][0]).origin
		var aim := Basis(Vector3.RIGHT, _look_pitch)
		var held := aim.scaled_local(Vector3.ONE * _grip_scale())
		var handle: Vector3 = shoulder + aim * _hold_offset
		handle -= aim * Vector3.FORWARD * _pull_back(handle, held * (_support_at - _grip_at), aim * Vector3.FORWARD, _max_pull_back())
		_weapon_local = Transform3D(held, handle - held * _grip_at)
	_place_weapon()


## The weapon's transform in the hand bone's space: grip in the right hand,
## barrel along the hand's forward.
func _grip_local() -> Transform3D:
	return Transform3D(Basis.from_euler(GRIP_EULER) * GRIP_SCALE, GRIP_OFFSET)


## The weapon's scale relative to the hand, in metres.
func _grip_scale() -> float:
	return GRIP_SCALE


## Each arm's [upper arm, forearm, hand] bones, right first; the upper arms'
## subtrees are what first person keeps.
func _arm_chains() -> Array:
	return [["upperarm_r", "lowerarm_r", "hand_r"], ["upperarm_l", "lowerarm_l", "hand_l"]]


## The upper chest, which turns for the bladed stance.
func _chest_bone() -> String:
	return "spine_03"


func _arm_roots() -> Array:
	return _arm_chains().map(func(c: Array) -> String: return c[0])


## First-person right hand placed from the handle rather than the
## third-person grip: [fingers, palm normal, palm centre] in the hand bone's
## space (skeleton units), optionally then the left hand's frame (columns
## little-finger side, fingers, palm normal; else the right's). The hand is
## posed palm against the handle's right side, fingers forward, thumb up;
## the rig curls its fingers around it.
## Empty: hold the weapon by the grip transform (_grip_local).
func _fp_hand() -> Array:
	return []


func head_position() -> Vector3:
	var head := _skeleton.find_bone("Head") if _skeleton.find_bone("Head") >= 0 else _skeleton.find_bone("neck")
	return global_transform.affine_inverse() * _skeleton.global_transform * _skeleton.get_bone_global_rest(head).origin


func pose_first_person(weapon: Transform3D, handle: Vector3, support: Vector3) -> void:
	_pose_arms(weapon, handle, support)


## The right hand on `handle` of `weapon`, the left on `support` (this rig's
## space), by IK.
func _pose_arms(weapon: Transform3D, handle: Vector3, support: Vector3) -> void:
	var to_skel := (global_transform.affine_inverse() * _skeleton.global_transform).affine_inverse()
	var grip := _grip_local()
	var unit := grip.basis.get_scale().x / _grip_scale()  ## skeleton units per metre (e.g. 100 for cm)
	var hand_basis: Basis
	var hand_pos: Vector3
	var support_basis := Basis()  ## identity: the left hand keeps its forearm's
	var fp := _fp_hand()
	if fp.is_empty():
		# The hand that holds `weapon`: undo the grip, keeping metres for the offset.
		# The weapon is held as in third person, moved so its handle sits
		# where the pulse rifle's does (WeaponModels.grip_shift).
		var w := weapon.basis.orthonormalized()
		hand_basis = w * grip.basis.orthonormalized().inverse()
		var shift := weapon.basis * WeaponModels.reference_grip() - (handle - weapon.origin)
		hand_pos = weapon.origin - hand_basis * (grip.origin / unit) - shift
	else:
		# Fingers forward and a little down, palm against the handle's right
		# side; the rig curls the fingers around it.
		var w := weapon.basis.orthonormalized()
		var fingers := (w * Vector3(-FP_FINGER_IN, -FP_FINGER_DROP, -1.0)).normalized()
		var palm := -w.x
		palm = (palm - fingers * palm.dot(fingers)).normalized()
		var hand_fingers: Vector3 = (fp[0] as Vector3).normalized()
		var hand_palm: Vector3 = (fp[1] as Vector3).normalized()
		var local := Basis(hand_fingers.cross(hand_palm), hand_fingers, hand_palm)
		hand_basis = Basis(fingers.cross(palm), fingers, palm) * local.inverse()
		var centre: Vector3 = fp[2]
		var palm_at := TP_PALM_AT if _tree.active else FP_PALM_AT
		hand_pos = handle + w * palm_at - hand_basis * (centre * _hand_scale / unit)
		# The left hand cradling the fore-end (or wrapping the gun hand for a pistol).
		var tp_pistol := _tree.active and HOLDS.has(_weapon_id)
		var sf := PISTOL_SUPPORT_FINGERS if tp_pistol else (SUPPORT_FINGERS if _tree.active else FP_SUPPORT_FINGERS)
		var sp := PISTOL_SUPPORT_PALM if tp_pistol else (SUPPORT_PALM if _tree.active else FP_SUPPORT_PALM)
		var s_fingers := (w * sf).normalized()
		var s_palm := w * sp
		s_palm = (s_palm - s_fingers * s_palm.dot(s_fingers)).normalized()
		var s_local: Basis = fp[3] if fp.size() > 3 else local
		support_basis = Basis(s_fingers.cross(s_palm), s_fingers, s_palm) * s_local.inverse()
		var support_target := support + w * (TP_SUPPORT_AT if _tree.active else FP_SUPPORT_AT)
		if tp_pistol:
			# Wrap around the left/front of the right hand on the pistol grip.
			support_target = handle + w * Vector3(-0.015, -0.015, -0.028)
		# Offset the left wrist back by the left palm centre so the palm itself
		# sits on the fore-end rather than the wrist bone pushing the hand past it.
		var l_centre: Vector3 = fp[4] if fp.size() > 4 else Vector3.ZERO
		support = support_target - support_basis * (l_centre * _hand_scale / unit)
	var support_wrist := to_skel.affine_inverse() * _within_reach(1, to_skel * support, to_skel * hand_pos)
	# Elbows down, out and slightly back in first person; third person keeps
	# them aligned with the aim direction even while the legs twist to strafe.
	var aim_turn := Basis(Vector3.UP, -_twist) if _tree.active else Basis.IDENTITY
	_reach(0, to_skel * hand_pos, (to_skel.basis * hand_basis).orthonormalized(),
			aim_turn * TP_RIGHT_ELBOW if _tree.active else Vector3(-0.5, -1.0, -0.6))
	_reach(1, to_skel * support_wrist, (to_skel.basis * support_basis).orthonormalized(),
			aim_turn * TP_LEFT_ELBOW if _tree.active else Vector3(0.3, -1.0, -0.8))


## FP_HAND_SCALE, for this rig's hands.
func _fp_hand_scale() -> float:
	return FP_HAND_SCALE


## MAX_PULL_BACK, for this rig's build.
func _max_pull_back() -> float:
	return MAX_PULL_BACK


## How far (rig space, at most `most`) to move the weapon from `handle`
## back along `forward` for the left arm to reach its fore-end, `support`
## ahead of the handle.
func _pull_back(handle: Vector3, support: Vector3, forward: Vector3, most: float) -> float:
	var to_rig := global_transform.affine_inverse() * _skeleton.global_transform
	var rests: Array = _arm_rests[1]
	var shoulder := to_rig * (_skeleton.get_bone_global_pose(_arms[1][3]) * (rests[3] as Vector3))
	var unit := to_rig.affine_inverse().basis.get_scale().x
	var reach: float = (rests[4] + rests[5]) * SUPPORT_REACH / unit
	# Least t >= 0 with |handle + support - t forward - shoulder| <= reach.
	var f := handle + support - shoulder
	var b := -2.0 * f.dot(forward)
	var c := f.length_squared() - reach * reach
	if c <= 0.0:
		return 0.0
	var disc := b * b - 4.0 * c
	if disc < 0.0:
		return most
	return clampf((-b - sqrt(disc)) / 2.0, 0.0, most)


## The point nearest `want` along the weapon (from `handle` towards `want`)
## that arm `arm` (0 right, 1 left) reaches (SUPPORT_REACH), skeleton space.
func _within_reach(arm: int, want: Vector3, handle: Vector3) -> Vector3:
	var rests: Array = _arm_rests[arm]
	var shoulder := _skeleton.get_bone_global_pose(_arms[arm][3]) * (rests[3] as Vector3)
	var reach: float = (rests[4] + rests[5]) * SUPPORT_REACH
	if want.distance_to(shoulder) <= reach:
		return want
	# The far end of the weapon line within the reach sphere:
	# |handle + t (want - handle) - shoulder| = reach.
	var d := want - handle
	var f := handle - shoulder
	var a := d.length_squared()
	var b := 2.0 * f.dot(d)
	var disc := b * b - 4.0 * a * (f.length_squared() - reach * reach)
	if a < 1e-8 or disc < 0.0:
		return handle
	return handle + d * clampf((-b + sqrt(disc)) / (2.0 * a), 0.0, 1.0)


## Two-bone IK in skeleton space: arm `arm`'s (0 right, 1 left) upper arm
## and forearm bend in the plane towards `pole` so the hand lands on
## `target`; the hand takes `hand_basis` (identity basis: keep the forearm's).
func _reach(arm: int, target: Vector3, hand_basis: Basis, pole: Vector3) -> void:
	var sk := _skeleton
	var bones := _arms[arm]
	var rests: Array = _arm_rests[arm]
	var u := bones[0]
	var f := bones[1]
	var h := bones[2]
	var rest_u: Transform3D = rests[0]
	var rest_f: Transform3D = rests[1]
	var rest_h: Transform3D = rests[2]
	var l1: float = rests[4]
	var l2: float = rests[5]
	var parent := sk.get_bone_global_pose(bones[3])
	var shoulder := parent * (rests[3] as Vector3)
	var to_target := target - shoulder
	var d := clampf(to_target.length(), absf(l1 - l2) + 0.001, l1 + l2 - 0.001)
	var dir := to_target.normalized()
	var a := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var bend := (pole - dir * pole.dot(dir)).normalized()
	var elbow := shoulder + dir * a + bend * sqrt(maxf(l1 * l1 - a * a, 0.0))
	var wrist := shoulder + dir * d
	# Upper arm: swing from its clavicle-carried rest direction onto the elbow,
	# avoiding axial corkscrew twist at the shoulder when aiming up/down or bladed.
	var parent_b := parent.basis.orthonormalized()
	var base_u := parent_b * (rests[6] as Basis)
	var base_u_dir := (base_u * (rests[7] as Vector3)).normalized()
	var swing_u := Quaternion(base_u_dir, (elbow - shoulder).normalized())
	var upper := Basis(swing_u) * base_u
	sk.set_bone_pose_rotation(u, (parent_b.inverse() * upper).get_rotation_quaternion())
	# Forearm: from where the upper arm carried it onto the wrist.
	var base_f := upper * (rests[8] as Basis)
	var fore_dir := (base_f * (rests[9] as Vector3)).normalized()
	var swing_f := Quaternion(fore_dir, (wrist - elbow).normalized())
	var fore := Basis(swing_f) * base_f
	sk.set_bone_pose_rotation(f, (upper.inverse() * fore).get_rotation_quaternion())
	if hand_basis != Basis():
		# The forearm takes the hand's roll about its own axis (as the radius
		# does), so the wrist only bends instead of wringing the skin.
		var rel := (fore.inverse() * hand_basis).get_rotation_quaternion()
		var axis := (fore.inverse() * (Basis(swing_f) * fore_dir)).normalized()
		var proj := axis * Vector3(rel.x, rel.y, rel.z).dot(axis)
		var twist := Quaternion(proj.x, proj.y, proj.z, rel.w).normalized()
		if twist.w < 0.0:
			twist = -twist  # the shorter way round
		if twist.get_angle() > MAX_FOREARM_TWIST:
			twist = Quaternion(twist.get_axis(), MAX_FOREARM_TWIST)
		fore = fore * Basis(twist)
		sk.set_bone_pose_rotation(f, (upper.inverse() * fore).get_rotation_quaternion())
		sk.set_bone_pose_rotation(h, (fore.inverse() * hand_basis).get_rotation_quaternion())


func make_first_person() -> bool:
	_tree.active = false
	_skeleton.reset_bone_poses()
	_hand_scale = _fp_hand_scale()
	for chain: Array in _arm_chains():
		_skeleton.set_bone_pose_scale(_skeleton.find_bone(chain[2]), Vector3.ONE * _hand_scale)
	_model.rotation.y = PI
	var keep := {}
	for root: String in _arm_roots():
		var stack := [_skeleton.find_bone(root)]
		while not stack.is_empty():
			var b: int = stack.pop_back()
			keep[_skeleton.get_bone_name(b)] = true
			stack.append_array(_skeleton.get_bone_children(b))
	for mi: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mi.skin == null or not mi.visible:
			mi.visible = false
			continue
		var key := mi.mesh.get_instance_id()
		if not _arms_cache.has(key):
			_arms_cache[key] = _arms_only(mi.mesh, mi.skin, _skeleton, keep, _arm_chains())
		mi.mesh = _arms_cache[key]
	return true


## `mesh` keeping only triangles mostly weighted to `keep` bones, less the
## top FP_SHOULDER_CUT of each upper arm (`chains`: upper arm, forearm and
## hand bone names). Kept vertices follow only the kept bones.
static func _arms_only(mesh: Mesh, skin: Skin, sk: Skeleton3D, keep: Dictionary, chains: Array = []) -> ArrayMesh:
	var kept_bind := PackedByteArray()
	kept_bind.resize(skin.get_bind_count())
	for i in skin.get_bind_count():
		var bone_name := String(skin.get_bind_name(i))
		if bone_name.is_empty():
			bone_name = sk.get_bone_name(skin.get_bind_bone(i))
		kept_bind[i] = 1 if keep.has(bone_name) else 0
	# Each upper arm, shoulder to elbow, in the mesh's bind space.
	var upper_arms := []
	for chain: Array in chains:
		var ends := []
		for bone_name: String in [chain[0], chain[1]]:
			for i in skin.get_bind_count():
				var n := String(skin.get_bind_name(i))
				if (n if not n.is_empty() else sk.get_bone_name(skin.get_bind_bone(i))) == bone_name:
					ends.append(skin.get_bind_pose(i).affine_inverse().origin)
		if ends.size() == 2:
			upper_arms.append(ends)
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		if verts.is_empty() or bones.is_empty():
			continue  # no CPU-side data (headless dummy renderer)
		var per := bones.size() / verts.size()
		var on_arm := PackedByteArray()
		on_arm.resize(verts.size())
		for v in verts.size():
			var w := 0.0
			for k in per:
				if kept_bind[bones[v * per + k]]:
					w += weights[v * per + k]
			on_arm[v] = 1 if w > 0.5 and not _near_shoulder(verts[v], upper_arms) else 0
		# Kept vertices follow the kept bones only, so nothing stretches back
		# to the (hidden) body.
		for v in verts.size():
			if not on_arm[v]:
				continue
			var total := 0.0
			for k in per:
				if kept_bind[bones[v * per + k]]:
					total += weights[v * per + k]
				else:
					weights[v * per + k] = 0.0
			for k in per:
				weights[v * per + k] /= total
		arrays[Mesh.ARRAY_WEIGHTS] = weights
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var kept := PackedInt32Array()
		for t in range(0, indices.size(), 3):
			if on_arm[indices[t]] and on_arm[indices[t + 1]] and on_arm[indices[t + 2]]:
				kept.append_array([indices[t], indices[t + 1], indices[t + 2]])
		if kept.is_empty():
			continue
		arrays[Mesh.ARRAY_INDEX] = kept
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
				mesh.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		out.surface_set_material(out.get_surface_count() - 1, mesh.surface_get_material(s))
	return out


## Whether bind-space point `v` is in the top FP_SHOULDER_CUT of one of the
## `upper_arms` ([shoulder, elbow] pairs).
static func _near_shoulder(v: Vector3, upper_arms: Array) -> bool:
	for seg: Array in upper_arms:
		var a: Vector3 = seg[0]
		var ab: Vector3 = seg[1] - a
		var t := (v - a).dot(ab) / ab.length_squared()
		if t < FP_SHOULDER_CUT and (v - a - ab * clampf(t, 0.0, 1.0)).length() < ab.length() * 0.6:
			return true
	return false


func set_glow(amount: float) -> void:
	if not is_equal_approx(amount, _glow):
		_glow = amount
		_apply_emission()


func flash(amount: float) -> void:
	_flash = maxf(_flash, amount)
	_apply_emission()


func _apply_emission() -> void:
	_armor_mat.emission = _color.lerp(Color.WHITE, 0.5) if _flash <= 0.0 else Color.WHITE
	_armor_mat.emission_energy_multiplier = _glow * 0.8 + _flash * 1.6

