extends Control

func _ready():
	# 当网络管理器说“名单更新了”，我们就执行刷新列表的函数
	NetworkManager.player_list_changed.connect(refresh_ui_list)

	# 绑定按钮点击事件
	$HostButton.pressed.connect(on_host_pressed)
	$JoinButton.pressed.connect(on_join_pressed)
	$StartButton.pressed.connect(on_start_pressed)

func on_host_pressed():
	NetworkManager.host_game() # 告诉网络管家：建房！
	$HostButton.disabled = true
	$JoinButton.disabled = true

func on_join_pressed():
	NetworkManager.join_game() # 告诉网络管家：加房！
	$HostButton.disabled = true
	$JoinButton.disabled = true
	
func on_start_pressed():
	if multiplayer.is_server(): #如果是主机端按下开始游戏
		rpc("load_battle_space")

@rpc("authority", "call_local", "reliable")
func load_battle_space():
	get_tree().change_scene_to_file("res://Scene/BattleSpace.tscn") # 确保路径正确
	
func refresh_ui_list():
	$PlayerList.clear() # 先清空旧列表
	# 遍历后台花名册，把所有人写到屏幕上
	for id in NetworkManager.connected_players:
		var player_name = NetworkManager.connected_players[id]["name"]
		$PlayerList.add_item(player_name + " (ID: " + str(id) + ")")
