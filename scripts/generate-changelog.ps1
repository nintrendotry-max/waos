$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
Set-Location $repoRoot

$tags = @(git tag --sort=version:refname)
if ($LASTEXITCODE -ne 0) {
    throw "No se pudo leer tags de git."
}

if ($tags.Count -lt 2) {
    $content = @"
local data = {
	entries = {
		{
			version = "v0.0.0",
			title = "Sin historial suficiente",
			changes = {
				"Necesitas minimo 2 tags para comparar versiones.",
				"Ejemplo: git tag v1.0.0 y git tag v1.1.0",
			},
		},
	},
}

return data
"@
    Set-Content -Path "src/shared/ChangelogData.luau" -Value $content -Encoding utf8
    Write-Output "ChangelogData generado sin historial (faltan tags)."
    exit 0
}

function Escape-LuaString([string]$text) {
    return $text.Replace('\', '\\').Replace('"', '\"')
}

function Get-ScriptFileCount([string]$tag) {
    $files = @(git ls-tree -r --name-only $tag -- src)
    if ($LASTEXITCODE -ne 0) { return 0 }

    $count = 0
    foreach ($file in $files) {
        if ($file -match '\.(luau|lua)$') {
            $count++
        }
    }

    return $count
}

$entries = New-Object System.Collections.Generic.List[string]

for ($i = $tags.Count - 1; $i -ge 1; $i--) {
    $newTag = $tags[$i]
    $oldTag = $tags[$i - 1]

    $diffLines = @(git diff --name-status $oldTag $newTag -- src)
    if ($LASTEXITCODE -ne 0) {
        throw "No se pudo calcular diff entre $oldTag y $newTag"
    }

    $added = New-Object System.Collections.Generic.List[string]
    $removed = New-Object System.Collections.Generic.List[string]
    $modified = New-Object System.Collections.Generic.List[string]

    foreach ($line in $diffLines) {
        if ([string]::IsNullOrWhiteSpace($line)) { continue }
        $parts = $line -split "`t"
        if ($parts.Count -lt 2) { continue }

        $status = $parts[0]
        $filePath = $parts[$parts.Count - 1]

        if ($filePath -notmatch '\.(luau|lua)$') { continue }

        if ($status.StartsWith("A")) {
            $added.Add($filePath)
        } elseif ($status.StartsWith("D")) {
            $removed.Add($filePath)
        } elseif ($status.StartsWith("M") -or $status.StartsWith("R")) {
            $modified.Add($filePath)
        }
    }

    $changes = New-Object System.Collections.Generic.List[string]
    $totalScripts = Get-ScriptFileCount $newTag
    $changes.Add("Scripts totales en esta version: $totalScripts")

    if ($added.Count -gt 0) {
        $changes.Add("Scripts agregados ($($added.Count)): " + (($added | Sort-Object) -join ", "))
    }
    if ($removed.Count -gt 0) {
        $changes.Add("Scripts eliminados ($($removed.Count)): " + (($removed | Sort-Object) -join ", "))
    }
    if ($modified.Count -gt 0) {
        $changes.Add("Scripts modificados ($($modified.Count)): " + (($modified | Sort-Object) -join ", "))
    }
    if ($changes.Count -eq 1) {
        $changes.Add("Sin cambios en scripts .luau/.lua respecto a $oldTag")
    }

    $changeLines = ($changes | ForEach-Object { "`t`t`t`"$((Escape-LuaString $_))`"," }) -join "`n"

    $entry = @"
		{
			version = "$(Escape-LuaString $newTag)",
			title = "Cambios $(Escape-LuaString $oldTag) -> $(Escape-LuaString $newTag)",
			changes = {
$changeLines
			},
		},
"@

    $entries.Add($entry)
}

$entriesText = $entries -join "`n"

$output = @"
local data = {
	entries = {
$entriesText
	},
}

return data
"@

Set-Content -Path "src/shared/ChangelogData.luau" -Value $output -Encoding utf8
Write-Output "ChangelogData generado correctamente desde tags de git."
