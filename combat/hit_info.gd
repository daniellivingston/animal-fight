class_name HitInfo
extends RefCounted
## The numbers behind one hit, for the training overlay and future effects.

var attacker_name := ""
var move_name := ""
## The attacker's move (see [Moveset]), or "" when it wasn't one of its own.
var slot := &""
var damage := 0.0
## Where it touched, in units, for the effects. Infinite when nobody knows.
var at := Vector2.INF
var knockback := 0.0
## Launch angle before DI, in degrees.
var angle := 0.0
## Launch angle after DI, in degrees (set when the launch happens).
var final_angle := 0.0
## Initial launch speed in units/frame (set when the launch happens).
var launch_speed := 0.0
var hitstun := 0
var hitlag := 0
var tumble := false
var shielded := false
## Took the damage without flinching (see [member MoveData.armor_from]).
var armored := false
var crouch_cancelled := false
## Landed on exactly the percent the move likes best (see [member HitboxData.jackpot_percent]).
var jackpot := false
var stale_multiplier := 1.0
