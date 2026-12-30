class_name PlayerIntent
extends RefCounted
## One tick of what the player wants. Filled by the human controls, a test bot
## or a replay ghost; the controller never reads Input itself.

var dir := Vector3.ZERO ## world-space, horizontal, length 0..1 (<0.55 is a walk)
var look := Vector3.FORWARD ## camera forward
var run := false
var jump := false ## pressed this tick
var jump_held := false
var slide := false ## held: slide on the ground and on banners
var interact := false ## pressed this tick
var interact_held := false
var let_go := false ## pressed this tick: drop, or bow when standing
