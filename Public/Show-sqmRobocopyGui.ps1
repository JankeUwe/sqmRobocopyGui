function Show-sqmRobocopyGui {
	<#
	.SYNOPSIS
		Starts the WinForms user interface for robocopy.
	.DESCRIPTION
		All robocopy options in categories, with help for every option, presets, live validation and
		instant output as command line, batch, PowerShell or scheduled task. Source and destination
		via folder dialog, history or drag & drop from Explorer. Dry run (/L) and real run
		with live log, progress and exit code evaluation.
	.PARAMETER Source
		Prefills the source folder.
	.PARAMETER Destination
		Prefills the destination folder.
	.PARAMETER CommandLine
		Loads an existing robocopy line into the fields.
	.PARAMETER PassThru
		Only builds the form, shows it modeless and returns it (for automated tests).
	.EXAMPLE
		Show-sqmRobocopyGui
	.EXAMPLE
		Show-sqmRobocopyGui -Source D:\Data -Destination \\nas\backup\Data
	.EXAMPLE
		Show-sqmRobocopyGui -CommandLine 'robocopy D:\A E:\A /MIR /R:3 /W:5'
	#>
	[CmdletBinding()]
	param(
		[string]$Source,
		[string]$Destination,
		[string]$CommandLine,
		[switch]$PassThru
	)
	Add-Type -AssemblyName System.Windows.Forms
	Add-Type -AssemblyName System.Drawing
	[System.Windows.Forms.Application]::EnableVisualStyles()

	$form = New-srgMainForm
	$ui = $script:srgUi

	$cfg = Read-srgConfig
	foreach ($s in @($cfg.Sources)) { [void]$ui.Source.Items.Add($s) }
	foreach ($d in @($cfg.Destinations)) { [void]$ui.Destination.Items.Add($d) }

	$start = @{ E = $true; R = '3'; W = '5' }
	if ($CommandLine) { $start = ConvertFrom-sqmRobocopyCommand -CommandLine $CommandLine }
	if ($Source) { $start['Source'] = $Source }
	if ($Destination) { $start['Destination'] = $Destination }
	Set-srgValues $start

	if ($PassThru) {
		$form.Show()
		[System.Windows.Forms.Application]::DoEvents()
		return $form
	}
	[void]$form.ShowDialog()
	$form.Dispose()
	$script:srgUi = $null
}
