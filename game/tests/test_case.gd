class_name TestCase
extends Node

var failures: Array[String] = []
var checks := 0


func check(ok: bool, msg := "check failed") -> void:
	checks += 1
	if not ok:
		failures.append(msg)


func eq(got: Variant, want: Variant, msg := "") -> void:
	checks += 1
	if got != want:
		failures.append("%s: got %s, want %s" % [msg, got, want])


func near(got: float, want: float, tol := 0.01, msg := "") -> void:
	checks += 1
	if absf(got - want) > tol:
		failures.append("%s: got %f, want %f" % [msg, got, want])
