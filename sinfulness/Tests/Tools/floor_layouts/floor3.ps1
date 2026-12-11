# Floor3 layout for floor_maps.ps1 (dot-sourced): two big halls side by side (west hall with a gate, east pool hall), exit below the pool.
$W = 64; $H = 48
Init-Grid
Rect 6 37 17 44   # R1 entrance (SW)
Rect 4 12 24 31   # R2 west hall, gate in the north wall
Rect 35 10 59 26  # R3 east pool hall
Rect 44 32 59 43  # R4 exit with stairs (SE)
Rect 28 22 32 31  # R5 dead end between the halls
Rect 6 4 18 7     # R6 dead end above the west hall
Rect 25 12 34 14  # R2 -> R3
Rect 25 26 27 28  # R2 -> R5
Rect 18 40 43 42  # R1 -> R4 (south corridor, closes the loop)
Rect 11 32 12 32; Rect 11 33 12 36 'D'  # R2 -> R1 door
Rect 46 27 47 27; Rect 46 28 47 31 'D'  # R3 -> R4 door
Rect 9 8 10 11 'D'                      # R6 -> R2 door
$doorStyle = @{ '11,33' = 'o'; '46,28' = 'o'; '9,8' = 'o' }
$niches = @(@(22, 11), @(40, 9), @(30, 21))
$gates = @(, @(14, 10))
Rect 55 10 59 26 'W'
Rect 53 10 54 26 'P'
$platforms = @(@{ x0 = 53; y0 = 32; x1 = 59; y1 = 37; stairs = 56; pitX = 54; pitY = 33 })
$strips = @(@{ x = 53; y0 = 10; y1 = 26 })
$floorDeco = @(@(53, 34, 'l'), @(57, 32, 't'), @(59, 34, 'r'), @(53, 14, 'l'), @(54, 19, 'r'), @(53, 20, 'm'))
