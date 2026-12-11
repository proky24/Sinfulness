# Boss arena layout (draft B): round arena with 4 pillars (floor diameter 26), exit arch north, entrance corridor south.
$W = 40; $H = 44
Init-Grid
for ($y = 0; $y -lt $H; $y++) { for ($x = 0; $x -lt $W; $x++) {
    $dx = $x + 0.5 - 20; $dy = $y + 0.5 - 23
    if ($dx * $dx + $dy * $dy -le 169) { $g[$y, $x] = '.' } } }   # circle: rows 10..35, x 7..32
Rect 19 4 20 5                 # dead-end passage behind the exit arch
Rect 19 6 20 9 'D'             # exit arch in the flat north wall
Rect 19 36 21 42               # entrance corridor from the south (row 43 stays wall)
Rect 11 14 12 17 '#'; Rect 27 14 28 17 '#'   # north pillars
Rect 11 28 12 31 '#'; Rect 27 28 28 31 '#'   # south pillars
$doorStyle = @{ '19,6' = 'o' }
