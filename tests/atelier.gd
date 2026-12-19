extends SceneTree

func _initialize():
    call_deferred("run")

func run():
    var actor=preload("res://actors/player.tscn").instantiate()
    root.add_child(actor)
    actor.set_physics_process(false)
    var body=actor.get_node("Body")
    body.shadow.hide()
    var c=Camera3D.new()
    root.add_child(c)
    c.make_current()
    c.projection=Camera3D.PROJECTION_ORTHOGONAL
    var e=Environment.new()
    e.background_mode=Environment.BG_COLOR
    e.background_color=Color("726460")
    c.environment=e
    var model=body.rig.get_node("Face")
    for i in model.mesh.get_surface_count():
        model.get_surface_override_material(i).shading_mode=BaseMaterial3D.SHADING_MODE_PER_PIXEL
    e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color=Color("dfddea")
    e.ambient_light_energy=.55
    for angle in [Vector3(-.6,.6,0),Vector3(-.45,3.8,0)]:
        var key=DirectionalLight3D.new()
        root.add_child(key)
        key.rotation=angle
        key.light_color=Color("ffe3d4")
        key.light_energy=1.14 if angle.y<1. else 1.4
    var path=OS.get_environment("LOOK")
    if path.is_empty(): path="user://atelier"
    DirAccess.make_dir_recursive_absolute(path)
    for shot in [["face",0,1.8,.36],["three",-.52,1.8,.36],["side",PI/2,1.8,.36],["nape",2.55,1.8,.36],["front",0,.98,2.1],["rear",PI,.98,2.1],["turn",-.53,.98,2.1],["run",1.24,.98,2.1],["walk",3.7,.98,2.1]]:
        if shot[0]=="run" or shot[0]=="walk":
            var speed=4.2 if shot[0]=="run" else 0.90
            for i in 45: body.step(speed/60.,1./60)
        c.size=shot[3]
        c.position=Vector3(sin(shot[1])*4,shot[2],-cos(shot[1])*4)
        c.look_at(Vector3(0,shot[2],0))
        await process_frame
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png(path.path_join(shot[0]+".png"))
    quit()
