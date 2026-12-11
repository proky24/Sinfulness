# Floor1 layout for floor_maps.ps1 (dot-sourced). Coordinates are tiles; see the legend in floor_maps.ps1.
$W = 64; $H = 48
Init-Grid

# Rooms
Rect 4 34 15 42; Rect 12 34 15 37 '#'                    # R1 entrance
Rect 20 18 41 33; Rect 20 18 24 21 '#'; Rect 37 30 41 33 '#'   # R2 hall
Rect 46 22 59 35                                         # R3 water
Rect 46 5 59 14                                          # R4 stairs down
Rect 4 6 14 15; Rect 11 6 14 9 '#'                       # R5 side room
Rect 22 5 36 11                                          # R6 north room
Rect 46 40 57 45; Rect 54 40 57 42 '#'                   # R7 side room
Rect 26 39 33 44                                         # R8 closet
# Corridors (side entries 3 wide, north entries 2 wide through a door)
Rect 16 38 23 40; Rect 21 34 23 37                       # R1 -> R2 (enters R2 from the south)
Rect 42 26 45 28                                         # R2 -> R3
Rect 37 8 45 10                                          # R4 -> R6
Rect 28 12 29 13; Rect 28 14 29 17 'D'                   # R6 -> R2, door in R2 north wall
Rect 29 34 30 34; Rect 29 35 30 38 'D'                   # R2 -> R8, door in R8 north wall
Rect 50 36 51 39 'D'                                     # R3 -> R7, door in R7 north wall
Rect 51 15 52 17; Rect 51 18 52 21 'D'                   # R4 -> R3, door in R3 north wall
Rect 8 16 9 29; Rect 8 30 9 33 'D'                       # R5 -> R1, door in R1 north wall
# Door styles by top-left door cell: open arch 'o' or dark arch 'k'
$doorStyle = @{ '28,14' = 'o'; '29,35' = 'o'; '50,36' = 'o'; '51,18' = 'o'; '8,30' = 'o' }
# Torch niches: niche floor cell (x, r-1) where r is the room's top floor row
$niches = @(@(5, 33), @(33, 17), @(48, 21), @(49, 4), @(56, 4), @(25, 4), @(33, 4), @(6, 5))
# Decorative gates: top-left cell (x, r-2) in a north wall, 2x2 cells
$gates = @(, @(37, 16))
# Water pool in R3 against the north, east and south walls, bordered by a raised platform strip.
Rect 55 22 59 35 'W'
Rect 53 22 54 35 'P'
# Floor details. Raised platform with stairs (x, x+1 on the two bottom rows) and a 3x3 stairwell at (pitX, pitY).
$platforms = @(@{ x0 = 53; y0 = 5; x1 = 59; y1 = 10; stairs = 56; pitX = 54; pitY = 6 })
# Platform strips (2 wide, x and x+1) bordering a pool.
$strips = @(@{ x = 53; y0 = 22; y1 = 35 })
# Cracked platform frame pieces (FloorDecoration): x, y, char.
$floorDeco = @(@(53, 7, 'l'), @(57, 5, 't'), @(59, 7, 'r'), @(53, 26, 'l'), @(54, 30, 'r'), @(53, 31, 'm'))
