function ConvertFrom-sqmRobocopyExitCode {
	<#
	.SYNOPSIS
		Translates a robocopy exit code (bit mask) into plain text.
	.DESCRIPTION
		0-7 = success (1 copied, 2 extra files in the destination, 4 mismatch), 8 and above = failure.
		Handy after "& robocopy.exe ..." or for the result of a scheduled task.
	.EXAMPLE
		robocopy D:\A D:\B /E; ConvertFrom-sqmRobocopyExitCode $LASTEXITCODE
	#>
	[CmdletBinding()]
	param([Parameter(Mandatory, Position = 0, ValueFromPipeline)][int]$ExitCode)
	process {
		[pscustomobject]@{
			ExitCode = $ExitCode
			Success  = $ExitCode -ge 0 -and $ExitCode -lt 8
			Copied   = [bool]($ExitCode -band 1) -and $ExitCode -ge 0
			Text     = Get-srgExitCodeText $ExitCode
		}
	}
}
