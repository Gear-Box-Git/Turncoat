class_name MoveTune
extends RefCounted
## Every number the movement is built from. The metrics table in
## docs/ARCHITECTURE.md follows from these; tests/sim/test_movement*.gd check it.

const RADIUS := 0.3
const HEIGHT := 1.7
const LOW_HEIGHT := 0.85 ## sliding and rolling

const WALK := 1.6
const JOG := 4.6
const SPRINT := 7.4
const CHAIN_SPEED := 1.0 ## more, at the end of a long run without a stop
const WALK_STICK := 0.55 ## stick travel under this is a walk
const CARRY_MAX := 3.0
const ACCEL := 34.0
const SPRINT_ACCEL := 16.0
const BRAKE := 30.0

const GRAV_UP := 13.0
const GRAV_DOWN := 17.8 ## falls faster than it rises
const FALL_MAX := 32.0
const JUMP_STAND := 4.7 ## 0.85 m
const JUMP_RUN := 5.5 ## 1.16 m
const JUMP_STAND_PLANAR := 3.3
const AIR_STEER := 8.0
const TURN_GRACE := 0.15 ## a jump still follows a stick that was on its way round
const TURN_RATE := 90.0
const COYOTE := 0.13
const BUFFER := 0.16

const TIMED_THROW := 0.1 ## seconds either side of the best moment to let go of a line
const TIMED_LANDING := 0.2 ## seconds before touch-down that slide may be pressed
const TIMED_LATE := 0.1 ## or after it
const TIMED_GAIN := 1.0 ## m/s more than came in
const TIMED_MAX := 9.4
const TIMED_FADE := 4.0 ## m/s lost each second while running on faster than the legs go

const LINE_TAP := 0.25 ## jump held longer than this asks for a line overhead

const STEP := 0.52
const VAULT := 1.22
const HANG := 1.85 ## hands above the feet
const REACH_UP := 1.95 ## highest catch above the feet
const REACH_OUT := 0.5 ## beyond the body
const RUNUP_RISE := 1.95 ## feet gained running up a wall
const RUNUP_SPEED := 5.8
const WALL_FACE := 0.62 ## a wall is run up when met within about 50 degrees of square
const WALL_GAP := 0.34 ## body centre to wall when hanging

const DROP_SOFT := 4.05
const DROP_ROLL := 9.0
const DROP_DEADLY := 14.0

const SLIDE_MIN := 2.4
const SLIDE_START := 7.6
const SLIDE_DRAG := 3.6
const BANNER_FAST := 8.0
const BANNER_SLOW := 2.2
const CLIMB := 2.3
const CLIMB_FAST := 3.4
const CLIMB_ASIDE := 0.45 ## a trellis or ladder is taken from this far to its side
const SHIMMY := 1.3
const SHIMMY_FAST := 2.2
