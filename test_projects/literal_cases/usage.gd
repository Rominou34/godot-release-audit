extends Node

func example():
	Input.is_action_pressed("jump")
	Input.is_action_pressed("ui_accept")
	Input.is_action_pressed("missing_action")
	Input.is_action_pressed("dynamic_" + name)
	Input.get_axis(&"jump", &"missing_axis")
	load("res://exists.tscn")
	load("res://missing.tscn")
	load("res://dynamic_" + name)
	# Input.is_action_pressed("comment")
	# load("res://comment.tscn")
	var text = 'Input.is_action_pressed("inside_string")'
	var multi = """
	load("res://inside_string.tscn")
	"""
