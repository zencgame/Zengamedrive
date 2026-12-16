extends Node3D
var car: Node3D
var imported: Node3D
var custom: Node3D
var camera: Camera3D
var speed := 0.0
var heading := 0.0
var controls := {"left":false,"right":false,"gas":false,"brake":false}
var view := 0
var climate := 0
var steering := 0.0
var orbit := 0.0
var drops := CPUParticles3D.new()
var probe := ReflectionProbe.new()
var headlamp := SpotLight3D.new()
var leather := mat(Color("914027"))
var sky_mat := ProceduralSkyMaterial.new()
var windows := mat(Color("ffc782"),.1,.3,true)
var speed_label: Label
var env: Environment
var sun: DirectionalLight3D
var night := false
var rain := true
var road: StandardMaterial3D
var rng := RandomNumberGenerator.new()
var traffic: Array[Node3D] = []
var traffic_speeds: Array[float] = []
func mat(c: Color, metal := 0.0, rough := 0.5, emit := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color=c
	m.metallic=metal
	m.roughness=rough
	if emit:
		m.emission_enabled=true
		m.emission=c
		m.emission_energy_multiplier=2.0
	return m
func block(parent: Node3D, pos: Vector3, dims: Vector3, m: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size=dims
	n.mesh=mesh
	n.material_override=m
	parent.add_child(n)
	n.position=pos
	return n
func _ready():
	rng.seed=430
	var world := WorldEnvironment.new()
	env=Environment.new()
	var sky := Sky.new()
	sky_mat.sky_top_color=Color("284c78")
	sky_mat.sky_horizon_color=Color("e5ac83")
	sky.sky_material=sky_mat
	env.sky=sky
	env.background_mode=Environment.BG_SKY
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.glow_enabled=true
	world.environment=env
	add_child(world)
	sun=DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees=Vector3(-28,-35,0)
	sun.light_color=Color("ffd4ac")
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=100
	build_city()
	probe.size=Vector3(112,38,112)
	probe.position=Vector3(0,5,0)
	add_child(probe)
	car=Node3D.new()
	add_child(car)
	car.position=Vector3(2.7,0.05,12)
	imported=player_model(false)
	custom=player_model(true)
	custom.visible=false
	car.add_child(headlamp)
	headlamp.position=Vector3(0,.75,-2.35)
	headlamp.spot_range=46
	headlamp.spot_angle=39
	headlamp.light_energy=6
	camera=Camera3D.new()
	add_child(camera)
	camera.current=true
	camera.fov=70
	camera.add_child(drops)
	drops.position=Vector3(0,7,-7)
	drops.amount=950
	drops.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	drops.emission_box_extents=Vector3(12,1,13)
	drops.direction=Vector3.DOWN
	drops.spread=4
	drops.initial_velocity_min=18
	drops.initial_velocity_max=24
	var streak := BoxMesh.new()
	streak.size=Vector3(.009,.29,.009)
	streak.material=mat(Color("97b2cc"))
	drops.mesh=streak
	drops.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	make_ui()
	weather()

func player_model(open: bool) -> Node3D:
	var pivot := Node3D.new()
	car.add_child(pivot)
	var body := preload("res://assets/bmw.glb").instantiate() as Node3D
	pivot.add_child(body)
	var bounds := get_bounds(body)
	var scale_factor := 4.77/bounds.size.z
	body.scale*=scale_factor
	body.rotation.y+=PI
	body.position=Vector3(bounds.get_center().x,-bounds.position.y,bounds.get_center().z)*scale_factor
	for n in body.find_children("*","MeshInstance3D",true,false):
		var m := n as MeshInstance3D
		var local := pivot.global_transform.affine_inverse()*m.global_transform
		var paint := "CarPaint" in m.name
		var glass := "Windows" in m.name
		if glass:
			var pane := mat(Color(.23,.37,.48,.24),.1,.09)
			pane.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			m.material_override=pane
			if open: m.hide()
		elif open and (local*m.get_aabb()).end.y>.96 and not "mirror" in m.name:
			var cut := ShaderMaterial.new()
			cut.shader=preload("res://open.gdshader")
			cut.set_shader_parameter("to_body",local)
			cut.set_shader_parameter("metal",.76 if paint else .12)
			cut.set_shader_parameter("tint",Color("c73324") if paint else Color("201e22"))
			m.material_override=cut
		elif paint:
			m.material_override=mat(Color("c73324" if open else "296ab0"),.76,.18)
		elif "Mesh13_Light" in m.name:
			m.material_override=mat(Color("ff1223"),0,.2,true)
	if open:
		var pane := mat(Color(.32,.48,.57,.28),0,.12)
		pane.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		block(pivot,Vector3(0,1.15,-.71),Vector3(1.51,.016,.78),pane).rotation.x=-.56
		block(pivot,Vector3(0,1.36,-.38),Vector3(1.54,.05,.05),mat(Color.BLACK))
		block(pivot,Vector3(0,.94,1.18),Vector3(1.55,.08,1.05),mat(Color("201e21")))
		for x in [-.43,.43]:
			block(pivot,Vector3(x,.84,.35),Vector3(.49,.55,.15),leather).rotation.x=.18
			block(pivot,Vector3(x,1.16,.41),Vector3(.28,.21,.14),leather)
	return pivot

func get_bounds(root: Node3D) -> AABB:
	var result := AABB()
	var first := true
	for node in root.find_children("*","MeshInstance3D",true,false):
		var mesh := node as MeshInstance3D
		var box: AABB = root.global_transform.affine_inverse()*mesh.global_transform*mesh.get_aabb()
		if first:
			result=box
			first=false
		else:
			result=result.merge(box)
	return result
func make_car(color: Color) -> Node3D:
	var root := Node3D.new()
	var paint := mat(color,0.75,0.19)
	var black := mat(Color("10151c"),0.1,0.72)
	var glass := mat(Color("263d50"),0.55,0.12)
	block(root,Vector3(0,.65,0),Vector3(1.86,.48,4.6),paint)
	block(root,Vector3(0,.94,-1.4),Vector3(1.76,.20,1.45),paint)
	block(root,Vector3(0,.96,1.53),Vector3(1.76,.24,1.24),paint)
	block(root,Vector3(0,.94,0),Vector3(1.38,.08,1.4),black)
	var wind := block(root,Vector3(0,1.22,-.55),Vector3(1.48,.55,.08),glass)
	wind.rotation_degrees.x=-26
	for x in [-.44,.44]:
		block(root,Vector3(x,1.08,.42),Vector3(.48,.55,.28),black)
	for x in [-.97,.97]:
		for z in [-1.43,1.43]:
			var wheel := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius=.34
			cyl.bottom_radius=.34
			cyl.height=.24
			wheel.mesh=cyl
			wheel.material_override=black
			root.add_child(wheel)
			wheel.position=Vector3(x,.35,z)
			wheel.rotation_degrees.z=90
			var rim := MeshInstance3D.new()
			var disk := CylinderMesh.new()
			disk.top_radius=.23
			disk.bottom_radius=.23
			disk.height=.25
			rim.mesh=disk
			rim.material_override=mat(Color("b8bec6"),.95,.2)
			wheel.add_child(rim)
	for x in [-.64,.64]:
		block(root,Vector3(x,.8,-2.31),Vector3(.48,.14,.04),mat(Color("dceeff"),0,.2,true))
		block(root,Vector3(x,.78,2.31),Vector3(.48,.13,.04),mat(Color("ff1429"),0,.2,true))
	return root
func build_city():
	road=mat(Color("242931"),.35,.16)
	var asphalt := NoiseTexture2D.new()
	var noise := FastNoiseLite.new()
	noise.frequency=.28
	asphalt.noise=noise
	asphalt.width=256
	asphalt.height=256
	asphalt.seamless=true
	road.normal_enabled=true
	asphalt.as_normal_map=true
	road.normal_texture=asphalt
	road.uv1_scale=Vector3(145,145,145)
	var concrete := mat(Color("777c83"),.0,.85)
	var line := mat(Color("e4e3cf"),0,.6)
	var glass := mat(Color("30485e"),.72,.23)
	var curb := mat(Color("b6b7ac"))
	block(self,Vector3(0,-.16,0),Vector3(394,.3,394),road)
	for i in range(-4,5):
		for j in range(-4,5):
			var x := i*44.0+22
			var z := j*44.0+22
			if absf(x)>180 or absf(z)>180: continue
			block(self,Vector3(x,.08,z),Vector3(29,.25,29),concrete)
			var h := rng.randf_range(10,37)
			var facade := mat(Color.from_hsv(rng.randf_range(.53,.65),.18,rng.randf_range(.27,.55)),.25,.34)
			block(self,Vector3(x,h/2+.25,z),Vector3(20,h,20),facade)
			block(self,Vector3(x,h+.95,z),Vector3(9,1.45,7),concrete)
			for side in [-1,1]:
				for col in range(-9,10,3):
					block(self,Vector3(x+col,h*.5,z+side*10.12),Vector3(.22,h,.21),facade)
					block(self,Vector3(x+side*10.12,h*.5,z+col),Vector3(.21,h,.22),facade)
				for k in range(1,int(h/3)):
					block(self,Vector3(x,k*3,z+side*10.03),Vector3(18,.95,.06),windows if k%3==0 else glass)
					block(self,Vector3(x+side*10.03,k*3,z),Vector3(.06,.95,18),glass)
			block(self,Vector3(x-13,2.6,z-13),Vector3(.15,5,.15),concrete)
			block(self,Vector3(x-13,5.1,z-13),Vector3(.75,.16,.45),windows)
	for i in range(-4,5):
		for j in range(-45,46):
			if abs(j*4)%44<8 or abs(j*4)%44>36: continue
			block(self,Vector3(i*44,.012,j*4),Vector3(.13,.025,2.1),line)
			block(self,Vector3(j*4,.012,i*44),Vector3(2.1,.025,.13),line)
	# Outer expressway and covered eastern section
	for side in [-1,1]:
		for lane in [176,184,192]:
			block(self,Vector3(lane*side,.02,0),Vector3(.14,.02,390),line)
			block(self,Vector3(0,.02,lane*side),Vector3(390,.02,.14),line)
		block(self,Vector3(196*side,.5,0),Vector3(.6,1,392),concrete)
		block(self,Vector3(0,.5,196*side),Vector3(392,1,.6),concrete)
		block(self,Vector3(184+side*11.6,3,0),Vector3(.6,6,155),concrete)
		for z in range(-75,76,6):
			block(self,Vector3(184+side*6,5.68,z),Vector3(.28,.12,4),windows)
	block(self,Vector3(184,6,0),Vector3(24,.45,155),concrete)
	for i in range(-3,4):
		for j in range(-3,4):
			for k in range(-5,6,2):
				block(self,Vector3(i*44+k,.02,j*44+8),Vector3(.92,.015,2.6),curb)
	# Batch repeated static geometry by material.
	var groups := {}
	for child in get_children():
		if child is MeshInstance3D:
			var material: Material=child.material_override
			if not groups.has(material): groups[material]=[]
			groups[material].append(Transform3D(Basis.from_scale(child.mesh.size),child.position))
			child.free()
	for material in groups:
		var batch := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=BoxMesh.new()
		mm.instance_count=groups[material].size()
		for index in range(mm.instance_count):
			mm.set_instance_transform(index,groups[material][index])
		batch.multimesh=mm
		batch.material_override=material
		add_child(batch)
	for i in range(24):
		var t := make_car(Color.from_hsv(rng.randf(),.45,.65))
		add_child(t)
		var d := 1 if i%2==0 else -1
		t.position=Vector3(44*((i%12)%7-3)-2.9*d,.025,-145+fmod(i*77,310))
		t.rotation.y=PI if d==1 else 0.0
		if i>=12:
			t.position=Vector3(t.position.z,.025,-t.position.x)
			t.rotation.y+=PI/2
		traffic.append(t)
		traffic_speeds.append(rng.randf_range(6,12))
func make_ui():
	var layer := CanvasLayer.new()
	add_child(layer)
	speed_label=Label.new()
	layer.add_child(speed_label)
	speed_label.position=Vector2(24,18)
	speed_label.add_theme_font_size_override("font_size",32)
	var top := HBoxContainer.new()
	layer.add_child(top)
	top.position=Vector2(475,18)
	for action in ["CAMERA","CAR","WEATHER","RESET"]:
		var b := Button.new()
		b.text=action
		b.custom_minimum_size=Vector2(144,62)
		top.add_child(b)
		b.pressed.connect(toggle.bind(action))
	for spec in [["left","<",0.03],["right",">",0.14],["brake","BRAKE",0.72],["gas","GAS",0.85]]:
		var b := Button.new()
		b.text=spec[1]
		b.add_theme_font_size_override("font_size",25)
		layer.add_child(b)
		b.anchor_left=spec[2]
		b.anchor_right=spec[2]+.10
		b.anchor_top=.79
		b.anchor_bottom=.96
		b.button_down.connect(set_control.bind(spec[0],true))
		b.button_up.connect(set_control.bind(spec[0],false))
func set_control(key: String, active: bool):
	controls[key]=active
func toggle(action: String):
	match action:
		"CAMERA": view=(view+1)%3
		"CAR":
			imported.visible=not imported.visible
			custom.visible=not imported.visible
		"WEATHER":
			climate=(climate+1)%4
			weather()
		"RESET":
			car.position=Vector3(2.7,.05,12)
			heading=0
			speed=0
func weather():
	rain=climate==3
	night=climate==2
	drops.emitting=rain
	headlamp.visible=night or rain
	sun.rotation_degrees.x=[-51,-9,-28,-40][climate]
	sun.light_color=Color(["fff3df","ff995b","8096ed","becfe1"][climate])
	sun.light_energy=[1.35,1.2,.16,.48][climate]
	sky_mat.sky_top_color=Color(["2462a5","52346d","060b22","39485a"][climate])
	sky_mat.sky_horizon_color=Color(["beddf8","ff955b","162341","8193a6"][climate])
	env.background_energy_multiplier=[.95,.74,.19,.55][climate]
	env.fog_enabled=true
	env.fog_light_color=sky_mat.sky_horizon_color
	env.fog_density=.008 if rain else .0024
	windows.emission_energy_multiplier=3.2 if night else .48
	road.roughness=.13 if rain else .78
	road.metallic=.46 if rain else .02
	road.normal_scale=.13 if rain else .42
	probe.update_mode=ReflectionProbe.UPDATE_ALWAYS
	await get_tree().create_timer(.28).timeout
	probe.update_mode=ReflectionProbe.UPDATE_ONCE

func _physics_process(dt: float):
	var gas: bool=controls.gas or Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)
	var brake: bool=controls.brake or Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)
	var steer := float(controls.left or Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))-float(controls.right or Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))
	var grip := .68 if rain else 1.0
	var v := absf(speed)
	var drag := .22+.0032*v*v
	if brake and speed>0: speed=move_toward(speed,0,(10.4*grip+drag)*dt)
	elif brake: speed=move_toward(speed,-8,3*dt)
	elif gas: speed=move_toward(speed,57,maxf(.25,minf(6.1*grip,115/maxf(v,1))-drag*.35)*dt)
	else: speed=move_toward(speed,0,drag*dt)
	steering=move_toward(steering,steer,dt*3.2)
	var yaw := speed*tan(steering*.58/(1+.006*v*v))/2.85
	var limit := 9.5*grip/maxf(v,1)
	heading+=clampf(yaw,-limit,limit)*dt
	car.rotation.y=heading
	var next := car.position-car.transform.basis.z*speed*dt
	var gx := absf(fposmod(next.x+22,44)-22)
	var gz := absf(fposmod(next.z+22,44)-22)
	var blocked := gx>6.4 and gz>6.4 and maxf(absf(next.x),absf(next.z))<171
	if absf(next.z)<79 and absf(next.x-172.4)<1.6: blocked=true
	for other in traffic:
		var gap := other.to_local(next)
		if absf(gap.x)<1.95 and absf(gap.z)<4.65 and next.distance_squared_to(other.position)<car.position.distance_squared_to(other.position):
			blocked=true
	if blocked or absf(next.x)>193 or absf(next.z)>193:
		speed=0
	else: car.position=next
	for i in range(traffic.size()):
		var t := traffic[i]
		var dir := -t.transform.basis.z
		var gap := car.position-t.position
		if gap.dot(dir)>0 and gap.dot(dir)<7 and absf(gap.dot(t.transform.basis.x))<2:
			continue
		t.position+=dir*traffic_speeds[i]*dt
		if absf(t.position.z)>194: t.position.z=-signf(t.position.z)*193.99
		if absf(t.position.x)>194: t.position.x=-signf(t.position.x)*193.99
	var basis_car := car.transform.basis
	orbit+=dt*.33
	var offset := Vector3(0,2.65,6.3)
	if view==1: offset=Vector3(-.38,1.16,-.12)
	if view==2: offset=Vector3(6*sin(orbit),2.1,6*cos(orbit))
	camera.position=car.position+basis_car*offset
	camera.look_at(car.position+basis_car*(Vector3(-.38,1.08,-10) if view==1 else Vector3(0,.86,-3 if view==0 else 0)))
	if probe.position.distance_to(car.position)>41:
		probe.position=car.position+Vector3.UP*5
	speed_label.text="%03d km/h   %s" % [int(absf(speed)*3.6),["DAY","DUSK","NIGHT","RAIN"][climate]]

var fingers := {}
func _input(event):
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		var size := get_viewport().get_visible_rect().size
		var p: Vector2 = event.position / size
		if event is InputEventScreenTouch and not event.pressed:
			fingers.erase(event.index)
		elif p.y >= .79:
			var key := ""
			if p.x >= .03 and p.x <= .13: key="left"
			elif p.x >= .14 and p.x <= .24: key="right"
			elif p.x >= .72 and p.x <= .82: key="brake"
			elif p.x >= .85 and p.x <= .95: key="gas"
			fingers[event.index]=key
		else:
			fingers.erase(event.index)
		for key in controls:
			controls[key]=key in fingers.values()
