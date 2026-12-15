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


func play_defeat_burst() -> void:
	amount = 24
	lifetime = 0.35
	initial_velocity_min = 75.0
	initial_velocity_max = 185.0
	scale_amount_min = 2.5
	scale_amount_max = 4.5
	color = Color(0.95, 0.38, 0.34, 1.0)
	if not finished.is_connected(queue_free):
		finished.connect(queue_free)
	emitting = true
