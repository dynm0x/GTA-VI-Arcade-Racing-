extends Node3D

# Procedural 3D driving prototype. All geometry is generated at runtime.
# Controls: WASD / arrow keys. On-screen buttons are added for touch devices.

var car: Node3D
var camera: Camera3D
var speed := 0.0
var steering := 0.0
var heading := 0.0
var touch_accel := false
var touch_brake := false
var touch_left := false
var touch_right := false
var road_points: Array[Vector3] = []

const MAX_SPEED := 42.0
const ACCEL := 24.0
const BRAKE := 38.0
const DRAG := 7.0
const TURN_RATE := 1.55

func _ready() -> void:
    _setup_environment()
    _build_world()
    _build_car()
    _build_camera()
    _build_touch_ui()

func _process(delta: float) -> void:
    _drive(delta)
    _follow_camera(delta)

func _setup_environment() -> void:
    var world_env := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.12, 0.27, 0.48)
    sky_mat.sky_horizon_color = Color(0.91, 0.61, 0.39)
    sky_mat.ground_bottom_color = Color(0.08, 0.12, 0.14)
    sky_mat.ground_horizon_color = Color(0.48, 0.42, 0.34)
    sky.sky_material = sky_mat
    env.sky = sky
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.tonemap_exposure = 1.05
    env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    env.ambient_light_energy = 0.75
    env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
    env.fog_enabled = true
    env.fog_light_color = Color(0.73, 0.72, 0.68)
    env.fog_density = 0.0018
    env.glow_enabled = true
    env.glow_intensity = 0.35
    env.glow_strength = 0.55
    world_env.environment = env
    add_child(world_env)

    var sun := DirectionalLight3D.new()
    sun.name = "GoldenHourSun"
    sun.rotation_degrees = Vector3(-34, -28, 0)
    sun.light_color = Color(1.0, 0.78, 0.58)
    sun.light_energy = 1.35
    sun.shadow_enabled = true
    sun.directional_shadow_max_distance = 85.0
    add_child(sun)

func _mat(color: Color, rough: float = 0.8, metal: float = 0.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = rough
    m.metallic = metal
    return m

func _box(parent: Node3D, size: Vector3, pos: Vector3, material: Material, name: String = "Mesh") -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    mi.mesh = mesh
    mi.position = pos
    mi.material_override = material
    mi.name = name
    parent.add_child(mi)
    return mi

func _build_world() -> void:
    var grass := _mat(Color(0.13, 0.25, 0.16), 1.0)
    var roadmat := _mat(Color(0.055, 0.065, 0.075), 0.92)
    var lake_mat := _mat(Color(0.035, 0.20, 0.27), 0.22, 0.25)
    var rock := _mat(Color(0.20, 0.23, 0.23), 0.95)
    var sand := _mat(Color(0.42, 0.34, 0.24), 0.95)

    var ground := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(260, 260)
    ground.mesh = plane
    ground.position.y = -0.35
    ground.material_override = grass
    add_child(ground)

    # Lake and shoreline
    var lake := MeshInstance3D.new()
    var lake_mesh := PlaneMesh.new()
    lake_mesh.size = Vector2(115, 74)
    lake.mesh = lake_mesh
    lake.position = Vector3(-55, -0.18, -35)
    lake.material_override = lake_mat
    add_child(lake)
    for i in range(12):
        var shore := MeshInstance3D.new()
        var sm := SphereMesh.new()
        sm.radius = 1.0
        sm.height = 0.35
        shore.mesh = sm
        shore.scale = Vector3(randf_range(4, 9), 1, randf_range(3, 7))
        shore.position = Vector3(-55 + randf_range(-58,58), -0.16, -35 + randf_range(-38,38))
        shore.material_override = sand
        add_child(shore)

    # Mountain silhouettes around the valley
    for i in range(18):
        var mountain := MeshInstance3D.new()
        var mm := SphereMesh.new()
        mm.radius = 1.0
        mm.height = 2.0
        mountain.mesh = mm
        var angle := TAU * float(i) / 18.0
        mountain.position = Vector3(cos(angle)*112, randf_range(8,17), sin(angle)*112 - 12)
        mountain.scale = Vector3(randf_range(17,28), randf_range(15,31), randf_range(18,30))
        mountain.material_override = rock
        add_child(mountain)

    _make_road(roadmat)
    _make_start_grid()
    _scatter_trees()

func _make_road(material: Material) -> void:
    road_points = [
        Vector3(-5,0.02,58), Vector3(-4,0.02,35), Vector3(4,0.02,12),
        Vector3(17,0.02,-8), Vector3(29,0.02,-28), Vector3(22,0.02,-48),
        Vector3(3,0.02,-62), Vector3(-18,0.02,-67), Vector3(-39,0.02,-54),
        Vector3(-48,0.02,-31), Vector3(-38,0.02,-8), Vector3(-20,0.02,15),
        Vector3(-5,0.02,58)
    ]
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var width := 10.0
    for i in range(road_points.size()-1):
        var a := road_points[i]
        var b := road_points[i+1]
        var dir := (b-a).normalized()
        var side := Vector3(-dir.z, 0, dir.x) * width * 0.5
        var v1 := a-side
        var v2 := a+side
        var v3 := b-side
        var v4 := b+side
        st.add_vertex(v1); st.add_vertex(v2); st.add_vertex(v3)
        st.add_vertex(v2); st.add_vertex(v4); st.add_vertex(v3)
    st.generate_normals()
    var road := MeshInstance3D.new()
    road.mesh = st.commit()
    road.material_override = material
    add_child(road)

    # Simple dashed centre markings
    for i in range(road_points.size()-1):
        var a := road_points[i]
        var b := road_points[i+1]
        var d := b-a
        for j in range(1, 5):
            var p := a + d * (float(j)/5.0)
            var dash := _box(self, Vector3(0.18,0.035,2.0), Vector3(p.x,0.075,p.z), _mat(Color(0.88,0.82,0.64),0.7))
            dash.rotation.y = -atan2(d.x,d.z)

func _make_start_grid() -> void:
    var white := _mat(Color(0.92,0.92,0.86),0.8)
    var black := _mat(Color(0.025,0.025,0.03),0.8)
    for row in range(2):
        for col in range(12):
            var mat := white if (row+col)%2 == 0 else black
            _box(self, Vector3(0.85,0.06,0.85), Vector3(-4.7 + col*0.85,0.09,45 + row*0.85), mat, "StartGridTile")
    var line_mat := _mat(Color(0.95,0.90,0.78),0.7)
    _box(self, Vector3(10,0.06,0.22), Vector3(0,0.08,44.5), line_mat, "StartLine")

func _scatter_trees() -> void:
    var trunkmat := _mat(Color(0.22,0.13,0.08),0.95)
    var leafmats := [_mat(Color(0.055,0.20,0.10),0.95), _mat(Color(0.10,0.27,0.13),0.95), _mat(Color(0.16,0.29,0.14),0.95)]
    for i in range(95):
        var x := randf_range(-105,105)
        var z := randf_range(-100,100)
        if abs(x) < 10 and z > -70 and z < 65:
            continue
        if x < 8 and x > -112 and z < 5 and z > -75:
            continue
        var trunk := MeshInstance3D.new()
        var cyl := CylinderMesh.new()
        cyl.top_radius = 0.18
        cyl.bottom_radius = 0.32
        cyl.height = randf_range(2.5,4.5)
        trunk.mesh = cyl
        trunk.position = Vector3(x,cyl.height*0.5-0.25,z)
        trunk.material_override = trunkmat
        add_child(trunk)
        var crown := MeshInstance3D.new()
        var cone := SphereMesh.new()
        cone.radius = 1.0
        cone.height = 2.4
        crown.mesh = cone
        crown.scale = Vector3(randf_range(1.5,2.4),randf_range(1.5,2.5),randf_range(1.5,2.4))
        crown.position = Vector3(x,cyl.height+0.4,z)
        crown.material_override = leafmats[i%leafmats.size()]
        add_child(crown)

func _build_car() -> void:
    car = Node3D.new()
    car.name = "PlayerSportsCar"
    car.position = Vector3(0,0.25,53)
    add_child(car)
    var bodymat := _mat(Color(0.68,0.045,0.035),0.24,0.78)
    var glassmat := _mat(Color(0.025,0.075,0.10),0.12,0.25)
    var tiremat := _mat(Color(0.012,0.014,0.018),0.95)
    var lightmat := _mat(Color(1.0,0.82,0.58),0.18)
    _box(car,Vector3(2.05,0.58,4.25),Vector3(0,0.72,0),bodymat,"SculptedCarBody")
    _box(car,Vector3(1.65,0.55,1.85),Vector3(0,1.22,-0.28),glassmat,"Cabin")
    _box(car,Vector3(1.95,0.18,0.65),Vector3(0,0.48,-1.88),bodymat,"RearBumper")
    for x in [-1.12,1.12]:
        for z in [-1.35,1.35]:
            var wheel := MeshInstance3D.new()
            var wm := CylinderMesh.new()
            wm.top_radius = 0.43
            wm.bottom_radius = 0.43
            wm.height = 0.25
            wheel.mesh = wm
            wheel.rotation.z = PI/2
            wheel.position = Vector3(x,0.48,z)
            wheel.material_override = tiremat
            car.add_child(wheel)
    for x in [-0.68,0.68]:
        var lamp := _box(car,Vector3(0.42,0.13,0.08),Vector3(x,0.82,-2.16),lightmat,"Headlight")
    var tailmat := _mat(Color(0.75,0.015,0.012),0.25)
    for x in [-0.68,0.68]:
        _box(car,Vector3(0.42,0.13,0.08),Vector3(x,0.82,2.16),tailmat,"Taillight")

func _build_camera() -> void:
    camera = Camera3D.new()
    camera.name = "ChaseCamera"
    camera.current = true
    camera.fov = 76
    add_child(camera)
    camera.global_position = car.global_position + Vector3(0,5.2,9.5)
    camera.look_at(car.global_position + Vector3(0,1.0,0),Vector3.UP)

func _drive(delta: float) -> void:
    var accel := Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or touch_accel
    var brake := Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or touch_brake
    var left := Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or touch_left
    var right := Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or touch_right

    if accel:
        speed = move_toward(speed, MAX_SPEED, ACCEL*delta)
    elif brake:
        speed = move_toward(speed, -MAX_SPEED*0.25, BRAKE*delta)
    else:
        speed = move_toward(speed, 0.0, DRAG*delta)

    var steer_input := float(right) - float(left)
    var steer_strength := clamp(abs(speed)/MAX_SPEED,0.12,1.0)
    heading += steer_input * TURN_RATE * steer_strength * delta * sign(max(abs(speed),0.1))
    car.rotation.y = heading
    var forward := Vector3(sin(heading),0,cos(heading))
    car.position += forward * speed * delta
    car.position.y = 0.25
    car.position.x = clamp(car.position.x,-125,125)
    car.position.z = clamp(car.position.z,-125,125)

func _follow_camera(delta: float) -> void:
    var forward := Vector3(sin(heading),0,cos(heading))
    var desired := car.global_position - forward*9.5 + Vector3.UP*5.0
    camera.global_position = camera.global_position.lerp(desired,1.0-exp(-4.5*delta))
    camera.look_at(car.global_position + forward*2.0 + Vector3.UP*1.0,Vector3.UP)

func _build_touch_ui() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var panel := Control.new()
    panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layer.add_child(panel)
    _touch_button(panel,"◀",Vector2(28,-112),Vector2(76,76),"left")
    _touch_button(panel,"▶",Vector2(112,-112),Vector2(76,76),"right")
    _touch_button(panel,"BRAKE",Vector2(-190,-112),Vector2(82,76),"brake")
    _touch_button(panel,"GAS",Vector2(-98,-112),Vector2(82,76),"accel")

func _touch_button(parent: Control, label: String, offset: Vector2, size: Vector2, action: String) -> void:
    var b := Button.new()
    b.text = label
    b.size = size
    b.anchor_left = 0.0 if offset.x >= 0 else 1.0
    b.anchor_right = b.anchor_left
    b.anchor_top = 1.0
    b.anchor_bottom = 1.0
    b.position = Vector2(offset.x if offset.x >= 0 else offset.x-size.x, offset.y-size.y)
    b.add_theme_font_size_override("font_size",18)
    b.modulate = Color(1,1,1,0.82)
    parent.add_child(b)
    b.button_down.connect(_set_touch.bind(action,true))
    b.button_up.connect(_set_touch.bind(action,false))

func _set_touch(action: String, value: bool) -> void:
    match action:
        "accel": touch_accel = value
        "brake": touch_brake = value
        "left": touch_left = value
        "right": touch_right = value
