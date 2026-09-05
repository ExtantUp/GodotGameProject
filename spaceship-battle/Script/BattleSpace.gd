extends Node3D

var player_scene = preload("res://Asset/Prefab/Player.tscn") # 确保路径和你保存的一致

func _ready():
	# 只有房主(服务器)有资格生成小人
	if not multiplayer.is_server(): return
	
	# 遍历网络管家里的名册，给每个人生成一个胶囊
	for peer_id in NetworkManager.connected_players:
		var player = player_scene.instantiate()
		player.name = str(peer_id) # 节点名字必须是他的网络ID，这是Godot的规定
		player.set_multiplayer_authority(peer_id) # 赋予他控制这个胶囊的权限
		player.position = Vector3(0, 5, 0) # 从半空掉下来
		add_child(player)
