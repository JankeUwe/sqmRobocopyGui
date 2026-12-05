function Test-sqmRobocopyParameter {
	<#
	.SYNOPSIS
		Checks robocopy parameters offline for errors and risky combinations.
	.DESCRIPTION
		Returns one object per finding with Severity (Error | Warning), Parameter and Message. Errors
		make robocopy fail with "Invalid Parameter" (exit code 16) or contradict each other;
		warnings flag options that delete data, run forever or need administrator rights.
		With -CheckPath, source and destination are also checked in the file system.
	.EXAMPLE
		Test-sqmRobocopyParameter -Parameter @{ Source = 'D:\A'; Destination = 'D:\A\Copy'; MIR = $true }
	#>
	[CmdletBinding()]
	param(
		[Parameter(Mandatory)][hashtable]$Parameter,
		[switch]$CheckPath
	)
	$issues = New-Object System.Collections.Generic.List[object]
	$add = { param($sev, $par, $msg) $issues.Add([pscustomobject]@{ Severity = $sev; Parameter = $par; Message = $msg }) }
	$lookup = Get-srgParameterLookup

	foreach ($k in $Parameter.Keys) {
		if ($k -notin 'Source', 'Destination', 'Files' -and -not $lookup.ContainsKey($k)) { & $add 'Error' $k "Unknown robocopy option /$k." }
	}
	$o = Get-srgActiveParameter $Parameter
	$has = { param($n) $o.Contains($n) }

	# --- Quelle / Ziel ----------------------------------------------------------------------------
	$src = ([string]$Parameter['Source']).Trim().Trim('"')
	$dst = ([string]$Parameter['Destination']).Trim().Trim('"')
	if (-not $src -and -not (& $has 'NOSD')) { & $add 'Error' 'Source' 'Source is missing.' }
	if (-not $dst -and -not (& $has 'NODD')) { & $add 'Error' 'Destination' 'Destination is missing.' }
	foreach ($pair in @(@('Source', $src), @('Destination', $dst))) {
		if ($pair[1] -and $pair[1] -match '[*?<>|]') { & $add 'Error' $pair[0] "A directory must not contain wildcards - file patterns belong in 'Files'." }
		elseif ($pair[1] -and $pair[1] -notmatch '^([A-Za-z]:|\\\\[^\\]+\\[^\\]+)' -and $pair[1] -notmatch '^\.') {
			& $add 'Warning' $pair[0] 'Relative path - it is resolved against the current directory of robocopy. Better use an absolute path (D:\... or \\Server\Share\...).'
		}
	}
	if ($src -and $dst) {
		$s = (ConvertTo-srgDirectory $src).TrimEnd('\').ToLowerInvariant()
		$d = (ConvertTo-srgDirectory $dst).TrimEnd('\').ToLowerInvariant()
		$recursive = (& $has 'S') -or (& $has 'E') -or (& $has 'MIR') -or (& $has 'MOVE')
		if ($s -eq $d) { & $add 'Error' 'Destination' 'Source and destination are identical.' }
		elseif ($recursive -and $d.StartsWith($s + '\')) {
			& $add 'Warning' 'Destination' 'The destination is inside the source - with subdirectories robocopy then copies into itself. Choose a destination outside or exclude it with /XD.'
		} elseif (((& $has 'MIR') -or (& $has 'PURGE')) -and $s.StartsWith($d + '\')) {
			& $add 'Error' 'Destination' 'The source is inside the destination - /MIR or /PURGE would delete everything in the destination except the source.'
		}
	}
	if ($CheckPath) {
		if ($src -and -not (& $has 'NOSD') -and -not (Test-Path -LiteralPath $src -PathType Container -ErrorAction SilentlyContinue)) {
			& $add 'Error' 'Source' "Source '$src' is not reachable or not a directory."
		}
		if ($dst -and -not (& $has 'NODD')) {
			$root = [System.IO.Path]::GetPathRoot($dst)
			if ($root -and -not (Test-Path -LiteralPath $root -ErrorAction SilentlyContinue)) { & $add 'Error' 'Destination' "Destination drive/share '$root' is not reachable." }
		}
	}
	foreach ($f in (ConvertTo-srgList $Parameter['Files'])) {
		if ($f -match '[\\/]') { & $add 'Warning' 'Files' "File pattern '$f' contains a path - robocopy expects only names or wildcards here." }
	}

	# --- Exklusive Gruppen -----------------------------------------------------------------------
	foreach ($grp in ($script:srgParameters | Where-Object { $_.Exclusive } | Group-Object { $_.Exclusive })) {
		$set = @($grp.Group | Where-Object { & $has $_.Name } | ForEach-Object { '/' + $_.Name })
		if ($set.Count -gt 1) { & $add 'Error' ($set[0].TrimStart('/')) "Mutually exclusive: $($set -join ', ')." }
	}

	# --- Werte ------------------------------------------------------------------------------------
	foreach ($name in $o.Keys) {
		$d = $lookup[$name]
		$v = $o[$name]
		if ($v -is [bool]) { continue }
		$kind = if ($d.Type -eq 'Opt') { $d.ValueKind } else { $d.Type }
		switch ($kind) {
			'Int' {
				$n = 0
				if (-not [int]::TryParse($v, [ref]$n)) { & $add 'Error' $name "/$name expects a whole number."; break }
				if ($null -ne $d.Min -and ($n -lt $d.Min -or $n -gt $d.Max)) { & $add 'Error' $name "/$name must be between $($d.Min) and $($d.Max)." }
			}
			'Bytes' { if ($v -notmatch '^\d+$') { & $add 'Error' $name "/$name expects a number in bytes (robocopy does not accept K/M/G here - e.g. 1048576 for 1 MB)." } }
			'Size' { if ($v -notmatch '^\d+[KMG]?$') { & $add 'Error' $name "/$name expects n or n with K, M or G (e.g. 50M)." } }
			'Enum' { if ($v -notin $d.Values) { & $add 'Error' $name "/$name only allows $($d.Values -join ' or ')." } }
			'Flags' {
				$bad = @($v.ToCharArray() | Where-Object { $d.Letters.IndexOf([string]$_) -lt 0 } | Select-Object -Unique)
				if ($bad.Count) { & $add 'Error' $name "/$name only allows the letters $($d.Letters) (invalid: $($bad -join ''))." }
			}
			'Age' {
				if ($v -notmatch '^\d+$') { & $add 'Error' $name "/$name expects days (< 1900) or a date YYYYMMDD."; break }
				if ([long]$v -ge 1900) {
					$dt = [datetime]::MinValue
					if (-not [datetime]::TryParseExact($v, 'yyyyMMdd', [cultureinfo]::InvariantCulture, 'None', [ref]$dt)) {
						& $add 'Error' $name "/${name}:$v is not a valid date YYYYMMDD (values from 1900 count as a date)."
					}
				}
			}
			'Hours' {
				if ($v -notmatch '^(\d{4})-(\d{4})$' -or [int]$Matches[1].Substring(2) -gt 59 -or [int]$Matches[2].Substring(2) -gt 59 -or [int]$Matches[1] -gt 2400 -or [int]$Matches[2] -gt 2400) {
					& $add 'Error' $name '/RH expects hhmm-hhmm (e.g. 2200-0600).'
				} elseif ($Matches[1] -eq $Matches[2]) { & $add 'Error' $name '/RH: start and end are the same.' }
			}
			'Path' { if ($v -match '[*?<>|]') { & $add 'Error' $name "/$name contains invalid characters." } }
		}
	}
	if ((& $has 'MIN') -and (& $has 'MAX') -and $o['MIN'] -match '^\d+$' -and $o['MAX'] -match '^\d+$' -and [long]$o['MIN'] -gt [long]$o['MAX']) {
		& $add 'Error' 'MIN' '/MIN is larger than /MAX - no file would be copied.'
	}

	# --- Kombinationen ---------------------------------------------------------------------------
	if (& $has 'MT') {
		if (& $has 'IPG') { & $add 'Error' 'IPG' '/IPG cannot be combined with /MT (robocopy then ignores one of the options).' }
		if (& $has 'EFSRAW') { & $add 'Error' 'EFSRAW' '/EFSRAW cannot be combined with /MT.' }
	}
	if ((& $has 'NOCOPY') -and -not (& $has 'PURGE') -and -not (& $has 'MIR')) {
		& $add 'Warning' 'NOCOPY' '/NOCOPY without /PURGE or /MIR copies nothing.'
	}
	if ((& $has 'PURGE') -and (& $has 'MIR')) { & $add 'Warning' 'PURGE' '/PURGE is already part of /MIR.' }
	if ((& $has 'PURGE') -and -not ((& $has 'E') -or (& $has 'S') -or (& $has 'MIR'))) {
		& $add 'Warning' 'PURGE' '/PURGE without /E only deletes in the top destination directory.'
	}
	if ((& $has 'XN') -and (& $has 'XO')) { & $add 'Warning' 'XO' '/XN and /XO together: only files missing in the destination are copied.' }
	if ((& $has 'XX') -and -not ((& $has 'MIR') -or (& $has 'PURGE'))) { & $add 'Warning' 'XX' '/XX only has an effect together with /MIR or /PURGE.' }
	if ((& $has 'TEE') -and -not ((& $has 'LOG') -or (& $has 'LOG+') -or (& $has 'UNILOG') -or (& $has 'UNILOG+'))) {
		& $add 'Warning' 'TEE' '/TEE without a log file has no effect.'
	}
	if ((& $has 'PF') -and -not (& $has 'RH')) { & $add 'Warning' 'PF' '/PF only has an effect together with /RH.' }
	if (((& $has 'Threshold')) -and -not ((& $has 'IoRate') -or (& $has 'IoMaxSize'))) { & $add 'Warning' 'Threshold' '/Threshold only has an effect together with /IoRate or /IoMaxSize.' }
	if (((& $has 'LOG') -or (& $has 'LOG+') -or (& $has 'UNILOG') -or (& $has 'UNILOG+')) -and -not (& $has 'NP')) {
		& $add 'Warning' 'NP' 'Log file without /NP: every percentage ends up in the file. Set /NP.'
	}
	if ((& $has 'SAVE') -and (& $has 'MT')) { & $add 'Warning' 'SAVE' 'robocopy does not save /MT in the job file.' }
	if ((& $has 'JOB') -and -not (& $has 'NOSD') -and -not $src) { & $add 'Warning' 'NOSD' 'If the source comes from the job file, set /NOSD.' }

	# --- Riskantes -------------------------------------------------------------------------------
	if (-not (& $has 'L')) {
		if (& $has 'MIR') { & $add 'Warning' 'MIR' '/MIR deletes everything in the destination that is missing in the source. Do a dry run (/L) first.' }
		if (& $has 'PURGE') { & $add 'Warning' 'PURGE' '/PURGE deletes everything in the destination that is missing in the source.' }
		if (& $has 'MOV') { & $add 'Warning' 'MOV' '/MOV deletes the files in the source after copying.' }
		if (& $has 'MOVE') { & $add 'Warning' 'MOVE' '/MOVE deletes files and directories in the source after copying.' }
		if (((& $has 'MIR') -or (& $has 'PURGE')) -and $dst -match '^([A-Za-z]:|\\\\[^\\]+\\[^\\]+)\\?$') {
			& $add 'Warning' 'Destination' 'The destination is a drive or share root - /MIR or /PURGE removes EVERYTHING there that is not in the source.'
		}
	}
	if (-not (& $has 'R')) { & $add 'Warning' 'R' 'Without /R, robocopy retries a locked file 1 million times (30 s each) - typically set /R:3 /W:5.' }
	if ((& $has 'MON') -or (& $has 'MOT')) { & $add 'Warning' ($(if (& $has 'MON') { 'MON' } else { 'MOT' })) 'With /MON or /MOT, robocopy keeps running and does not end by itself.' }
	if (& $has 'REG') { & $add 'Warning' 'REG' '/REG changes the robocopy defaults in the registry for all future calls.' }
	$admin = @($o.Keys | Where-Object { $lookup[$_].Admin })
	if ((& $has 'COPY') -and $o['COPY'] -match '[OU]') { $admin += 'COPY' }
	if ($admin.Count) { & $add 'Warning' $admin[0] "$((@($admin) | ForEach-Object { '/' + $_ }) -join ', ') needs administrator or backup rights." }

	$issues.ToArray()
}
