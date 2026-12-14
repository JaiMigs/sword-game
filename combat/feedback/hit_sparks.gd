extends CPUParticles2D
## One-shot impact particle burst that frees itself once finished.


func play_burst(is_finisher: bool) -> void:
	if is_finisher:
		amount = 18
		color = Color(1.0, 0.92, 0.55, 1.0)
	else:
		amount = 10
		color = Color(0.85, 0.96, 1.0, 1.0)

	if not finished.is_connected(queue_free):
		finished.connect(queue_free)
	emitting = true
