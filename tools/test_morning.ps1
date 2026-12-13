[CmdletBinding()]
param([string] $Godot = $env:GODOT_BIN)
$ErrorActionPreference = 'Stop'
if (-not $Godot) { throw 'Set GODOT_BIN to the pinned Godot console executable.' }
$project = Join-Path $PSScriptRoot '../像素'
$cases = @(
    'morning/tests/test_content', 'morning/tests/test_quest', 'morning/tests/test_store',
    'actors/tests/test_actors', 'audio/tests/test_soundscape', 'world/tests/test_landscape',
    'world/tests/test_street', 'morning/tests/test_encounter', 'morning/tests/test_coil',
    'ui/tests/test_paper', 'ui/tests/test_imprint', 'ui/tests/test_ledger',
    'arrival/tests/test_tickets', 'ui/tests/test_receipt',
    'world/tests/test_hamlet', 'world/tests/test_morning_loop',
    'banquet/rules/tests/test_supper', 'banquet/setting/tests/test_porch',
    'banquet/cast/tests/test_cast', 'banquet/tests/test_banquet',
    'life/tests/test_diary',
    'life/tests/test_population',
    'life/tests/test_people',
    'life/tests/test_controls', 'life/tests/test_talents', 'life/tests/test_life_loop',
    'life/tests/test_delivery', 'life/tests/test_kitchen', 'life/tests/test_fishing', 'life/tests/test_pond',
    'life/tests/test_set', 'life/tests/test_lighting',
    'life/tests/test_stories', 'life/tests/test_vignettes', 'life/tests/test_return_visits', 'life/tests/test_interrupt',
    'life/tests/test_crater', 'life/tests/test_pit', 'life/tests/test_pit_routes',
    'life/tests/test_pit_departure',
    'life/tests/test_visit', 'life/tests/test_market', 'life/tests/test_yard', 'life/tests/test_dinners', 'life/tests/test_celebrations',
    'life/tests/test_skill_routes', 'life/tests/test_keepsakes', 'life/tests/test_intent',
    'life/tests/test_courtesy', 'life/tests/test_rain', 'life/tests/test_sundries',
    'life/tests/test_five_days',
    'life/tests/test_dawn_break', 'life/tests/test_meal_loop', 'life/tests/test_host_gifts', 'life/tests/test_proof', 'life/tests/test_double_table',
    'life/tests/test_cooling',
    'life/tests/test_deferred',
    'life/tests/test_visitors',
    'life/tests/test_safestops',
    'life/tests/test_voyagers',
    'life/tests/test_thresholds', 'life/tests/test_addresses',
    'life/tests/test_bindings',
    'life/tests/test_homecoming', 'life/tests/test_routines',
    'life/tests/test_uncle',
    'life/tests/test_pier_dish',
    'life/tests/test_keeps_models',
    'life/tests/test_remembered', 'life/tests/test_use_keeps',
    'life/tests/test_passers',
    'life/tests/test_dog_story', 'life/tests/test_fetch',
    'life/tests/test_companions',
    'life/tests/test_letters', 'life/tests/test_redirect', 'life/tests/test_portable_letters',
    'life/tests/test_landmarks',
    'life/tests/test_dock_eye',
    'life/tests/test_bell', 'life/tests/test_board', 'life/tests/test_rolling_egg',
    'life/tests/test_trail', 'life/tests/test_receipt',
    'life/tests/test_company',
    'life/tests/test_cards', 'life/tests/test_sight',
    'life/tests/test_tea_paint', 'life/tests/test_still_water', 'life/tests/test_veranda',
    'life/tests/test_toys',
    'life/tests/test_teach', 'life/tests/test_learner',
    'life/tests/test_freight', 'life/tests/test_lift', 'life/tests/test_tailwind', 'life/tests/test_lane', 'life/tests/test_mix',
    'life/tests/test_clear_view',
    'life/tests/test_tea_knot',
    'life/tests/test_curtain',
    'life/tests/test_classmates', 'life/tests/test_street',
    'life/tests/test_work_view',
    'life/tests/test_chores', 'life/tests/test_work_paint',
    'life/tests/test_bus', 'life/tests/test_posts',
    'life/tests/test_tour', 'life/tests/test_fronts',
    'life/tests/test_teapot',
    'life/tests/test_tile',
    'life/tests/test_sightline',
    'life/tests/test_steam',
    'life/tests/test_chimes', 'life/tests/test_prompt_space',
    'life/tests/test_cat_door', 'life/tests/test_words',
    'life/tests/test_sniff', 'life/tests/test_powder', 'life/tests/test_powder_limit', 'life/tests/test_crossing',
    'life/tests/test_arc_hint',
    'life/tests/test_irrigation',
    'life/tests/test_sunbreak',
    'life/tests/test_two_scents'
)
foreach ($case in $cases) {
    Write-Host "Running $case"
    $result = & $Godot --headless --fixed-fps 60 --path $project --script "res://wu_village/$case.gd" 2>&1
    $code = $LASTEXITCODE
    $result | ForEach-Object { Write-Host $_ }
    if ($code -ne 0 -or $result -match 'SCRIPT ERROR:|SHADER ERROR:|Parse Error:|^ERROR:|ObjectDB (?:instances? (?:was |were )?leaked)') {
        throw "Failed $case (exit $code)"
    }
}
Write-Host "PASSED $($cases.Count) morning suites"
