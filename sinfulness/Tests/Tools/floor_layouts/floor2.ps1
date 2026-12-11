# Floor2 layout for floor_maps.ps1 (dot-sourced): a corridor ring around a solid core, small rooms off it.
$W = 64; $H = 48
Init-Grid

# Rooms
Rect 4 22 12 30                                          # R1 entrance (W)
Rect 22 5 35 11; Rect 22 5 25 7 '#'                      # R2 north room, notched corner
Rect 48 5 57 11                                          # R3 dead end (NE)
Rect 49 18 59 32                                         # R4 exit with stairs (E)
Rect 24 37 37 44                                         # R5 south room
Rect 4 37 13 44                                          # R6 dead end (SW)
Rect 44 38 56 44                                         # R7 dead end (SE)
# Ring corridor around the core x20..43, y19..29
Rect 18 16 45 18; Rect 18 30 45 32; Rect 18 19 19 29; Rect 44 19 45 29
# Corridors
Rect 13 24 17 26                                         # R1 -> ring
Rect 30 12 31 15 'D'                                     # R2 -> ring, door in the ring's north wall
Rect 36 8 47 10                                          # R2 -> R3
Rect 46 26 48 28                                         # ring -> R4
Rect 30 33 31 36 'D'                                     # ring -> R5, door in R5 north wall
Rect 14 39 23 41                                         # R5 -> R6
Rect 52 33 53 33; Rect 52 34 53 37 'D'                   # R4 -> R7, door in R7 north wall
$doorStyle = @{ '30,12' = 'o'; '30,33' = 'o'; '52,34' = 'o' }
$niches = @(@(8, 21), @(33, 4), @(52, 4), @(8, 36), @(47, 37))
$platforms = @(@{ x0 = 53; y0 = 18; x1 = 59; y1 = 23; stairs = 56; pitX = 54; pitY = 19 })
$floorDeco = @(@(53, 20, 'l'), @(57, 18, 't'), @(59, 20, 'r'))
