param(
    [Parameter(Mandatory=$true)]
    [string]$LogFile
)


$inactivity_timeout_minutes = 5
$last_write_time = $null
Write-Host "Monitoring log file: $LogFile"

if (-not (Test-Path $LogFile)) {
    Write-Error "Log file '$LogFile' does not exist."
    exit 1
}
else {
    while ($true) {
        $current_last_write_time = (Get-Item $LogFile).LastWriteTime

        # Check if the file has been written to since the last check
        if ($current_last_write_time -ne $last_write_time) {
            # Display any new content
            Get-Content -Path $log_file -Wait -Tail 0
            $last_write_time = $current_last_write_time
        }
        
        # Check for inactivity
        if ($current_last_write_time -and ((Get-Date) - $current_last_write_time).TotalMinutes -ge $inactivity_timeout_minutes) {
            Write-Host "No activity detected in the last $inactivity_timeout_minutes minutes. Closing window."
            Exit
        }
        Start-Sleep -Seconds 5
    }
}
