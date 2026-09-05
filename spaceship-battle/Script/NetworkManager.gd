extends Node

# 1. 核心配置常量
const PORT = 7000
const DEFAULT_SERVER_IP = "127.0.0.1"
const MAX_PLAYERS = 25 # 支持最大 5队 x 5人

# 2. 全局状态与数据字典
# 玩家数据字典，数据结构预留了队伍和职位接口
# 格式: { peer_id: {"name": "PlayerName", "team_id": 0, "job_id": ""} }
var connected_players: Dictionary = {} 

# 本地玩家的基础信息缓存
var local_player_info: Dictionary = {"name": "Unnamed", "team_id": 0, "job_id": ""}

# ==========================================
# 3. 预留信号接口
# ==========================================
signal player_list_changed()       # 当有人加入/离开、换队时触发，大厅UI据此刷新
signal connection_successful()     # 客户端成功连上服务器时触发
signal connection_failed()         # 连接失败时触发
signal server_disconnected()       # 服务器崩溃或关闭时触发

# 游戏状态信号，供游戏管理器 (GameModeManager) 监听
signal game_start_requested()      # 房主点击“开始游戏”时触发

func _ready():
	# 绑定 Godot 底层的多人联机信号
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

# ==========================================
# 4. 基础连接功能 (大厅按钮直接调用这两个函数)
# ==========================================
func host_game():
	var peer = ENetMultiplayerPeer.new()
	var error = peer.create_server(PORT, MAX_PLAYERS)
	if error != OK:
		print("无法创建服务器: ", error)
		return
		
	multiplayer.multiplayer_peer = peer
	
	# 房主(Server)的 peer_id 永远是 1
	connected_players[1] = local_player_info
	player_list_changed.emit()
	print("服务器已创建！")

func join_game(ip: String = DEFAULT_SERVER_IP):
	var peer = ENetMultiplayerPeer.new()
	var error = peer.create_client(ip, PORT)
	if error != OK:
		print("无法连接到服务器: ", error)
		return
		
	multiplayer.multiplayer_peer = peer
	print("正在连接到 ", ip, "...")

# ==========================================
# 5. RPC 同步机制 (处理多端数据一致性)
# ==========================================
# 任何人连接成功后，自动向服务器发送自己的信息
func _on_connected_to_server():
	connection_successful.emit()
	# 调用服务端的注册函数
	rpc_id(1, "register_player", local_player_info)

# 服务器专属：接收新玩家信息，并同步给所有人
@rpc("any_peer", "reliable")
func register_player(new_player_info: Dictionary):
	if not multiplayer.is_server(): return
	
	var new_player_id = multiplayer.get_remote_sender_id()
	connected_players[new_player_id] = new_player_info
	
	# 服务器将完整的玩家列表发送给所有客户端
	rpc("update_player_list", connected_players)

# 所有人执行：刷新本地的玩家列表
@rpc("authority", "reliable","call_local")
func update_player_list(new_list: Dictionary):
	connected_players = new_list
	player_list_changed.emit() # 触发UI更新

# ==========================================
# 6. 为你的 XVSX 架构【预留的扩展接口】
# ==========================================

# 预留接口A：玩家在大厅点击加入队伍
@rpc("any_peer", "call_local", "reliable")
func rpc_request_change_team(team_id: int):
	# 此处留白：未来在这里调用 GameModeManager 进行 2-5 人规则校验
	pass

# 预留接口B：玩家选择职位
@rpc("any_peer", "call_local", "reliable")
func rpc_request_change_job(job_id: String):
	# 此处留白：未来在这里验证该队伍是否已经有舰长了
	pass

# 预留接口C：加载战斗场景 (太空战舰场景)
@rpc("authority", "call_local", "reliable")
func rpc_load_combat_level(level_path: String):
	# 切换场景的逻辑，利用 call_local 让服务器和客户端同时加载
	get_tree().change_scene_to_file(level_path)

# ==========================================
# 7. 底层断线清理
# ==========================================
func _on_peer_connected(id: int):
	print("玩家连入, ID: ", id)

func _on_peer_disconnected(id: int):
	print("玩家断开, ID: ", id)
	if multiplayer.is_server():
		connected_players.erase(id)
		rpc("update_player_list", connected_players) # 同步给其他人

func _on_connection_failed():
	multiplayer.multiplayer_peer = null
	connection_failed.emit()

func _on_server_disconnected():
	multiplayer.multiplayer_peer = null
	connected_players.clear()
	server_disconnected.emit()
