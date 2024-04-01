"""
Camus: Camera for Mus musculus
Hardware and software for camera video recordings within mouse lab home cages
This script will connect to all cameras currently plugged in 
and ask what index they should have assigned, to save into the CamusInfo.csv file
Make sure you are in the correct working directory
"""

from datetime import datetime
import os.path  # To navigate paths within the OS
import re  # Regular Expressions
import pandas as pd  # To load csv files using pandas
import cv2  # OpenCV
from pygrabber.dshow_graph import FilterGraph  # To get Windows DevicePath info for each camera
from camus_util import camus_error, camus_message_quit, check_platform, input_number, camus_capture_settings # Utility file for camus

check_platform()

# first find what cameras are currently connected to/registered with Windows
# Get camera info using Windows DSHOW API from pygrabber
graph = FilterGraph()
try:
    device_names = graph.get_input_devices() # Get device default friendly names, may have more than 1 with same name
    device_paths = graph.get_input_device_paths() # Get DevicePath for each device, unique even if same Friendly names
except ValueError:
    camus_error('No available cameras at the moment on this computer!\n')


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
file_prefix = 'CamusInfo'
file_info = file_prefix + '.csv'
flag_file_info_found = os.path.isfile(file_info)
if flag_file_info_found:
    print(f'Camera Selection: Camus info file {file_info} found')
    df = pd.read_csv(file_info)
    # Backup old csv file
    file_backup = f'{file_prefix}_{datetime.now().strftime("%Y%m%d-%H%M%S")}.csv'
    SAVE_PATH = 'Backup/'
    if not os.path.exists(SAVE_PATH):  # Make sure path exists
        SAVE_PATH = ''
    path_filename = os.path.join(SAVE_PATH, file_backup)
    df.to_csv(path_filename, index=False)
else:
    print(f'Camera Selection: Camus info file {file_info} was not found in {os.getcwd()}')
    df = pd.DataFrame(columns=['CameraNum', 'DevicePath', 'Notes', 'DeviceName'])


# Initialize webcam & check settings
# for idx_cam, temp_path in enumerate(format_device_paths):
print(f'\nInstructions to assign numbers to cameras:')
print(f'Press C to change assigned #, Q to quit')
print(f'Press N or + to go to next camera, P or - to go to previous camera\n')
idx_cam = 0
while idx_cam < len(format_device_paths):
    temp_path = format_device_paths[idx_cam]
    
    # Check if camera already in camus_info, if so present assigned camera num
    temp_match = df['DevicePath'] == temp_path.upper()
    if sum(temp_match):
        assigned_cam_num = df.loc[temp_match, 'CameraNum'].values[0].astype(int)
        temp_name = df.loc[temp_match, 'DeviceName'].values[0]
    else:
        assigned_cam_num = -1
        temp_name = device_names[idx_cam]

    # Camera/Capture settings:
    # for ELP-USBFHD05MT : 1/2.7" OV2710: valid resolutions (need wide) = 320x240=1.33, 640x480=1.33, 800x600=1.33, 1024x768=1.33, 1280x720=1.78, 1280x1024=1.25, 1920x1080=1.78
    cap_set, CAP_CODEC = camus_capture_settings(device_names[idx_cam], 'Spinel')

    # Camera Setup
    print(f'(Temp {idx_cam+1}/{len(format_device_paths)}) Opening Assigned# = {assigned_cam_num}, name= {temp_name}, path= {temp_path}')
    cap = cv2.VideoCapture(idx_cam, cv2.CAP_DSHOW)  # Need to use this for windows compatibility in order to change settings correctly (vs CAP_MSMF? )
    if not cap.isOpened():
        print(f'*** Could not open Assigned {assigned_cam_num}, temp/OpenCV camera index {idx_cam}, device path {temp_path} ***')  # Ensure capture index device has been opened
        idx_cam += 1
        if idx_cam > len(format_device_paths):
            print('Already past last camera, will quit')
        continue
    for prop in cap_set:
        temp_prop = 'CAP_PROP_' + prop.upper()
        ret = cap.set(getattr(cv2, temp_prop), cap_set[prop])
        # if not ret:
        #     print(f'Could not adjust camera/capture setting for {prop}')
    ret = cap.set(cv2.CAP_PROP_FOURCC, cv2.VideoWriter_fourcc(*CAP_CODEC))
    # if not ret:
    #     print("Could not adjust camera/capture setting for codec")
    SCALE = 3  # How much smaller to make the image, e.g. 3=1/3 of original size
    VID_WIDTH = int(cap.get(getattr(cv2, "CAP_PROP_FRAME_WIDTH"))/SCALE)
    VID_HEIGHT = int(cap.get(getattr(cv2, "CAP_PROP_FRAME_HEIGHT"))/SCALE)

    # Text display settings
    font = cv2.FONT_HERSHEY_SIMPLEX
    org = (20, 20)
    fontScale = 0.5
    color = (0, 0, 255)  # Blue in BGR
    thickness = 1  # Line thickness in pixels
    window_name = f'Camus Assign Camera Info: camera ({idx_cam+1}/{len(format_device_paths)}) {assigned_cam_num} : {temp_name} : {temp_path}'
    
    while True:
        # reads frames from a camera, ret checks return at each frame
        ret, frame = cap.read()
    
        # Resize frame (if needed?)
        frame = cv2.resize(frame, (VID_WIDTH, VID_HEIGHT))
        
        # Put text on image
        frame = cv2.putText(frame, f'Assigned CameraNum= {assigned_cam_num}, DeviceName= {temp_name}', org, font, fontScale, color, thickness, cv2.LINE_AA)
        
        # Show frame in window
        cv2.imshow(window_name, frame)
    
        # Quick wait/check for input
        temp_char = cv2.waitKey(1) & 0xFF
        if (temp_char) == ord('q') or (temp_char) == ord('Q'):  # Quit script
            print()
            camus_message_quit('Quitting per user request...')
        if (temp_char) == ord('p') or (temp_char) == ord('P') or (temp_char) == ord('-'):  # Previous camera
            idx_cam -= 1
            if idx_cam < 0:
                print('Already at first camera')
                idx_cam = 0
            else:
                break
        if (temp_char) == ord('n') or (temp_char) == ord('N') or (temp_char) == ord('+'):  # Next camera
            idx_cam += 1
            if idx_cam > len(format_device_paths):
                print('Already past last camera')
                idx_cam = len(format_device_paths)
            else:
                break
        elif temp_char == ord('c') or temp_char == ord('C'):  # Change assigned num
            print('Change assigned camera number: Enter digits followed by <Enter> key')
            # str_idx = input(f"What number should camera {temp_name}, {device_names[idx_cam]} = {temp_path} be? (enter number): ")
            # assigned_cam_num = int(str_idx)
            assigned_cam_num = input_number()
            print(f'Changed to assigned camera number {assigned_cam_num}')

            # Check that this number is not already in use for cameras with other device paths
            for idx_match, flag_match in enumerate(df['CameraNum'] == assigned_cam_num):
                if flag_match and not df['DevicePath'][idx_match] == temp_path.upper():
                    change_number = df['CameraNum'].max() + 1
                    print(f'Also changed another camera that already had that same assigned number to {change_number}')
                    df.loc[idx_match, 'CameraNum'] = change_number

            # Save new assigned info back to InfoCamus.csv file
            temp_match = df['DevicePath'] == temp_path.upper()
            if sum(temp_match):
                df.loc[temp_match, 'CameraNum'] = assigned_cam_num
            else:
                df.loc[len(df)] = {'CameraNum': assigned_cam_num
                                  , 'DevicePath': temp_path.upper()
                                  , 'DeviceName': temp_name}

            # Sort by camera numbers
            df = df.sort_values(by = ['CameraNum'])
                                
            # Write back to file
            try:
                df.to_csv(file_info, index=False)
            except:
                print('Could not write to file {file_info}. Perhaps it is open somewhere?')

    # When done with this camera, close windows/release webcam
    cap.release()  # Release webcam
    cv2.destroyAllWindows()  # De-allocate any associated memory usage
    print(f'Done with temp index {idx_cam}, path {temp_path}')

