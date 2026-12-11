# Writes the torches, chests and enemies of a floor plan into its scene (PRD 8, phase 4).
# Run: powershell -ExecutionPolicy Bypass -File Tests\Tools\floor_objects.ps1 -PlanFile floor2_props.json -Scene Floors\Level1\Floor2.tscn
# Run it after sinprops_place has created the Props/<room>_Props groups and the scene is saved,
# then reload the scene in the editor (sintiles_reload_scene). The plan keys it reads:
#   torches [[x, y]]                -> Props/Torches/TorchN (Torch.tscn, z_index 1, like Floor1)
#   chests [{room, x, y, item}]     -> Props/<room>_Props/ChestN (Chest.tscn, item_data = Items/Materials/<item>.tres)
#   enemies [{type, x, y}]          -> root children EnemyN (Entities/Enemies/<type>/<type>.tscn)
# Each enemy gets its own local-to-scene EnemyStats sub-resource with the property values Floor1
# uses for that enemy type (copied from -StatsFrom, which must agree for every enemy of a type).
# It refuses to run when the scene already has Torches, chests or enemies.
param([Parameter(Mandatory)][string]$PlanFile, [Parameter(Mandatory)][string]$Scene, [string]$StatsFrom = 'Floors\Level1\Floor1\Floor1.tscn')
$ErrorActionPreference = 'Stop'
$root = Split-Path (Split-Path $PSScriptRoot)
$planPath = $(if ([System.IO.Path]::IsPathRooted($PlanFile)) { $PlanFile } else { Join-Path $PSScriptRoot $PlanFile })
$plan = Get-Content $planPath -Raw | ConvertFrom-Json
$scenePath = $(if ([System.IO.Path]::IsPathRooted($Scene)) { $Scene } else { Join-Path $root $Scene })
$text = [System.IO.File]::ReadAllText($scenePath)
if ($text -match '\[node name="Torches"|instance=ExtResource\("ob_') { throw "$Scene already has generated objects; restore it first" }
foreach ($c in $plan.chests) { if ($text -notmatch "\[node name=`"$($c.room)_Props`" type=`"Node2D`" parent=`"Props`"") { throw "no Props/$($c.room)_Props group in $Scene" } }

# ---- Enemy stats per type from the reference floor ----
$ref = [System.IO.File]::ReadAllText((Join-Path $root $StatsFrom))
$extPath = @{}; foreach ($m in [regex]::Matches($ref, '\[ext_resource [^\]]*path="([^"]+)" id="([^"]+)"\]')) { $extPath[$m.Groups[2].Value] = $m.Groups[1].Value }
$subBody = @{}; foreach ($m in [regex]::Matches($ref, '(?s)\[sub_resource type="Resource" id="([^"]+)"\]\r?\n(.*?)(?=\r?\n\r?\n|\r?\n\[)')) { $subBody[$m.Groups[1].Value] = $m.Groups[2].Value }
$stats = @{}
foreach ($m in [regex]::Matches($ref, '(?s)\[node name="[^"]+" parent="\." [^\]]*instance=ExtResource\("([^"]+)"\)\]\r?\n(.*?)(?=\r?\n\r?\n|\r?\n\[|$)')) {
	$path = $extPath[$m.Groups[1].Value]; $s = [regex]::Match($m.Groups[2].Value, 'stats = SubResource\("([^"]+)"\)')
	if (-not $s.Success -or $path -notmatch '^res://Entities/Enemies/([^/]+)/') { continue }
	$type = $Matches[1]
	$body = (($subBody[$s.Groups[1].Value] -split '\r?\n') | Where-Object { $_ -notmatch '^script = ' }) -join "`n"
	if ($stats.ContainsKey($type) -and $stats[$type] -ne $body) { throw "$StatsFrom has different stats for two ${type}s" }
	$stats[$type] = $body
}

# ---- Text to insert ----
$ext = New-Object System.Collections.Generic.List[string]; $subs = New-Object System.Collections.Generic.List[string]; $nodes = New-Object System.Collections.Generic.List[string]
$extId = @{}
function Ext([string]$type, [string]$path) {
	if (-not $script:extId.ContainsKey($path)) {
		if (-not (Test-Path (Join-Path $script:root ($path -replace '^res://', '')))) { throw "missing $path" }
		$id = "ob_$($script:extId.Count + 1)"; $script:extId[$path] = $id
		$script:ext.Add("[ext_resource type=`"$type`" path=`"$path`" id=`"$id`"]") }
	return $script:extId[$path]
}
$torches = @($plan.torches | Where-Object { $null -ne $_ })
if ($torches.Count) {
	$tid = Ext 'PackedScene' 'res://Entities/GeneralNodes/Props/Torches/Torch.tscn'
	$nodes.Add("[node name=`"Torches`" type=`"Node2D`" parent=`"Props`"]`ny_sort_enabled = true")
	for ($i = 0; $i -lt $torches.Count; $i++) {
		$nodes.Add("[node name=`"Torch$($i + 1)`" parent=`"Props/Torches`" instance=ExtResource(`"$tid`")]`nz_index = 1`nposition = Vector2($($torches[$i][0]), $($torches[$i][1]))") }
}
$n = 0
foreach ($c in @($plan.chests | Where-Object { $null -ne $_ })) {
	$n++; $cid = Ext 'PackedScene' 'res://Entities/GeneralNodes/Props/Chests/Chest.tscn'
	$iid = Ext 'Resource' "res://GUI/PauseMenu/Inventory/Items/Materials/$($c.item).tres"
	$nodes.Add("[node name=`"Chest$n`" parent=`"Props/$($c.room)_Props`" instance=ExtResource(`"$cid`")]`nposition = Vector2($($c.x), $($c.y))`nitem_data = ExtResource(`"$iid`")")
}
$n = 0
foreach ($e in @($plan.enemies | Where-Object { $null -ne $_ })) {
	$n++
	if (-not $stats.ContainsKey($e.type)) { throw "$StatsFrom has no $($e.type) with stats" }
	$eid = Ext 'PackedScene' "res://Entities/Enemies/$($e.type)/$($e.type).tscn"
	$sid = Ext 'Script' 'res://Entities/StatSystem/Scripts/enemy_stats.gd'
	$subs.Add("[sub_resource type=`"Resource`" id=`"EnemyStats_ob$n`"]`nscript = ExtResource(`"$sid`")`n$($stats[$e.type])")
	$nodes.Add("[node name=`"Enemy$n`" parent=`".`" instance=ExtResource(`"$eid`")]`nposition = Vector2($($e.x), $($e.y))`nstats = SubResource(`"EnemyStats_ob$n`")")
}

# ---- Insert: ext resources after the last ext_resource, sub resources before the first node, nodes at the end ----
$nl = $(if ($text.Contains("`r`n")) { "`r`n" } else { "`n" })
$fix = { param($s) ($s -replace "`r?`n", $nl) }
$lastExt = [regex]::Matches($text, '\[ext_resource [^\n]*\n') | Select-Object -Last 1
$text = $text.Insert($lastExt.Index + $lastExt.Length, (& $fix (($ext -join "`n") + "`n")))
$firstNode = $text.IndexOf('[node ')
if ($subs.Count) { $text = $text.Insert($firstNode, (& $fix (($subs -join "`n`n") + "`n`n"))) }
$text = $text.TrimEnd() + (& $fix ("`n`n" + ($nodes -join "`n`n") + "`n"))
[System.IO.File]::WriteAllText($scenePath, $text, (New-Object System.Text.UTF8Encoding $false))
"${Scene}: $($torches.Count) torches, $(@($plan.chests).Count) chests, $(@($plan.enemies).Count) enemies; stats from $StatsFrom for: $(($stats.Keys | Sort-Object) -join ', ')"
