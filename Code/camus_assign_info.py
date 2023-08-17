"""
Camus: Camera for Mus musculus
Hardware and software for camera video recordings within mouse lab home cages
This script will connect to all cameras currently plugged in 
and ask what index they should have assigned, to save into the CamusInfo.csv file
Make sure you are in the correct working directory
"""

import time
import sys
import os.path # To navigate paths within the OS
import platform  # To check the platform given windwos specific settings
import re # Regular Expressions
import pandas as pd # To load csv files using pandas
import cv2  # OpenCV
from pygrabber.dshow_graph import FilterGraph # To get Windows DevicePath info for each camera

# CONSTANTS
TIME_DELAY_EXIT_SEC = 5

# Check platform/OS
current_platform = platform.system()
TARGET_PLATFORM = "Windows"
if current_platform != TARGET_PLATFORM:
    print(f'Only {TARGET_PLATFORM} platform currently supported, not {current_platform}')
    time.sleep(TIME_DELAY_EXIT_SEC)
    sys.exit()

# first find what cameras are currently connected to/registered with Windows
# Get camera info using Windows DSHOW API from pygrabber
graph = FilterGraph()
try:
    device_names = graph.get_input_devices() # Get device default friendly names, may have more than 1 with same name
    device_paths = graph.get_input_device_paths() # Get DevicePath for each device, unique even if same Friendly names
except ValueError:
    print('ERROR: No available cameras at the moment on this computer!\n')
    time.sleep(TIME_DELAY_EXIT_SEC)
    sys.exit()

# Cycle through each current camera
# Strip device paths to unique part for matching with device details
format_device_paths = []
for temp_path in device_paths:
    temp_format = re.findall("\\\\\\\\\\?\\\(.*)#{", temp_path)
    temp_format = temp_format[0]
    temp_format = temp_format.replace("#", "\\")
    format_device_paths.append(temp_format) # Diff is lowercase vs uppercase, and # -> \


# Load CamusInfo.csv info/details
# Check if there is saved Camera and Device Path Info
# Otherwise create a blank dataframe
file_info = r'CamusInfo.csv'
flag_file_info_found = os.path.isfile(file_info)
if flag_file_info_found:
    print(f'Camera Selection: Camus info file {file_info} found')
    df = pd.read_csv(file_info)
else:
    print(f'Camera Selection: Camus info file {file_info} was not found in {os.getcwd()}')
    df = pd.DataFrame(columns=['CameraNum', 'DevicePath', 'Notes'])



# Camera/Capture settings:
# for ELP-USBFHD05MT : 1/2.7" OV2710: valid resolutions (need wide) = 320x240=1.33, 640x480=1.33, 800x600=1.33, 1024x768=1.33, 1280x720=1.78, 1280x1024=1.25, 1920x1080=1.78
cap_set = {
    "frame_width": 1920,
    "frame_height": 1080,
    "fps": 30.0,  # Frames per second: Should be a float. Setting to 30.0 requires MJPG rather than YUY2, and yield ~19.97 fps
    "sharpness": 2.0,  # Min 0.0, Max 6.0, default 2.0
    # Settings to change for brightness adjustments
    "exposure": -8.0,  # Range -1.0 to -13.0; Default -6.0; EXP_TIME=2^(-EXP_VAL), so -6=15.6ms, -7=7.8ms, -8=3.9ms
    "brightness": 20.0,  # Min -64.0, Max 64.0, default 0.0
    "contrast": 32.0,  # Min 0.0, Max 64.0, default 32.0
    "gamma": 100.0,  # Range 72.0 to 500.0, Default0 100.0
    "gain": 0.0,  # Range 0.0 to 100.0; Default 0.0
    "backlight": 1.0,  # Range 0.0 to 2.0; Default 1.0
    # Not needed or supported:
    # "saturation": 32.0,  # Min 0.0, Max 64.0, default 60.0 # Doesn't do much for monochrome images
    # "hue": 0.0, # ??? Min -64.0, Max 64.0, default 0.0 # Doesn't do much for monochrome images
    # cap_white_balance =  # Default CAP_PROP_WHITE_BALANCE_BLUE_U 4600.0, but not same
}
# Folloiwng settings need to be formatted differently
CAP_CODEC = "MJPG" # Codec for camera capture, not saving. Need MJPEG for faster frame rates than YUY2. Needs to be set last after all other settings. Does not support 1280x720 full field of view?!



# Initialize webcam & check settings
for idx_cam, temp_path in enumerate(format_device_paths):
    print(f'({idx_cam+1}/{len(format_device_paths)}) Opening camera cv2 index= {idx_cam}, path= {temp_path}')
    cap = cv2.VideoCapture(idx_cam, cv2.CAP_DSHOW)  # Need to use this for windows compatibility in order to change settings correctly (vs CAP_MSMF? )
    if not cap.isOpened():
        print(f'Could not open camera index {idx_cam}, device path {temp_path}')  # Ensure capture index device has been opened
        time.sleep(TIME_DELAY_EXIT_SEC)
        sys.exit()
    for prop in cap_set:
        temp_prop = 'CAP_PROP_' + prop.upper()
        ret = cap.set(getattr(cv2, temp_prop), cap_set[prop])
        # if not ret:
        #     print(f'Could not adjust camera/capture setting for {prop}')
    ret = cap.set(cv2.CAP_PROP_FOURCC, cv2.VideoWriter_fourcc(*CAP_CODEC))
    # if not ret:
    #     print("Could not adjust camera/capture setting for codec")

    idx_info = -1
    
    # Text display settings
    font = cv2.FONT_HERSHEY_SIMPLEX
    org = (50, 50)
    fontScale = 1
    color = (255, 0, 0)  # Blue in BGR
    thickness = 2  # Line thickness in pixels

    window_name = f'Camus Assign Camera Info: camera {idx_cam} ({idx_cam+1}/{len(format_device_paths)}) : {temp_path}'
    # LOOP runs if capturing has been initialized.
    while True:
        # reads frames from a camera, ret checks return at each frame
        ret, frame = cap.read()
    
        # Put text on image
        frame = cv2.putText(frame, f'Assigned CameraNum= {idx_info}', org, font, fontScale, color, thickness, cv2.LINE_AA)
        
        # Show frame in window
        cv2.imshow(window_name, frame)
    
        # Quick wait/check for key to stop the program
        temp_char = cv2.waitKey(1) & 0xFF
        if (temp_char) == ord('q') or (temp_char) == ord('n'):
            break
        elif temp_char == ord('c') or temp_char == ord('i'):
            print('Change Index')
            str_idx = input(f"What index should camera {temp_path} be? (enter number): ")
            idx_info = int(str_idx)
            
            # Save info back to InfoCamus.csv file
            temp_match = df['DevicePath'] == temp_path.upper()
            if sum(temp_match):
                df.loc[temp_match,'CameraNum'] = idx_info
            else:
                df = df.append({'CameraNum': idx_info
                                , 'DevicePath': temp_path
                                , 'Notes': 'Found during Camus Camera Search'}
                                , ignore_index = True)
            # Backup old csv file
            # Sort by camera numbers
            df = df.sort_values(by = ['CameraNum'])
                                
            # Write back to file
            df.to_csv(file_info, index=False)

    # When done with this camera, close windows/release webcam
    cap.release()  # Release webcam
    cv2.destroyAllWindows()  # De-allocate any associated memory usage
    print(f'Done with camera {idx_cam}, path {temp_path}')






# # Find the target device path info among the currently registered device paths
# for i, temp_path in enumerate(format_device_paths):
#     temp_match = df['DevicePath'] == temp_path.upper()
#     if sum(temp_match):
#         df.loc[temp_match,'IndexCV2'] = i
#         df.loc[temp_match,'Status'] = "Found"
#     # Check which cameras are not listed in Camus file and display them too at the end
#     else:
#         df = df.append({'CameraNum': len(df.index)
#                         , 'DevicePath': temp_path
#                         , 'Notes': device_names[i]
#                         , 'IndexCV2': i
#                         , 'Status': 'Plugged in, Not in file'}
#                        , ignore_index = True)

# print('Choose from possible cameras:')
# for (count, device_path) in enumerate(df['DevicePath']):
#     print(f'{df["CameraNum"][count]:2d} = {df["Status"][count]}: {df["Notes"][count]} ({device_path})')

# # Choose camera from list
# idx_default = df.where((df.Status == "Found") | (df.Status == "Plugged in, Not in file")).first_valid_index()
# idx_cam_target = input(f"Enter the camera index (default={idx_default}): ") or idx_default
# if isinstance(idx_cam_target, str):
#     try:
#         idx_cam_target = int(idx_cam_target)
#     except ValueError:
#         print(f'ERROR: "{idx_cam_target}" could not be converted to integer camera index')
#         return idx_return, idx_cam_target
# if isinstance(idx_cam_target, int) and 0 <= idx_cam_target < len(df):
#     print(f'Trying camera index = {idx_cam_target}, {df.loc[idx_cam_target, "Notes"]}: {df.loc[idx_cam_target, "DevicePath"]}')
# else:
#     print(f'Camera index {idx_cam_target} not valid')
#     idx_cam_target = -1 # Default error return value
#     return idx_return, idx_cam_target

# # Make sure camera selected from info file is currently registered
# # Find intended target camera number and translate to devicepath (unique Windows info)
# mask = df["CameraNum"] == idx_cam_target
# # Make sure camera is in the csv info file
# if sum(mask) == 0:
#     print(f'Target camera {idx_cam_target} not found in Camus info file {file_info} from {os.getcwd()}')
#     return idx_return, idx_cam_target
# # If found, identify target_devicepath for the selected camera
# target_devicepath = df.loc[mask, "DevicePath"]
# target_devicepath = target_devicepath.to_string(index = False) # convert to string
# idx_return = df.IndexCV2[mask].item()

# # # Find the target device path info among the currently registered device paths
# # for i, temp_path in enumerate(format_device_paths):
# #     if temp_path.upper() == target_devicepath.upper():
# #         idx_return = i
# if idx_return >= 0:
#     print(f'Target camera {idx_cam_target} found at registered index {idx_return} ({df.loc[idx_cam_target,"Notes"]}: {df.loc[idx_cam_target, "DevicePath"]})')
# else:
#     print(f'Target camera {idx_cam_target} not found ({df.loc[idx_cam_target, "Notes"]}: {df.loc[idx_cam_target, "DevicePath"]})')








