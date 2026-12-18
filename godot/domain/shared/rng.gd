class_name Rng
extends RefCounted
## Hasard deterministe du jeu : mulberry32, identique a `src/domain/shared/rng.ts`.
## Les calculs restent sur 32 bits non signes (entiers 64 bits masques).

const FNV_OFFSET_BASIS := 2166136261
const FNV_PRIME := 16777619
const MASK_32 := 0xFFFFFFFF

var _state: int


func _init(seed: int) -> void:
	_state = seed & MASK_32


## Prochain nombre dans [0, 1), comme `createRng(seed)()` en TypeScript.
func next() -> float:
	_state = (_state + 0x6d2b79f5) & MASK_32
	var t := imul(_state ^ (_state >> 15), 1 | _state)
	var mixed := imul(t ^ (t >> 7), 61 | t)
	t = ((t + mixed) & MASK_32) ^ t
	return float((t ^ (t >> 14)) & MASK_32) / 4294967296.0


## Multiplication 32 bits, signe importe peu : seuls les 32 bits bas comptent.
static func imul(a: int, b: int) -> int:
	return ((a & MASK_32) * (b & MASK_32)) & MASK_32


## Hash FNV-1a d'une chaine, par unites UTF-16 comme `charCodeAt` en JavaScript.
static func hash_string(text: String) -> int:
	var h := FNV_OFFSET_BASIS
	for index in text.length():
		var code := text.unicode_at(index)
		if code <= 0xFFFF:
			h = imul(h ^ code, FNV_PRIME)
		else:
			code -= 0x10000
			h = imul(h ^ (0xD800 | (code >> 10)), FNV_PRIME)
			h = imul(h ^ (0xDC00 | (code & 0x3FF)), FNV_PRIME)
	return h
