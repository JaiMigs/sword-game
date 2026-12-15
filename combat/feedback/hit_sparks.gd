extends CPUParticles2D
## One-shot impact particle burst that frees itself once finished.


func play_burst(is_finisher: bool) -> void:
	if is_finisher:
		amount = 18
		color = Color(1.0, 0.92, 0.55, 1.0)
	else:
		amount = 10
		color = Color(0.85, 0.96, 1.0, 1.0)
	_start_one_shot()


func play_defeat_burst() -> void:
	amount = 24
	lifetime = 0.35
	initial_velocity_min = 75.0
	initial_velocity_max = 185.0
	scale_amount_min = 2.5
	scale_amount_max = 4.5
	color = Color(0.95, 0.38, 0.34, 1.0)
	_start_one_shot()


func play_dodge_counter_burst() -> void:
	amount = 16
	lifetime = 0.26
	initial_velocity_min = 70.0
	initial_velocity_max = 165.0
	scale_amount_min = 2.0
	scale_amount_max = 3.5
	color = Color(0.42, 0.96, 1.0, 1.0)
	_start_one_shot()


func play_parry_clash_burst() -> void:
	amount = 22
	lifetime = 0.28
	initial_velocity_min = 90.0
	initial_velocity_max = 210.0
	scale_amount_min = 2.5
	scale_amount_max = 4.2
	color = Color(1.0, 0.90, 0.35, 1.0)
	_start_one_shot()


func play_break_shatter_burst() -> void:
	amount = 28
	lifetime = 0.38
	initial_velocity_min = 95.0
	initial_velocity_max = 225.0
	scale_amount_min = 2.8
	scale_amount_max = 4.8
	color = Color(1.0, 0.72, 0.22, 1.0)
	_start_one_shot()


func play_shadow_dash_burst() -> void:
	amount = 16
	lifetime = 0.24
	initial_velocity_min = 65.0
	initial_velocity_max = 155.0
	scale_amount_min = 2.0
	scale_amount_max = 3.6
	color = Color(0.76, 0.44, 1.0, 1.0)
	_start_one_shot()


func _start_one_shot() -> void:
	if not finished.is_connected(queue_free):
		finished.connect(queue_free)
	emitting = true
