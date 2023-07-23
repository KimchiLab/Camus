# Camus
Camera for homecage recordings of Mus musculus mice

### Contributors
Eyal Y. Kimchi  
Andrew Si-Zu Lu  
Nicholas Angulo  

This package also makes use of modifications of the pygrabber python package, released under the MIT license at https://github.com/bunkahle/pygrabber  

# Installation
Tested on Windows 10 & 11, using Anaconda install:  
download this repository, then   
conda create --name Camus  
conda activate Camus  
conda install -c conda-forge opencv  
pip install opencv-contrib-python  
conda update ffmpeg  
pip install pandas lxml comtypes 

### Main Script
Code\camus.py

### To Run 
Run Anaconda Powershell from Desktop  
conda activate Camus  
[Will change to Camus environment]  
Go to the python script directory  
cd C:\GitHub\Camus\Code
python camus.py  
This will prompt you to enter the filename (default = "Test") and camera index (default = 0)  
Files will be saved to the movies subfolder if it exists  

### Single command line run
Or to do this all in one line:  
%windir%\system32\cmd.exe "/c C:\ProgramData\Anaconda3\Scripts\activate.bat Camus && python camus.py"  
This is stored in Camus\PythonScripts\camus.bat  

### Camera ID Tracking
OpenCV in python does not track the same camera consistently. When cameras are unplugged and replugged, the camera indexes can change, sometimes unpredictably. To keep camera identification somewhat consistent or systematic, we use Windows DevicePath assignments for each camera. This can be found using device manager.  

To find a DevicePath for a specific camera and a specific USB port:  
Plug in a specific camera to a specific USB port, ideally an independent one.  
Go to Device Mananger (either run devmgmt.msc OR click Windows key -> start searching for Device Manager, and select it)  
Expand the Cameras section, Right click on the new camera, select properties  
Click on the details tab, and under property, select Device instance path  
Right click and copy this value 
Paste the value to a CamusInfo.csv file   

Please note that windows will assign the same Device instance path to any camera of the same type connected to a specific USB port. To keep things stable, always connect the same intended camera to the same USB port. It is helpful to label the port and any USB cable with the intended number  
