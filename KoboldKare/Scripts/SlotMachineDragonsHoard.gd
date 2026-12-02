extends Node3D

signal handle_pulled

@export var prize_text: Label
@export var rows: Array[Node]  # Expected to have .row_stopped and .stopped_slot
@export var handle: Node3D
@export var money: Node  # Must have a give(amount) method
@export var won_audio: AudioStream
@export var bigwin_audio: AudioStream
@export var failed_audio: AudioStream
@export var started_audio: AudioStream
@export var started_short_audio: AudioStream
@export var attract_audio: Array[AudioStream]
@export var game_aud: AudioStreamPlayer
@export var attract_aud: AudioStreamPlayer
@export var led_lights: MeshInstance3D

var prize_value: int = 0
var time_last_played: float = 0.0
var continuous_session_timeout: float = 8.0
var attract_mode_timeout: float = 20.0
var results_checked: bool = false

var _attract_running: bool = false
var _led_material: StandardMaterial3D

func _ready():
    # Cache the LED material
    if led_lights:
        _led_material = led_lights.get_active_material(0) as StandardMaterial3D
        if _led_material:
            _led_material.emission_enabled = true

    # Initialize attract mode timeout
    attract_mode_timeout = 20.0 + randf_range(5.0, 12.0)
    _attract_running = true
    _attract_loop()

func check_for_update():
    if rows[0].row_stopped and rows[1].row_stopped and rows[2].row_stopped and not results_checked:
        check_results()

func run_machine():
    if rows[0].row_stopped and rows[1].row_stopped and rows[2].row_stopped:
        started()
        _pull_handle()

func _pull_handle():
    # Handle rotation is commented out in original, so just emit signal and wait
    handle_pulled.emit()
    await get_tree().create_timer(0.2).timeout

func check_results():
    # Slot layout and payout logic (same as original)
    # 0 - Ring, 1 - Blue Stone, 2 - Gold Bar, 3 - Cup, 4 - Hoard,
    # 5 - Silver Coin, 6 - Scroll, 7 - Treasure Chest

    # Strip layout counts:
    # Silver Coin - 2, Gold Bar - 2, Cup - 2, Ring - 2, Hoard - 1,
    # Scroll - 1, Blue Stone - 1, Treasure Chest - 1

    # Design layout indices:
    # 00 GB, 01 CUP, 02 SC, 03 HOARD, 04 GB, 05 BS, 06 SC,
    # 07 RING, 08 CUP, 09 SCRL, 10 TC, 11 RING

    var slot0 = rows[0].stopped_slot
    var slot1 = rows[1].stopped_slot
    var slot2 = rows[2].stopped_slot

    # Triple matches
    if slot0 == "Silver Coin" and slot1 == "Silver Coin" and slot2 == "Silver Coin":
        prize_value = 20
        win()
    elif slot0 == "Gold Bar" and slot1 == "Gold Bar" and slot2 == "Gold Bar":
        prize_value = 40
        win()
    elif slot0 == "Cup" and slot1 == "Cup" and slot2 == "Cup":
        prize_value = 100
        win()
    elif slot0 == "Ring" and slot1 == "Ring" and slot2 == "Ring":
        prize_value = 300
        win()
    elif slot0 == "Hoard" and slot1 == "Hoard" and slot2 == "Hoard":
        prize_value = 500
        big_win()
    elif slot0 == "Blue Stone" and slot1 == "Blue Stone" and slot2 == "Blue Stone":
        prize_value = 1000
        big_win()
    elif slot0 == "Scroll" and slot1 == "Scroll" and slot2 == "Scroll":
        prize_value = 5000
        big_win()
    elif slot0 == "Treasure Chest" and slot1 == "Treasure Chest" and slot2 == "Treasure Chest":
        prize_value = 10000
        big_win()
    # Any ring
    elif slot0 == "Ring" or slot1 == "Ring" or slot2 == "Ring":
        prize_value += 5
        win()
    # Pair of rings
    elif (slot0 == "Ring" and slot1 == "Ring") or (slot1 == "Ring" and slot2 == "Ring"):
        prize_value += 25
        win()
    # Any three coinage (Silver, Gold, Hoard)
    elif (slot0 in ["Silver Coin", "Gold Bar", "Hoard"] and
          slot1 in ["Silver Coin", "Gold Bar", "Hoard"] and
          slot2 in ["Silver Coin", "Gold Bar", "Hoard"]):
        prize_value += 50
        win()
    else:
        failed()

    money.give(prize_value)
    results_checked = true

func win():
    prize_text.visible = true
    prize_text.text = " You Won: $" + str(prize_value)
    if game_aud and won_audio:
        game_aud.stream = won_audio
        game_aud.play()

func big_win():
    prize_text.visible = true
    prize_text.text = " BIG WINNER! $" + str(prize_value)
    if game_aud and bigwin_audio:
        game_aud.stream = bigwin_audio
        game_aud.play()

func failed():
    prize_text.visible = true
    prize_text.text = "Try your luck again!"
    if game_aud and failed_audio:
        game_aud.stream = failed_audio
        game_aud.play()

func started():
    if attract_aud:
        attract_aud.stop()

    var now = Time.get_ticks_msec() / 1000.0
    if now > continuous_session_timeout + time_last_played:
        if game_aud and started_audio:
            game_aud.stream = started_audio
            game_aud.play()
    else:
        if game_aud and started_short_audio:
            game_aud.stream = started_short_audio
            game_aud.play()

    time_last_played = now
    prize_value = 0
    prize_text.visible = false
    results_checked = false

    # Set LED emission to yellow * 5
    if _led_material:
        _led_material.emission_enabled = true
        _led_material.emission_color = Color.YELLOW
        _led_material.emission_energy_multiplier = 5.0

func _attract_loop():
    while _attract_running:
        await get_tree().create_timer(attract_mode_timeout).timeout
        var now = Time.get_ticks_msec() / 1000.0
        if time_last_played + attract_mode_timeout < now:
            if attract_aud:
                attract_aud.stop()
                if attract_audio.size() > 0:
                    attract_aud.stream = attract_audio[randi() % attract_audio.size()]
                    attract_aud.play()
            # Random LED flash
            if _led_material:
                _led_material.emission_enabled = true
                _led_material.emission_color = Color.YELLOW
                _led_material.emission_energy_multiplier = randf_range(-1.0, 1.0) * 5.0
            prize_text.visible = true
            prize_text.text = "Only $1 to Play!"