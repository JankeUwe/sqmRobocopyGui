<#
	Metadaten aller robocopy-Optionen (Stand Windows 11 24H2 / Server 2025, "robocopy /?").
	Reihenfolge = Reihenfolge in der GUI und im erzeugten Befehl.

	Typ        Wert im Parameter-Hashtable          Ausgabe
	Switch     $true                                /XO
	Int        '3'                                  /R:3
	Bytes      '1048576'                            /MAX:1048576   (robocopy kennt hier kein K/M/G)
	Size       '10M'                                /IoRate:10M
	Age        '7' oder '20260101'                  /MAXAGE:7      (< 1900 = Tage, sonst JJJJMMTT)
	Hours      '2200-0600'                          /RH:2200-0600
	Flags      'DAT'                                /COPY:DAT      (erlaubte Buchstaben in Letters)
	Opt        $true oder Wert                      /MT bzw. /MT:16  (ValueKind Int | Size | Enum)
	List       @('*.tmp', 'Thumbs.db')              /XF *.tmp Thumbs.db
	Path       'C:\Logs\copy.log'                   /LOG:"C:\Logs\copy.log"

	Exclusive: Optionen mit gleichem Schluessel schliessen sich aus - die GUI waehlt die anderen ab,
	Test-sqmRobocopyParameter meldet die Kombination als Fehler.
#>

$script:srgParameters = @(
	# --- Kopieren --------------------------------------------------------------------------------
	@{ Name = 'S'; Group = 'Copy'; Type = 'Switch'; Exclusive = 'Subdirs'; Help = 'Copies subdirectories, but not empty ones.' }
	@{ Name = 'E'; Group = 'Copy'; Type = 'Switch'; Exclusive = 'Subdirs'; Help = 'Copies subdirectories, including empty ones. The right choice for almost every folder copy.' }
	@{ Name = 'MIR'; Group = 'Copy'; Type = 'Switch'; Exclusive = 'Subdirs'; Danger = $true; Help = 'Mirrors the directory tree (= /E + /PURGE). DELETES everything in the destination that no longer exists in the source.' }
	@{ Name = 'LEV'; Group = 'Copy'; Type = 'Int'; Min = 1; Max = 1000; Help = 'Copies only the top n levels of the source tree (1 = the source folder only).' }
	@{ Name = 'Z'; Group = 'Copy'; Type = 'Switch'; Exclusive = 'Restart'; Help = 'Restartable mode: interrupted files resume where they stopped. Good for unstable networks, somewhat slower.' }
	@{ Name = 'B'; Group = 'Copy'; Type = 'Switch'; Exclusive = 'Restart'; Admin = $true; Help = 'Backup mode: copies with the backup privilege and so ignores file ACLs. Needs administrator or backup operator rights.' }
	@{ Name = 'ZB'; Group = 'Copy'; Type = 'Switch'; Exclusive = 'Restart'; Admin = $true; Help = 'Restartable mode, switches to backup mode on "Access denied". Backup mode needs administrator rights.' }
	@{ Name = 'J'; Group = 'Copy'; Type = 'Switch'; Help = 'Unbuffered I/O. Recommended for very large files (e.g. SQL backups, VHDX), slower for many small files.' }
	@{ Name = 'MT'; Group = 'Copy'; Type = 'Opt'; ValueKind = 'Int'; Min = 1; Max = 128; Default = '8'; Help = 'Multithreaded copy with n threads (1-128, 8 without a value). Much faster with many files. Cannot be combined with /IPG or /EFSRAW.' }
	@{ Name = 'EFSRAW'; Group = 'Copy'; Type = 'Switch'; Help = 'Copies EFS-encrypted files in RAW mode (without decrypting them).' }
	@{ Name = 'COMPRESS'; Group = 'Copy'; Type = 'Switch'; Help = 'Requests SMB network compression (Windows Server 2022 / Windows 11 and later). Worth it on slow links with well-compressible data.' }
	@{ Name = 'NOOFFLOAD'; Group = 'Copy'; Type = 'Switch'; Help = 'Copies without the Windows copy offload mechanism (ODX).' }
	@{ Name = 'NOCLONE'; Group = 'Copy'; Type = 'Switch'; Help = 'Does not try block cloning as an optimization (ReFS / Dev Drive).' }
	@{ Name = 'SPARSE'; Group = 'Copy'; Type = 'Opt'; ValueKind = 'Enum'; Values = @('Y', 'N'); Default = 'Y'; Help = 'Keeps the sparse state of files (Y) or not (N). No value = Y.' }
	@{ Name = 'CREATE'; Group = 'Copy'; Type = 'Switch'; Help = 'Creates only the directory tree and empty files (length 0).' }
	@{ Name = 'FAT'; Group = 'Copy'; Type = 'Switch'; Help = 'Creates destination files with 8.3 FAT file names only.' }
	@{ Name = '256'; Group = 'Copy'; Type = 'Switch'; Help = 'Turns off support for very long paths (> 256 characters).' }
	@{ Name = 'SJ'; Group = 'Copy'; Type = 'Switch'; Help = 'Copies directory junctions as junctions instead of their targets.' }
	@{ Name = 'SL'; Group = 'Copy'; Type = 'Switch'; Help = 'Copies symbolic links as links instead of their targets.' }

	# --- Dateiinfos & Attribute -------------------------------------------------------------------
	@{ Name = 'COPY'; Group = 'File info & attributes'; Type = 'Flags'; Letters = 'DATSOUX'; Exclusive = 'CopyInfo'; Default = 'DAT'; Help = 'What is copied for each file: D=data, A=attributes, T=timestamps, S=NTFS ACLs, O=owner, U=auditing, X=skip alternate data streams. Default DAT. S/O/U need administrator rights.' }
	@{ Name = 'SEC'; Group = 'File info & attributes'; Type = 'Switch'; Exclusive = 'CopyInfo'; Help = 'Copies with NTFS permissions (= /COPY:DATS).' }
	@{ Name = 'COPYALL'; Group = 'File info & attributes'; Type = 'Switch'; Exclusive = 'CopyInfo'; Admin = $true; Help = 'Copies all file information (= /COPY:DATSOU). Owner and auditing need administrator rights.' }
	@{ Name = 'NOCOPY'; Group = 'File info & attributes'; Type = 'Switch'; Exclusive = 'CopyInfo'; Help = 'Copies no file information - only useful together with /PURGE (clean up the destination without copying).' }
	@{ Name = 'DCOPY'; Group = 'File info & attributes'; Type = 'Flags'; Letters = 'DATEX'; Exclusive = 'DirInfo'; Default = 'DA'; Help = 'What is copied for each directory: D=data, A=attributes, T=timestamps, E=extended attributes, X=skip alternate data streams. Default DA. DAT also keeps the folder timestamps.' }
	@{ Name = 'NODCOPY'; Group = 'File info & attributes'; Type = 'Switch'; Exclusive = 'DirInfo'; Help = 'Copies no directory information (the default would be /DCOPY:DA).' }
	@{ Name = 'SECFIX'; Group = 'File info & attributes'; Type = 'Switch'; Help = 'Fixes the security of all files, including skipped ones.' }
	@{ Name = 'TIMFIX'; Group = 'File info & attributes'; Type = 'Switch'; Help = 'Fixes the timestamps of all files, including skipped ones.' }
	@{ Name = 'A+'; Group = 'File info & attributes'; Type = 'Flags'; Letters = 'RASHCNET'; Help = 'Sets these attributes on the copied files: R=read-only, A=archive, S=system, H=hidden, C=compressed, N=not content indexed, E=encrypted, T=temporary.' }
	@{ Name = 'A-'; Group = 'File info & attributes'; Type = 'Flags'; Letters = 'RASHCNETO'; Help = 'Removes these attributes from the copied files (O = offline). Typical: A- R to remove the read-only flag from CD copies.' }

	# --- Loeschen & Verschieben ----------------------------------------------------------------
	@{ Name = 'PURGE'; Group = 'Delete & move'; Type = 'Switch'; Danger = $true; Help = 'DELETES destination files and directories that no longer exist in the source. Together with /E this equals /MIR.' }
	@{ Name = 'MOV'; Group = 'Delete & move'; Type = 'Switch'; Exclusive = 'Move'; Danger = $true; Help = 'Moves files: DELETES them from the source after a successful copy. Directories stay.' }
	@{ Name = 'MOVE'; Group = 'Delete & move'; Type = 'Switch'; Exclusive = 'Move'; Danger = $true; Help = 'Moves files AND directories: DELETES both from the source after copying.' }

	# --- Dateiauswahl ---------------------------------------------------------------------------
	@{ Name = 'XF'; Group = 'File selection'; Type = 'List'; Picker = 'Files'; Help = 'Excludes files (names, paths or wildcards such as *.tmp). Separate several entries with ;.' }
	@{ Name = 'XD'; Group = 'File selection'; Type = 'List'; Picker = 'Folders'; Help = 'Excludes directories (names or full paths, wildcards allowed). Separate several entries with ;.' }
	@{ Name = 'A'; Group = 'File selection'; Type = 'Switch'; Exclusive = 'Archive'; Help = 'Copies only files with the archive attribute set.' }
	@{ Name = 'M'; Group = 'File selection'; Type = 'Switch'; Exclusive = 'Archive'; Help = 'Copies only files with the archive attribute set and then clears it in the source (incremental backup).' }
	@{ Name = 'IA'; Group = 'File selection'; Type = 'Flags'; Letters = 'RASHCNETO'; Help = 'Includes only files that have at least one of these attributes set.' }
	@{ Name = 'XA'; Group = 'File selection'; Type = 'Flags'; Letters = 'RASHCNETO'; Help = 'Excludes files that have any of these attributes set (e.g. SH = system and hidden).' }
	@{ Name = 'XC'; Group = 'File selection'; Type = 'Switch'; Help = 'Excludes changed files (same timestamp, different size).' }
	@{ Name = 'XN'; Group = 'File selection'; Type = 'Switch'; Help = 'Excludes newer files: a source file that is newer than the destination file is NOT copied.' }
	@{ Name = 'XO'; Group = 'File selection'; Type = 'Switch'; Help = 'Excludes older files: a destination file that is newer than the source file is not overwritten.' }
	@{ Name = 'XX'; Group = 'File selection'; Type = 'Switch'; Help = 'Excludes extra files/directories (present only in the destination). Together with /MIR or /PURGE this protects them from deletion.' }
	@{ Name = 'XL'; Group = 'File selection'; Type = 'Switch'; Help = 'Excludes "lonely" files/directories (present only in the source) - so only what already exists in the destination is updated.' }
	@{ Name = 'IS'; Group = 'File selection'; Type = 'Switch'; Help = 'Includes same files: also copies files that already exist unchanged in the destination.' }
	@{ Name = 'IT'; Group = 'File selection'; Type = 'Switch'; Help = 'Includes "tweaked" files (same data, different attributes).' }
	@{ Name = 'IM'; Group = 'File selection'; Type = 'Switch'; Help = 'Includes files with a different change time.' }
	@{ Name = 'MAX'; Group = 'File selection'; Type = 'Bytes'; Help = 'Maximum file size in bytes - larger files are excluded. robocopy does NOT accept K/M/G here.' }
	@{ Name = 'MIN'; Group = 'File selection'; Type = 'Bytes'; Help = 'Minimum file size in bytes - smaller files are excluded.' }
	@{ Name = 'MAXAGE'; Group = 'File selection'; Type = 'Age'; Help = 'Maximum file age: excludes files that are older. Number < 1900 = days, otherwise a date YYYYMMDD.' }
	@{ Name = 'MINAGE'; Group = 'File selection'; Type = 'Age'; Help = 'Minimum file age: excludes files that are newer. Number < 1900 = days, otherwise a date YYYYMMDD.' }
	@{ Name = 'MAXLAD'; Group = 'File selection'; Type = 'Age'; Help = 'Maximum last access date: excludes files not used since n.' }
	@{ Name = 'MINLAD'; Group = 'File selection'; Type = 'Age'; Help = 'Minimum last access date: excludes files used since n.' }
	@{ Name = 'FFT'; Group = 'File selection'; Type = 'Switch'; Help = 'Assumes FAT file times (2-second precision). Needed for NAS / Linux shares, otherwise everything is copied again every time.' }
	@{ Name = 'DST'; Group = 'File selection'; Type = 'Switch'; Help = 'Compensates for time differences of exactly one hour (daylight saving time).' }
	@{ Name = 'XJ'; Group = 'File selection'; Type = 'Switch'; Help = 'Excludes links and junctions (files and directories). Prevents endless loops, e.g. in user profiles.' }
	@{ Name = 'XJD'; Group = 'File selection'; Type = 'Switch'; Help = 'Excludes symbolic links and junctions for directories.' }
	@{ Name = 'XJF'; Group = 'File selection'; Type = 'Switch'; Help = 'Excludes symbolic links for files.' }

	# --- Wiederholung -----------------------------------------------------------------------------
	@{ Name = 'R'; Group = 'Retry'; Type = 'Int'; Min = 0; Max = 1000000; Default = '1000000'; Help = 'Number of retries on failure. The default of 1 million lets a job hang practically forever on a locked file - almost always set it explicitly (e.g. 3).' }
	@{ Name = 'W'; Group = 'Retry'; Type = 'Int'; Min = 0; Max = 86400; Default = '30'; Help = 'Wait time in seconds between retries. Default 30.' }
	@{ Name = 'REG'; Group = 'Retry'; Type = 'Switch'; Help = 'Saves /R and /W as the default in the registry (HKCU) - from then on it applies to every robocopy call of this user.' }
	@{ Name = 'TBD'; Group = 'Retry'; Type = 'Switch'; Help = 'Waits for share names to be defined (retry on error 67).' }
	@{ Name = 'LFSM'; Group = 'Retry'; Type = 'Opt'; ValueKind = 'Size'; Help = 'Low free space mode: robocopy pauses when a copy would push the free space on the destination below the floor. Optional floor n[K|M|G], without a value 10 % of the volume.' }

	# --- Drosselung & Zeitplan -------------------------------------------------------------------
	@{ Name = 'IPG'; Group = 'Throttling & schedule'; Type = 'Int'; Min = 1; Max = 60000; Help = 'Gap in milliseconds between packets (64 KB) to free bandwidth on slow links. Cannot be combined with /MT.' }
	@{ Name = 'IoMaxSize'; Group = 'Throttling & schedule'; Type = 'Size'; Help = 'Maximum I/O size per read/write cycle in n[K|M|G] bytes.' }
	@{ Name = 'IoRate'; Group = 'Throttling & schedule'; Type = 'Size'; Help = 'Requested I/O rate in n[K|M|G] bytes per second (e.g. 50M) - limits the load on source and destination.' }
	@{ Name = 'Threshold'; Group = 'Throttling & schedule'; Type = 'Size'; Help = 'File size in n[K|M|G] bytes from which throttling (/IoRate, /IoMaxSize) applies.' }
	@{ Name = 'RH'; Group = 'Throttling & schedule'; Type = 'Hours'; Help = 'Run hours hhmm-hhmm: new copies start only within this window (e.g. 2200-0600), otherwise robocopy waits.' }
	@{ Name = 'PF'; Group = 'Throttling & schedule'; Type = 'Switch'; Help = 'Checks the run hours (/RH) per file instead of per pass.' }
	@{ Name = 'MON'; Group = 'Throttling & schedule'; Type = 'Int'; Min = 1; Max = 1000000; Help = 'Monitors the source and runs again as soon as more than n changes are detected. robocopy then does NOT end by itself.' }
	@{ Name = 'MOT'; Group = 'Throttling & schedule'; Type = 'Int'; Min = 1; Max = 100000; Help = 'Monitors the source and runs again after m minutes if something changed. robocopy then does NOT end by itself.' }

	# --- Protokoll -------------------------------------------------------------------------------
	@{ Name = 'L'; Group = 'Logging'; Type = 'Switch'; Help = 'List only: nothing is copied, deleted or timestamped. Ideal as a dry run.' }
	@{ Name = 'LOG'; Group = 'Logging'; Type = 'Path'; Picker = 'SaveLog'; Exclusive = 'Log'; Help = 'Writes the output to a log file (overwrites it). Without /TEE nothing appears in the console any more.' }
	@{ Name = 'LOG+'; Group = 'Logging'; Type = 'Path'; Picker = 'SaveLog'; Exclusive = 'Log'; Help = 'Appends the output to an existing log file.' }
	@{ Name = 'UNILOG'; Group = 'Logging'; Type = 'Path'; Picker = 'SaveLog'; Exclusive = 'Log'; Help = 'Log file as Unicode (overwrites it). Needed when file names contain characters outside the code page.' }
	@{ Name = 'UNILOG+'; Group = 'Logging'; Type = 'Path'; Picker = 'SaveLog'; Exclusive = 'Log'; Help = 'Appends as Unicode to an existing log file.' }
	@{ Name = 'TEE'; Group = 'Logging'; Type = 'Switch'; Help = 'Writes the output to the console as well as to the log file.' }
	@{ Name = 'NP'; Group = 'Logging'; Type = 'Switch'; Help = 'No progress percentage. Almost always sensible for log files, otherwise they fill up with thousands of percentages.' }
	@{ Name = 'ETA'; Group = 'Logging'; Type = 'Switch'; Help = 'Shows the estimated time of arrival of copied files.' }
	@{ Name = 'X'; Group = 'Logging'; Type = 'Switch'; Help = 'Reports all extra files (destination only), not just the selected ones.' }
	@{ Name = 'V'; Group = 'Logging'; Type = 'Switch'; Help = 'Verbose output, including skipped files.' }
	@{ Name = 'TS'; Group = 'Logging'; Type = 'Switch'; Help = 'Includes source file timestamps in the output.' }
	@{ Name = 'FP'; Group = 'Logging'; Type = 'Switch'; Help = 'Includes the full path of files in the output.' }
	@{ Name = 'BYTES'; Group = 'Logging'; Type = 'Switch'; Help = 'Sizes in bytes instead of k/m/g.' }
	@{ Name = 'NS'; Group = 'Logging'; Type = 'Switch'; Help = 'Does not log file sizes.' }
	@{ Name = 'NC'; Group = 'Logging'; Type = 'Switch'; Help = 'Does not log file classes (New File, Older, ...).' }
	@{ Name = 'NFL'; Group = 'Logging'; Type = 'Switch'; Help = 'No file list - file names are not logged.' }
	@{ Name = 'NDL'; Group = 'Logging'; Type = 'Switch'; Help = 'No directory list - directory names are not logged.' }
	@{ Name = 'NJH'; Group = 'Logging'; Type = 'Switch'; Help = 'No job header.' }
	@{ Name = 'NJS'; Group = 'Logging'; Type = 'Switch'; Help = 'No job summary (statistics at the end).' }
	@{ Name = 'UNICODE'; Group = 'Logging'; Type = 'Switch'; Help = 'Outputs the status as Unicode.' }

	# --- Auftragsdatei ---------------------------------------------------------------------------
	@{ Name = 'JOB'; Group = 'Job file'; Type = 'Path'; Picker = 'OpenJob'; Help = 'Reads further parameters from a robocopy job file (.RCJ).' }
	@{ Name = 'SAVE'; Group = 'Job file'; Type = 'Path'; Picker = 'SaveJob'; Help = 'Saves the parameters to a job file (.RCJ). Note: robocopy does not save /MT, /IoRate and /LFSM, among others.' }
	@{ Name = 'QUIT'; Group = 'Job file'; Type = 'Switch'; Help = 'Quits robocopy after processing the command line (only shows the parameters, e.g. together with /SAVE).' }
	@{ Name = 'NOSD'; Group = 'Job file'; Type = 'Switch'; Help = 'No source directory given (it comes from the job file).' }
	@{ Name = 'NODD'; Group = 'Job file'; Type = 'Switch'; Help = 'No destination directory given (it comes from the job file).' }
)

function Get-srgParameterDefinition {
	foreach ($p in $script:srgParameters) { [pscustomobject]$p }
}

function Get-srgParameterLookup {
	# Name -> Definition, unabhaengig von Gross-/Kleinschreibung
	if (-not $script:srgLookup) {
		$script:srgLookup = @{}
		foreach ($d in Get-srgParameterDefinition) { $script:srgLookup[$d.Name] = $d }
	}
	$script:srgLookup
}

# robocopy-Exitcode ist eine Bitmaske. Bewusst eine Liste von Hashtables: ein [ordered]-Dictionary mit
# int-Schluesseln wuerde bei $d[1] nach POSITION indizieren, verschachtelte Arrays rollt PowerShell aus.
$script:srgExitBits = @(
	@{ Bit = 1; Text = 'files copied' }
	@{ Bit = 2; Text = 'extra files/directories in the destination' }
	@{ Bit = 4; Text = 'mismatched files/directories' }
	@{ Bit = 8; Text = 'some files/directories could NOT be copied' }
	@{ Bit = 16; Text = 'fatal error - robocopy copied nothing (parameters, access, path)' }
)
