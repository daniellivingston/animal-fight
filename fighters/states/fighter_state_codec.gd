class_name FighterStateCodec
## Turns a [FighterState] into plain values and back, for rollback snapshots
## and for sending a fighter over the network (see [method Fighter.save_state]).
## Add new states to [enum Kind] and both functions: the rollback test fails for
## states that aren't here.

enum Kind {
	IDLE, WALK, DASH, RUN, RUN_BRAKE, CROUCH, JUMP_SQUAT, AIR, LANDING, ATTACK,
	SHIELD, SHIELD_BREAK, DODGE, AIR_DODGE, HITSTUN, KNOCKDOWN, GRAB_HOLD, PUMMEL,
	THROW, GRABBED, GRAB_RELEASE, LEDGE_HANG, LEDGE_ACTION, KO, RESPAWN, CARRY,
}

static var _kinds: Dictionary[Script, Kind] = {}


static func kind_of(state: FighterState) -> Kind:
	if _kinds.is_empty():
		_kinds = {
			IdleState: Kind.IDLE, WalkState: Kind.WALK, DashState: Kind.DASH, RunState: Kind.RUN,
			RunBrakeState: Kind.RUN_BRAKE, CrouchState: Kind.CROUCH, JumpSquatState: Kind.JUMP_SQUAT,
			AirState: Kind.AIR, LandingState: Kind.LANDING, AttackState: Kind.ATTACK,
			ShieldState: Kind.SHIELD, ShieldBreakState: Kind.SHIELD_BREAK, DodgeState: Kind.DODGE,
			AirDodgeState: Kind.AIR_DODGE, HitstunState: Kind.HITSTUN, KnockdownState: Kind.KNOCKDOWN,
			GrabHoldState: Kind.GRAB_HOLD, PummelState: Kind.PUMMEL, ThrowState: Kind.THROW,
			GrabbedState: Kind.GRABBED, GrabReleaseState: Kind.GRAB_RELEASE,
			LedgeHangState: Kind.LEDGE_HANG, LedgeActionState: Kind.LEDGE_ACTION, KOState: Kind.KO,
			RespawnState: Kind.RESPAWN, CarryState: Kind.CARRY,
		}
	return _kinds[state.get_script() as Script]


## A state of [param kind] for [param fighter], to be filled in by
## [method FighterState.load_fields]. Doesn't enter it.
static func create(kind: Kind, fighter: Fighter) -> FighterState:
	match kind:
		Kind.IDLE:
			return IdleState.new(fighter)
		Kind.WALK:
			return WalkState.new(fighter)
		Kind.DASH:
			return DashState.new(fighter)
		Kind.RUN:
			return RunState.new(fighter)
		Kind.RUN_BRAKE:
			return RunBrakeState.new(fighter, false)
		Kind.CROUCH:
			return CrouchState.new(fighter)
		Kind.JUMP_SQUAT:
			return JumpSquatState.new(fighter, false)
		Kind.AIR:
			return AirState.new(fighter)
		Kind.LANDING:
			return LandingState.new(fighter, 0)
		Kind.ATTACK:
			return AttackState.new(fighter, &"", null)
		Kind.SHIELD:
			return ShieldState.new(fighter)
		Kind.SHIELD_BREAK:
			return ShieldBreakState.new(fighter)
		Kind.DODGE:
			return DodgeState.new(fighter, &"", 0, Vector2i.ZERO, 0.0, false)
		Kind.AIR_DODGE:
			return AirDodgeState.new(fighter, Vector2.ZERO)
		Kind.HITSTUN:
			return HitstunState.new(fighter, 0, false)
		Kind.KNOCKDOWN:
			return KnockdownState.new(fighter)
		Kind.GRAB_HOLD:
			return GrabHoldState.new(fighter, null)
		Kind.PUMMEL:
			return PummelState.new(fighter, null, fighter.moveset.pummel)
		Kind.THROW:
			return ThrowState.new(fighter, null, &"", null)
		Kind.GRABBED:
			return GrabbedState.new(fighter, null)
		Kind.GRAB_RELEASE:
			return GrabReleaseState.new(fighter, fighter)
		Kind.LEDGE_HANG:
			return LedgeHangState.new(fighter)
		Kind.LEDGE_ACTION:
			return LedgeActionState.new(fighter, LedgeActionState.Kind.CLIMB)
		Kind.KO:
			return KOState.new(fighter)
		Kind.RESPAWN:
			return RespawnState.new(fighter)
		Kind.CARRY:
			return CarryState.new(fighter, null)
	return IdleState.new(fighter)
