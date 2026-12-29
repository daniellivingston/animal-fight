class_name GameFingerprint
## A number that differs between versions of the game with different characters,
## stats, moves or stage lists. (A changed stage needs a new [constant NetConfig.PROTOCOL].) Two such versions would simulate different fights, so online
## play refuses to start one. (Browsers can keep an old version around.)


static func of(roster: Array[FighterData], stages: Array[StageData] = []) -> int:
	var values: Array = []
	for data in roster:
		values.append(data.display_name)
		_collect(data.stats, values)
		_collect(data.moveset, values)
	for stage in stages:
		values.append(stage.display_name)
	return hash(var_to_bytes(values)) & 0xffffffff


## Appends every exported value of [param resource] and the resources in it.
static func _collect(resource: Resource, values: Array) -> void:
	for property in resource.get_property_list():
		if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE == 0 or property.usage & PROPERTY_USAGE_STORAGE == 0:
			continue
		var value: Variant = resource.get(property.name)
		if value is Resource:
			_collect(value, values)
		elif value is Array:
			for item: Variant in value:
				if item is Resource:
					_collect(item, values)
				else:
					values.append(item)
		else:
			values.append(value)
