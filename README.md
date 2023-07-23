# Camus
Camera for homecage recordings of Mus musculus mice

### Contributors
Andrew Si-Zu Lu  
Eyal Y. Kimchi

This package also makes use of modifications of the pygrabber python package, released under the MIT license at https://github.com/bunkahle/pygrabber  

# Installation
Tested on Windows 10 & 11, using Anaconda install:  
download this repository, then   
conda create --name Camus  
conda activate Camus  
conda install -c conda-forge opencv  
pip install opencv-contrib-python  
conda update ffmpeg  

### For some utility functions
pip install pandas lxml comtypes 

### Main Script
camus.py

### To Run 
Run Anaconda Powershell from Desktop  
conda activate Camus  
[Will change to Camus environment]  
Go to the python script directory  
cd C:\GitHub\Camus\PythonScripts  
python camus.py  
This will prompt you to enter the filename (default = "Test") and camera index (default = 0)  
Files will be saved to the movies subfolder if it exists  

### Single command line run
Or to do this all in one line:  
%windir%\system32\cmd.exe "/c C:\ProgramData\Anaconda3\Scripts\activate.bat Camus && python camus.py"  
This is stored in Camus\PythonScripts\camus.bat  

