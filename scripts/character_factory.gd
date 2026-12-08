class_name CharacterFactory
extends RefCounted
## Chooses between the CC0 FBX models and the code-built Humanoid.

const PALETTES := {
	"rakib": {
		"skin": Color(0.66, 0.47, 0.34), "hair": Color(0.05, 0.04, 0.04),
		"shirt": Color(0.07, 0.07, 0.09), "pants": Color(0.11, 0.11, 0.13),
		"vest": Color(0.14, 0.15, 0.12), "boots": Color(0.75, 0.12, 0.14),
		"accent": Color(0.86, 0.14, 0.16), "helmet": false, "mask": false,
		"show_weapon": true, "weapon": "rifle", "outfit": "rakib_street",
	},
	"terrorist": {
		"skin": Color(0.62, 0.44, 0.31), "hair": Color(0.06, 0.05, 0.04),
		"shirt": Color(0.16, 0.14, 0.12), "pants": Color(0.18, 0.17, 0.15),
		"vest": Color(0.07, 0.07, 0.07), "boots": Color(0.06, 0.05, 0.05),
		"accent": Color(0.72, 0.12, 0.1), "helmet": false, "mask": true, "bandana": true,
		"show_weapon": true, "weapon": "rifle",
	},
	"don": {
		"skin": Color(0.6, 0.42, 0.3), "hair": Color(0.04, 0.03, 0.03),
		"shirt": Color(0.07, 0.07, 0.08), "pants": Color(0.07, 0.07, 0.08),
		"vest": Color(0.1, 0.09, 0.09), "boots": Color(0.05, 0.05, 0.05),
		"accent": Color(0.9, 0.7, 0.25), "helmet": false, "mask": false,
		"suit": true, "scale": 1.12, "bulk": 1.12,
		"show_weapon": true, "weapon": "smg",
	},
	"eva": {
		"skin": Color(0.75, 0.57, 0.44), "hair": Color(0.06, 0.05, 0.05),
		"shirt": Color(0.16, 0.46, 0.5), "pants": Color(0.56, 0.56, 0.53),
		"vest": Color(0.2, 0.34, 0.35), "boots": Color(0.15, 0.14, 0.13),
		"accent": Color(0.9, 0.5, 0.4), "helmet": false, "mask": false,
		"long_hair": true, "scale": 0.93,
		"show_weapon": false,
	},
}

const MODELS := {
	"rakib": "res://assets/models/rakib.fbx",
	"don": "res://assets/models/don.fbx",
	"eva": "res://assets/models/eva.fbx",
	"terrorist": "res://assets/models/terrorist.fbx",
}

const USE_MODEL := {
	"rakib": true, "don": true, "eva": true, "terrorist": true,
}


static func create(kind: String, extra: Dictionary = {}) -> CharVisual:
	var pal: Dictionary = (PALETTES.get(kind, {}) as Dictionary).duplicate()
	pal.merge(extra, true)

	var visual: CharVisual = null
	if Globals.use_external_models and bool(USE_MODEL.get(kind, false)) and MODELS.has(kind):
		var height := 1.78
		if kind == "eva":
			height = 1.66
		elif kind == "don":
			height = 1.92
		visual = ModelVisual.try_create(str(MODELS[kind]), height, 180.0)
	if visual == null:
		visual = Humanoid.new()
	visual.setup(pal)
	return visual
