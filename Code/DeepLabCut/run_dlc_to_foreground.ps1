# Get the number of GPUs in the system
$gpuCount = (Get-WmiObject win32_VideoController| Where-Object {$_.Name -like "*NVIDIA*"}).Count

# Path to the script to run
$ScriptPath = "C:\GitHub\Camus\Code\DeepLabCut\dlc_to_foreground.ps1"

# Run the script for each GPU
for ($i = 0; $i -lt $gpuCount; $i++) {
    $LogFile = "log_DlcCamusAnalyzeFoldersServerOrderNewestGpu$i"
    $LogPath = "C:\GitHub\Camus\$LogFile.txt"
    Start-Process -FilePath "powershell.exe" -ArgumentList "-ExecutionPolicy", "Bypass",  "-NoExit", "-File", "$ScriptPath", "$LogPath"
}
