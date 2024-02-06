"""
Camus: Camera for Mus musculus
Hardware and software for camera video recordings within mouse lab home cages
This script will connect to all cameras currently plugged in 
and display them simultaneously
"""

import os.path  # To navigate paths within the OS
import re  # Regular Expressions
import pandas as pd  # To load csv files using pandas
import cv2  # OpenCV
from multiprocessing import Process
import ctypes
from camus_util import camus_error, check_platform, camus_capture_settings  # Utility file for camus
from pygrabber.dshow_graph import FilterGraph  # To get Windows DevicePath info for each camera: 
from math import floor

def process_camera(assigned_cam_num, idx_cam, temp_name, device_name):
    # Camera/Capture settings:
    cap_set, CAP_CODEC = camus_capture_settings(device_name)
    
    # Camera Setup
    cap = cv2.VideoCapture(idx_cam, cv2.CAP_DSHOW)  # Need to use this for windows compatibility in order to change settings correctly (vs CAP_MSMF? )
    if not cap.isOpened():
        print('\x1b[31;1m' + f'Could not open Assigned {assigned_cam_num}, temp/OpenCV camera index {idx_cam}, device {device_name}' + '\x1b[0m')  # Ensure capture index device has been opened
        return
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
    
    # Screen settings: move window
    window_name = f'Camus: Cam {assigned_cam_num}, Index {idx_cam}: {device_name}'
    user32 = ctypes.windll.user32
    user32.SetProcessDPIAware()
    [screen_width, screen_height] = [user32.GetSystemMetrics(78), user32.GetSystemMetrics(79)]  # For windows multi-monitor setups: width, height
    screen_width = floor(screen_width / 10) * 10 # Round screen_width down to nearest 10, due to windows adding a line to screens at times
    cv2.namedWindow(window_name)  # Create named window
    window_x = (VID_WIDTH * assigned_cam_num + 1) % screen_width
    window_y = (VID_HEIGHT * (assigned_cam_num // (screen_width // VID_WIDTH)) % screen_height) + 1
    cv2.moveWindow(window_name, window_x, window_y)
    num_frame_in_file = 0
    num_frame_skip_show = 1 # Needs to be int
    
    while True:
        # reads frames from a camera, ret checks return at each frame
        ret, frame = cap.read()
        if ret:
            num_frame_in_file += 1
            
            # Lastly, show every nth frame in window, since this can be relatively slow and only used to make sure things are ok during real-time
            if (0 == (num_frame_in_file % num_frame_skip_show)):
                # Resize frame (if needed?)
                frame = cv2.resize(frame, (VID_WIDTH, VID_HEIGHT))
                
                # Put text on image
                frame = cv2.putText(frame, window_name, org, font, fontScale, color, thickness, cv2.LINE_AA)
                
                # Show frame in window
                cv2.imshow(window_name, frame)
    
        # Quick wait/check for input
        temp_char = cv2.waitKey(1) & 0xFF
        if temp_char == ord('q') or temp_char == ord('Q'):  # Quit script
            # When done with this camera, close windows/release webcam
            cap.release()  # Release webcam
            cv2.destroyAllWindows()  # De-allocate any associated memory usage
            print(f'Done with temp index {idx_cam}, device {device_name}')
            return


### MAIN FUNCTION ###
if __name__ == '__main__':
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
    else:
        print(f'Camera Selection: Camus info file {file_info} was not found in {os.getcwd()}')
        df = pd.DataFrame(columns=['CameraNum', 'DevicePath', 'Notes'])
    
    
    # Initialize webcam & check settings
    idx_cam = 0
    processes = []
    assigned_cam_num = []
    for idx_cam, temp_path in enumerate(format_device_paths):
        # Check if camera already in camus_info, if so present assigned camera num
        temp_match = df['DevicePath'] == temp_path.upper()
        if sum(temp_match):
            temp_num = df.loc[temp_match, 'CameraNum']
            temp_num = int(temp_num.iloc[0])
            assigned_cam_num.append(temp_num)
            temp_name = df.loc[temp_match, 'Notes'].values[0]
        else:
            # assigned_cam_num = -1
            temp_name = device_names[idx_cam]
            if len(df) > 0:
                # int_list = [int(i) for i in df['CameraNum'].tolist()]
                int_list = list(map(int, df['CameraNum'].tolist()))
                temp_list = int_list + assigned_cam_num  # In case one but not both lists are empty
                assigned_cam_num.append(max(temp_list) + 1)
            else: 
                if len(assigned_cam_num) > 0:
                    assigned_cam_num.append(max(assigned_cam_num) + 1)
                else: 
                    assigned_cam_num.append(0)

        device_name = device_names[idx_cam]
        # Start process for this camera: will not work for multiple cameras on same USB hub: at least on one computer (office desktop) tested so far
        p = Process(target=process_camera, args=(assigned_cam_num[idx_cam], idx_cam, temp_name, device_name, ))
        
        p.start()
        processes.append(p)

        # Single process: one at a time: will work for multiple cameras on same USB hub
        # process_camera(assigned_cam_num, idx_cam, temp_name, device_name)

    # Check if any processes have been quit, and if so wait for all processes to end
    done = False
    while not done:
        for p_check in processes:
            if not p_check.is_alive():
                for p_end in processes:
                    p_end.terminate()
                done = True
                break
    for p in processes:
        p.join()
