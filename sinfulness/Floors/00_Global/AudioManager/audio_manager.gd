extends AudioStreamPlayer2D

func change_music(_stream: AudioStream) -> void:
	stream = _stream
	play()
	pass
