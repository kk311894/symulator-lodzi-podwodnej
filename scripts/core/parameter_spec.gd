class_name ParameterSpec
extends RefCounted
## Declarative specification of a single configurable UI parameter.
## Adding a new setting to the application requires adding a property to
## SimulationConfig and registering a single ParameterSpec entry.

# Supported UI widget types rendered by ParameterBuilder.
enum ControlKind {
	INT,
	FLOAT,
	BOOL,
	OPTION,
}

# Metadata describing where and how the parameter appears in the UI.
var section: String = ""
var property_name: String = ""
var label: String = ""
var kind: ControlKind = ControlKind.INT

# Numeric constraints (used by INT controls).
var min_value: float = 0.0
var max_value: float = 100.0
var step: float = 1.0
var suffix: String = ""

# Dropdown items as { "label": String, "value": Variant } (used by OPTION controls).
var options: Array[Dictionary] = []

# Tooltip text and whether changes apply immediately without pressing a button.
var tooltip: String = ""
var live_update: bool = true


## Creates a specification for an integer SpinBox control.
static func make_int(
	p_section: String,
	p_property: String,
	p_label: String,
	p_min: int,
	p_max: int,
	p_step: int = 1,
	p_suffix: String = "",
	p_live: bool = false,
	p_tooltip: String = ""
) -> ParameterSpec:
	var spec := ParameterSpec.new()
	spec.section = p_section
	spec.property_name = p_property
	spec.label = p_label
	spec.kind = ControlKind.INT
	spec.min_value = float(p_min)
	spec.max_value = float(p_max)
	spec.step = float(p_step)
	spec.suffix = p_suffix
	spec.live_update = p_live
	spec.tooltip = p_tooltip
	return spec


## Creates a specification for a floating-point SpinBox control.
static func make_float(
	p_section: String,
	p_property: String,
	p_label: String,
	p_min: float,
	p_max: float,
	p_step: float = 0.1,
	p_suffix: String = "",
	p_live: bool = true,
	p_tooltip: String = ""
) -> ParameterSpec:
	var spec := ParameterSpec.new()
	spec.section = p_section
	spec.property_name = p_property
	spec.label = p_label
	spec.kind = ControlKind.FLOAT
	spec.min_value = p_min
	spec.max_value = p_max
	spec.step = p_step
	spec.suffix = p_suffix
	spec.live_update = p_live
	spec.tooltip = p_tooltip
	return spec


## Creates a specification for a boolean CheckBox control.
static func make_bool(
	p_section: String,
	p_property: String,
	p_label: String,
	p_live: bool = true,
	p_tooltip: String = ""
) -> ParameterSpec:
	var spec := ParameterSpec.new()
	spec.section = p_section
	spec.property_name = p_property
	spec.label = p_label
	spec.kind = ControlKind.BOOL
	spec.live_update = p_live
	spec.tooltip = p_tooltip
	return spec


## Creates a specification for a dropdown OptionButton control.
static func make_option(
	p_section: String,
	p_property: String,
	p_label: String,
	p_options: Array[Dictionary],
	p_live: bool = false,
	p_tooltip: String = ""
) -> ParameterSpec:
	var spec := ParameterSpec.new()
	spec.section = p_section
	spec.property_name = p_property
	spec.label = p_label
	spec.kind = ControlKind.OPTION
	spec.options = p_options
	spec.live_update = p_live
	spec.tooltip = p_tooltip
	return spec