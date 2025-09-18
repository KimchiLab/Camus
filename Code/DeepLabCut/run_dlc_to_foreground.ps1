# Get the number of GPUs in the system
$gpuCount = (Get-WmiObject win32_VideoController| Where-Object {$_.DeviceName -like "*NVIDIA*"}).Count

# Path to the script to run
$scriptPath = "Dlc_to_foreground.ps1"

# Run the script for each GPU
for ($i = 1; $i -le $gpuCount; $i++) {
    $logPath = "C:\Github\Camus\log_DlcCamusAnalyzeFoldersServerOrderNewestGpu$i.txt"
    Start-Process -FilePath "powershell.exe" -ArgumentList "-File `"$scriptPath`" `"$logPath`""
}

# Close the current PowerShell session
exit