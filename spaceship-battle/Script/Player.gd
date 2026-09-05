extends CharacterBody3D

const SPEED = 5.0
const JUMP_VELOCITY = 4.5
var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")

func _ready():
	# 核心魔法 1：只有“自己”的胶囊人，才会启用头上的摄像机
	if is_multiplayer_authority():
		$Camera3D.current = true

func _physics_process(delta):
	# 核心魔法 2：如果这个胶囊人不是自己的，直接跳过，不读取键盘指令！
	if not is_multiplayer_authority(): return

	# --- 下面是常规的单机移动代码 ---
	if not is_on_floor():
		velocity.y -= gravity * delta

	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	var input_dir = Input.get_vector("move_left", "move_right", "move_front", "move_back")
	var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)

	move_and_slide()
