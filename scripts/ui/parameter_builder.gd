class_name ParameterBuilder
extends RefCounted
## Builds standard Godot UI controls from declarative ParameterSpec definitions
## and keeps them synchronized with a SimulationConfig instance.

# Guard flag that prevents feedback loops while syncing UI values.
var _syncing: bool = false

# Maps each property_name (String) to a Callable that updates its UI widget.
var _refresh_callbacks: Dictionary = {}


## Clears the target container and populates it with widgets matching each spec.
func build_section(
	container: VBoxContainer,
	specs: Array[ParameterSpec],
	config: SimulationConfig,
	on_value_changed: Callable
) -> void:
	for child in container.get_children():
		child.queue_free()

	for spec in specs:
		match spec.kind:
			ParameterSpec.ControlKind.INT:
				_add_spinbox_row(container, spec, config, true, on_value_changed)
			ParameterSpec.ControlKind.FLOAT:
				_add_spinbox_row(container, spec, config, false, on_value_changed)
			ParameterSpec.ControlKind.BOOL:
				_add_checkbox_row(container, spec, config, on_value_changed)
			ParameterSpec.ControlKind.OPTION:
				_add_option_row(container, spec, config, on_value_changed)


## Updates all generated UI widgets to reflect the current values in config.
func sync_from_config(config: SimulationConfig) -> void:
	_syncing = true
	for prop_name: String in _refresh_callbacks.keys():
		var cb: Callable = _refresh_callbacks[prop_name]
		if cb.is_valid():
			cb.call(config.get(prop_name))
	_syncing = false


## Creates a horizontal row with a Label on the left and an int/float SpinBox on the right.
func _add_spinbox_row(
	parent: VBoxContainer,
	spec: ParameterSpec,
	config: SimulationConfig,
	is_int: bool,
	on_value_changed: Callable
) -> void:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.tooltip_text = spec.tooltip

	var lbl := Label.new()
	lbl.text = spec.label
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.tooltip_text = spec.tooltip
	row.add_child(lbl)

	var spin := SpinBox.new()
	spin.min_value = spec.min_value
	spin.max_value = spec.max_value
	spin.step = spec.step
	spin.rounded = is_int
	spin.suffix = spec.suffix
	spin.custom_minimum_size = Vector2(118.0, 0.0)
	spin.value = float(config.get(spec.property_name))
	spin.tooltip_text = spec.tooltip
	spin.value_changed.connect(func(val: float) -> void:
		if _syncing:
			return
		var typed_val: Variant
		if is_int:
			typed_val = int(round(val))
		else:
			typed_val = val
		config.set(spec.property_name, typed_val)
		on_value_changed.call(spec, typed_val)
	)
	row.add_child(spin)
	parent.add_child(row)

	# Register a refresh callback so reset/external changes can update the widget.
	_refresh_callbacks[spec.property_name] = func(val: Variant) -> void:
		spin.set_value_no_signal(float(val))


## Creates a single CheckBox bound to a boolean config property.
func _add_checkbox_row(
	parent: VBoxContainer,
	spec: ParameterSpec,
	config: SimulationConfig,
	on_value_changed: Callable
) -> void:
	var check := CheckBox.new()
	check.text = spec.label
	check.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	check.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	check.button_pressed = bool(config.get(spec.property_name))
	check.tooltip_text = spec.tooltip
	check.toggled.connect(func(pressed: bool) -> void:
		if _syncing:
			return
		config.set(spec.property_name, pressed)
		on_value_changed.call(spec, pressed)
	)
	parent.add_child(check)

	_refresh_callbacks[spec.property_name] = func(val: Variant) -> void:
		check.set_pressed_no_signal(bool(val))


## Creates a Label above an OptionButton dropdown bound to a config property.
func _add_option_row(
	parent: VBoxContainer,
	spec: ParameterSpec,
	config: SimulationConfig,
	on_value_changed: Callable
) -> void:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 2)
	box.tooltip_text = spec.tooltip

	var lbl := Label.new()
	lbl.text = spec.label
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.tooltip_text = spec.tooltip
	box.add_child(lbl)

	var opt := OptionButton.new()
	opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opt.fit_to_longest_item = false
	opt.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	opt.tooltip_text = spec.tooltip

	var current_val: Variant = config.get(spec.property_name)
	var selected_idx := 0
	for i in range(spec.options.size()):
		var item: Dictionary = spec.options[i]
		opt.add_item(str(item["label"]), i)
		opt.set_item_metadata(i, item["value"])
		if item["value"] == current_val:
			selected_idx = i
	opt.select(selected_idx)

	opt.item_selected.connect(func(index: int) -> void:
		if _syncing:
			return
		var chosen: Variant = opt.get_item_metadata(index)
		config.set(spec.property_name, chosen)
		on_value_changed.call(spec, chosen)
	)
	box.add_child(opt)
	parent.add_child(box)

	_refresh_callbacks[spec.property_name] = func(val: Variant) -> void:
		for i in range(opt.item_count):
			if opt.get_item_metadata(i) == val:
				opt.select(i)
				break