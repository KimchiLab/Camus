# Get the number of GPUs in the system
[array]$gpuObj = (Get-WmiObject win32_VideoController| Where-Object {$_.Name -like "*NVIDIA*"})
$gpuCount = $gpuObj.Count
echo "Number of GPUs detected: $gpuCount"
# Path to the script to run
$ScriptPath = "C:\GitHub\Camus\Code\DeepLabCut\dlc_to_foreground.ps1"
echo "Script path: $ScriptPath"
# Run the script for each GPU
for ($i = 0; $i -lt $gpuCount; $i++) {
    $LogFile = "log_DlcCamusAnalyzeFoldersServerOrderNewestGpu$i"
    $LogPath = "C:\GitHub\Camus\$LogFile.txt"
    echo "Starting process for GPU $i, log file: $LogPath"

    # Start the script in a new PowerShell window with the log file as an argument
    Start-Process -FilePath "powershell.exe" -ArgumentList "-ExecutionPolicy", "Bypass",  "-NoExit", "-File", "$ScriptPath", "$LogPath"
}
