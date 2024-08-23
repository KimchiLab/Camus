# Camus
Camera for homecage recordings of Mus musculus mice  
**"the whole of life can be summed up in an image"** - Albert Camus, *Between Yes and No*

### Contributors
Eyal Y. Kimchi  
Andrew Si-Zu Lu  
Nicholas Angulo  
Silas Staten-Lusty  
Tushya Mehta  
Riya Palkar  
Vincent Im  
Cyrus Nadazideh  

This package also makes use of modifications of the pygrabber python package, released under the MIT license at https://github.com/bunkahle/pygrabber  

### Sample Image
The following is a representative image of Camus recordings, from a camera placed on the ceiling within a standard lab mouse homecage. The homecage is housed on a standard individually ventilated cage (IVC) rack.    
![Alt text](Examples/SampleCamusImageSingleMouse.jpg?raw=true "Sample Camus Image Single Mouse")

# Installation
Tested on Windows 10 & 11, using Anaconda install:  
run Anaconda Prompt with Administrator priviledges and go to the downloaded GitHub\Camus\Code folder and type:  
conda env create -f camus_env.yaml  
Note: OpenCV works with conda but doesn't seem to work well via this environment file with mamba  

### Main Script
Code\camus.py

## To Run 
Run Anaconda Prompt or Powershell from Desktop  
conda activate Camus  
[Will change to Camus environment]  
Go to the python script directory  
cd C:\GitHub\Camus\Code
python camus.py  
This will prompt you to enter the filename (default = "Test") and camera index (default = 0)  
Files will be saved to the Data subfolder if it exists  

### Single command line run
Or to do this all in one line:  
%windir%\system32\cmd.exe "/c C:\ProgramData\Anaconda3\Scripts\activate.bat Camus && python camus.py"  

For ease of use this is already stored in Code\camus.bat  

### Show all cameras  
You can run camus_show_all.py, or the associated .bat file, to show the video from all available cameras as a spot check  

## Camera ID Tracking
OpenCV in python does not track the same camera consistently. When cameras are unplugged and replugged, the python OpenCV camera indexes can change, sometimes unpredictably. If you have more than one camera and would like to keep camera identification somewhat consistent or systematic, we use Windows DevicePath assignments for each camera. These assignments can be found using device manager and saved in the CamusInfo.csv file.  

### Interactively assign camera information. 
You can run camus_assign_info.py, or the associated .bat file, to interactively assign camera numbers to each camera that is currently plugged into the computer. This script will try to connect to each camera. When it does, if you would like to change the camera number, press "c" on the camera window and type the new number in the python terminal window. When you are ready to go to the next camera, press "q". The windows specific information for each camera will be saved in CamusInfo.csv as described below.  

### CamusInfo.csv
To setup the CamusInfo.csv file manually, rename the Code/SampleCamusInfo.csv file to Code/CamusInfo.csv . Open it in a notepad or spreadsheet software for editing.  
The 3 columns are:  
CameraNum : User chosen number for each camera  
DevicePath : Windows defined DevicePath specific to a camera/USB port combination  
Notes : Optional notes for each camera that will be displayed when selecting a camera  

### Windows Device Paths
To find a DevicePath for a specific camera and a specific USB port:  
Plug in a specific camera to a specific USB port, ideally an independent port.  
Go to Device Mananger (either Run devmgmt.msc OR click Windows key -> start searching for Device Manager, and select it)  
Expand the Cameras section, Right click on the desired/new camera, select properties  
Click on the details tab, and under property, select Device instance path  
Right click and copy this value 
Paste the value to the CamusInfo.csv file   

Please note that windows will typically assign the same Device instance path to any camera of the same type connected to a specific USB port. To keep things stable, always connect the same intended camera to the same USB port. It can be helpful to label the port and any USB cable and camera with the intended number.  

### Camera Placement in Cage
In order for deeplabcut to function properly, it must be able to track the mouse through most of the cage.
For our cages (Allentown NexGen Mouse 500), the camera should be placed where the flat wings just line up with the edge of the micro-barrier lid (the purple grate).
The wings should then be taped to the sides using the strongest available tape--we use duct tape. 
In total, there should be 4 pieces of tape: 1 on each wing tip (1" width = 1/2 of 2" width), and a separate piece on each wing itself (2" width).
Finally, the cord should be taped such that it lays flat on the top of the cage and then runs along the side of the cage top. 
