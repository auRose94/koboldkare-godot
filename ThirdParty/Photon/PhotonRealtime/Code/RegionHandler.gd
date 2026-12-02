extends RefCounted
# RegionHandler for single-player Godot (network omitted)
# This is a simplified port of the Unity C# script, with all Photon networking removed.
# It simulates region pings with fixed values and provides a basic interface.

class RegionPinger:
    var region: Dictionary
    var done: bool = false
    var current_attempt: int = 0
    var on_done_call: Callable

    func _init(region: Dictionary, on_done_callback: Callable) -> void:
        self.region = region
        self.on_done_call = on_done_callback
        region["ping"] = 9999
        done = false

    func start() -> bool:
        # Simulate ping: set ping to 0 and mark done
        region["ping"] = 0
        done = true
        on_done_call.call(region)
        return true

    func get_results() -> String:
        return str(region["code"]) + ": " + str(region["ping"])


var enabled_regions: Array = []
var best_region_cache: Dictionary = {}
var available_region_codes: String = ""
var pinger_list: Array = []
var on_complete_call: Callable
var is_pinging: bool = false
var previous_summary_provided: String = ""

func _init(master_server_port_override: int = 0) -> void:
    # Port override not needed in single-player
    pass

func set_regions(regions: Array, servers: Array) -> void:
    if regions.size() != servers.size():
        return
    best_region_cache = {}
    enabled_regions.clear()
    for i in range(regions.size()):
        var region = {"code": regions[i], "host": servers[i], "ping": 9999}
        enabled_regions.append(region)
    available_region_codes = ",".join(regions)

func ping_minimum_of_regions(on_complete_callback: Callable, previous_summary: String) -> bool:
    if enabled_regions.is_empty():
        return false
    if is_pinging:
        return false
    is_pinging = true
    on_complete_call = on_complete_callback
    previous_summary_provided = previous_summary

    # Simplified: start all pings (they complete immediately)
    pinger_list.clear()
    for region in enabled_regions:
        var pinger = RegionPinger.new(region, Callable(self, "_on_region_done"))
        pinger_list.append(pinger)
        pinger.start()

    # Since pings are simulated, they all finish immediately; trigger completion
    _on_all_regions_done()
    return true

func _on_region_done(region: Dictionary) -> void:
    # Check if all pings are done
    for pinger in pinger_list:
        if not pinger.done:
            return
    _on_all_regions_done()

func _on_all_regions_done() -> void:
    is_pinging = false
    # Sort by ping (ascending)
    enabled_regions.sort_custom(func(a, b): return a["ping"] < b["ping"])
    best_region_cache = enabled_regions[0]
    on_complete_call.call(self)

func get_results() -> String:
    var sb = "Region Pinging Result: " + str(best_region_cache) + "\n"
    for pinger in pinger_list:
        sb += pinger.get_results() + "\n"
    sb += "Previous summary: " + previous_summary_provided
    return sb

func get_best_region() -> Dictionary:
    return best_region_cache

func get_summary_to_cache() -> String:
    if best_region_cache.size() > 0:
        return best_region_cache["code"] + ";" + str(best_region_cache["ping"]) + ";" + available_region_codes
    return available_region_codes