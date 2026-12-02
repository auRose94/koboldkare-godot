extends Node

# SupportLogger - Simplified port from Unity's Photon SupportLogger to Godot 4.
# This is a single-player version, so all Photon network code has been removed.
# It logs basic info and provides placeholder methods for traffic stats.

var log_traffic_stats: bool = true
var ping_max: int = 0
var ping_min: int = 0
var start_stopwatch: float = 0.0
var initial_on_application_pause_skipped: bool = false

func _ready():
    log_basics()
    if start_stopwatch == 0.0:
        start_stopwatch = Time.get_ticks_msec() / 1000.0

func _exit_tree():
    # Cleanup if needed
    pass

func _notification(what):
    match what:
        NOTIFICATION_APPLICATION_PAUSED:
            if not initial_on_application_pause_skipped:
                initial_on_application_pause_skipped = true
                return
            print(get_formatted_timestamp() + " SupportLogger OnApplicationPause(true). Client: null")
        NOTIFICATION_WM_CLOSE_REQUEST:
            pass

func start_log_stats():
    var timer = Timer.new()
    timer.wait_time = 10
    timer.one_shot = false
    timer.autostart = true
    add_child(timer)
    timer.connect("timeout", Callable(self, "log_stats"))
    self._log_stats_timer = timer

func stop_log_stats():
    print("StopLogStats called (not implemented)")

func start_track_values():
    print("StartTrackValues called (not implemented)")

func stop_track_values():
    print("StopTrackValues called (not implemented)")

func get_formatted_timestamp() -> String:
    var elapsed = Time.get_ticks_msec() / 1000.0 - start_stopwatch
    var minutes = int(elapsed / 60)
    var seconds = int(elapsed) % 60
    var milliseconds = int((elapsed - int(elapsed)) * 1000)
    if minutes > 0:
        return "[%d:%d.%d]" % [minutes, seconds, milliseconds]
    else:
        return "[%d.%d]" % [seconds, milliseconds]

func track_values():
    # No client to track, so nothing to do
    pass

func log_stats():
    if log_traffic_stats:
        print(get_formatted_timestamp() + " SupportLogger LogStats: Ping min/max: %d/%d" % [ping_min, ping_max])

func log_basics():
    print(get_formatted_timestamp() + " SupportLogger Info: AppID: \"unknown\" AppVersion: \"unknown\" Client: v0.0 Build: Godot")