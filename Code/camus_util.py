# -*- coding: utf-8 -*-
"""
Created on Sat Jul 29 23:21:32 2023

@author: ekimc
"""

import os.path # To navigate paths within the OS
import re # Regular Expressions
import platform  # To check the platform given windwos specific settings
import sys
import time
import pandas as pd # To load csv files using pandas
from pygrabber.dshow_graph import FilterGraph # To get Windows DevicePath info for each camera
from cv2 import waitKey

def camus_capture_settings(device_name):
    # Folloiwng settings need to be formatted differently
    CAP_CODEC = "MJPG" # Codec for camera capture, not saving. Need MJPEG for faster frame rates than YUY2. Needs to be set last after all other settings. Does not support 1280x720 full field of view?!
    if device_name == "HD USB Camera":  # ELP Webcam names
        cap_set = {
            "frame_width": 1920,
            "frame_height": 1080,
            "fps": 30.0,  # Frames per second: Should be a float. Setting to 30.0 requires MJPG rather than YUY2, and yield ~19.97 fps
            "sharpness": 2.0,  # Min 0.0, Max 6.0, default 2.0
            # Settings to change for brightness adjustments
            "exposure": -8.0,  # Range -1.0 to -13.0; Default -6.0; EXP_TIME=2^(-EXP_VAL), so -6=15.6ms, -7=7.8ms, -8=3.9ms
            "brightness": 20.0,  # Min -64.0, Max 64.0, default 0.0
            "contrast": 32.0,  # Min 0.0, Max 64.0, default 32.0
            "gamma": 100.0,  # Range 72.0 to 500.0, Default 100.0
            "gain": 0.0,  # Range 0.0 to 100.0; Default 0.0
            "backlight": 1.0,  # Range 0.0 to 2.0; Default 1.0
            # Not needed or supported:
            # "saturation": 32.0,  # Min 0.0, Max 64.0, default 60.0 # Doesn't do much for monochrome images
            # "hue": 0.0, # ??? Min -64.0, Max 64.0, default 0.0 # Doesn't do much for monochrome images
            # cap_white_balance =  # Default CAP_PROP_WHITE_BALANCE_BLUE_U 4600.0, but not same
        }
    elif device_name == "HD Pro Webcam C920":  # Desktop Webcam
        cap_set = {
            "frame_width": 1920,
            "frame_height": 1080,
            "fps": 30.0,  # Frames per second: Should be a float. Setting to 30.0 requires MJPG rather than YUY2, and yield ~19.97 fps
            # "sharpness": 2.0,  # Min 0.0, Max 6.0, default 2.0
            # # Settings to change for brightness adjustments
            # "exposure": -6.0,  # Range -1.0 to -13.0; Default -6.0; EXP_TIME=2^(-EXP_VAL), so -6=15.6ms, -7=7.8ms, -8=3.9ms
            # "brightness": 0.0,  # Min -64.0, Max 64.0, default 0.0
            # "contrast": 32.0,  # Min 0.0, Max 64.0, default 32.0
            # "gamma": 100.0,  # Range 72.0 to 500.0, Default 100.0
            # "gain": 0.0,  # Range 0.0 to 100.0; Default 0.0
            # "backlight": 1.0,  # Range 0.0 to 2.0; Default 1.0
            # # Not needed or supported:
            # # "saturation": 32.0,  # Min 0.0, Max 64.0, default 60.0 # Doesn't do much for monochrome images
            # # "hue": 0.0, # ??? Min -64.0, Max 64.0, default 0.0 # Doesn't do much for monochrome images
            # # cap_white_balance =  # Default CAP_PROP_WHITE_BALANCE_BLUE_U 4600.0, but not same
        }
    else:
        cap_set = {
            "frame_width": 1920,
            "frame_height": 1080,
            "fps": 30.0,  # Frames per second: Should be a float. Setting to 30.0 requires MJPG rather than YUY2, and yield ~19.97 fps
            "sharpness": 2.0,  # Min 0.0, Max 6.0, default 2.0
            # Settings to change for brightness adjustments
            "exposure": -8.0,  # Range -1.0 to -13.0; Default -6.0; EXP_TIME=2^(-EXP_VAL), so -6=15.6ms, -7=7.8ms, -8=3.9ms
            "brightness": 20.0,  # Min -64.0, Max 64.0, default 0.0
            "contrast": 32.0,  # Min 0.0, Max 64.0, default 32.0
            "gamma": 100.0,  # Range 72.0 to 500.0, Default 100.0
            "gain": 0.0,  # Range 0.0 to 100.0; Default 0.0
            "backlight": 1.0,  # Range 0.0 to 2.0; Default 1.0
            # Not needed or supported:
            # "saturation": 32.0,  # Min 0.0, Max 64.0, default 60.0 # Doesn't do much for monochrome images
            # "hue": 0.0, # ??? Min -64.0, Max 64.0, default 0.0 # Doesn't do much for monochrome images
            # cap_white_balance =  # Default CAP_PROP_WHITE_BALANCE_BLUE_U 4600.0, but not same
        }
    return cap_set, CAP_CODEC


def camus_error(msg):
    # CONSTANTS
    TIME_DELAY_EXIT_SEC = 5
    print('\x1b[31;1mError: ' + msg + '\x1b[0m')
    print('\x1b[31;1m' + f'Quitting in {TIME_DELAY_EXIT_SEC} seconds...' + '\x1b[0m')
    time.sleep(TIME_DELAY_EXIT_SEC)
    sys.exit()


# Check platform/OS
def check_platform():
    current_platform = platform.system()
    TARGET_PLATFORM = "Windows"
    if current_platform != TARGET_PLATFORM:
        camus_error(f'Only {TARGET_PLATFORM} platform currently supported, not {current_platform}')


def get_camera_index():
    """ Try to identify a specific windows camera to get OpencCV index, which may not be stable """
    idx_return = -1  # Default error return value
    num_cam_target = -1  # Default error return value

    # first find what cameras are currently connected to/registered with Windows
    # Get camera info using Windows DSHOW API from pygrabber
    graph = FilterGraph()
    try:
        device_names = graph.get_input_devices() # Get device default friendly names, may have more than 1 with same name
        device_paths = graph.get_input_device_paths() # Get DevicePath for each device, unique even if same Friendly names
    except ValueError:
        print('ERROR: No available cameras at the moment on this computer!\n')
        return idx_return, num_cam_target

    # Strip device paths to unique part for matching with device details
    format_device_paths = []
    for temp_path in device_paths:
        temp_format = re.findall("\\\\\\\\\\?\\\(.*)#{", temp_path)
        temp_format = temp_format[0]
        temp_format = temp_format.replace("#", "\\")
        format_device_paths.append(temp_format) # Diff is lowercase vs uppercase, and # -> \

    # Check if there is a saved CamusInfo.csv which details Camera and Device Path Info
    file_info = r'CamusInfo.csv'
    flag_file_info_found = os.path.isfile(file_info)
    if flag_file_info_found:
        print(f'Camera Selection: Camus info file {file_info} found')
        df = pd.read_csv(file_info)
        # ### !!!
        # ### Make sure there are no duplicate camera numbers?
        # ### !!!
    else:
        # Otherwise create a blank dataframe
        print(f'Camera Selection: Camus info file {file_info} was not found in {os.getcwd()}')
        df = pd.DataFrame(columns=['CameraNum', 'DevicePath', 'Notes'])
        
    # Fill in dataframe with dummy active camera info
    df.insert(df.shape[1], "IndexCV2", -1)
    df.insert(df.shape[1], "Status", "Not found")
        
    # Find CamusInfo device paths among the currently connected camera device paths
    for i, temp_path in enumerate(format_device_paths):
        temp_match = df['DevicePath'] == temp_path.upper()
        if sum(temp_match):
            df.loc[temp_match,'IndexCV2'] = i
            df.loc[temp_match,'Status'] = "Found"
        # If camera are not listed in Camus file, display them too at the end
        else:
            df = df.append({'CameraNum': df["CameraNum"].max()+1
                            , 'DevicePath': temp_path
                            , 'Notes': device_names[i]
                            , 'IndexCV2': i
                            , 'Status': 'Plugged in, Not in file'}
                           , ignore_index = True)

    print('Choose from possible cameras:')
    for (count, device_path) in enumerate(df['DevicePath']):
        if df["Status"][count] == 'Not found':
            str_color = '\x1b[31;1m'
        else:
            str_color = '\x1b[36;1m'
        print(str_color + 
              f'Camera # {df["CameraNum"][count]:2d} = '
              f'{df["Status"][count]}: '
              f'{df["Notes"][count]} '
              f'(Path= {device_path}) '
              f'(temp index= {df["IndexCV2"][count]:2d})'
              + '\x1b[0m')

    # Choose camera from list
    df_row_default = df.where((df.Status == "Found") | (df.Status == "Plugged in, Not in file")).first_valid_index()
    assigned_num_default = int(df.loc[df_row_default, "CameraNum"])
    # Keep track of intended user numbers vs cv2 indexes
    num_cam_target = input(f"Enter the desired assigned camera number (default={assigned_num_default}): ") or assigned_num_default
    if isinstance(num_cam_target, str):
        try:
            num_cam_target = int(num_cam_target)
        except ValueError:
            print(f'ERROR: "{num_cam_target}" could not be converted to integer camera index')
            return idx_return, num_cam_target
    # Make sure camera selected from info file is currently registered
    if isinstance(num_cam_target, int) and (sum(df['CameraNum'] == num_cam_target) > 0):
        df_row_target = df.where(df.CameraNum == num_cam_target).first_valid_index()
        print(f'Trying camera number = {num_cam_target}, {df.loc[df_row_target, "Notes"]}: {df.loc[df_row_target, "DevicePath"]}')
        idx_return = df.IndexCV2[df_row_target].item()
    else:
        print(f'Camera index {num_cam_target} not valid')
        return idx_return, num_cam_target

    if idx_return >= 0:
        print(f'Target camera {num_cam_target} found at current python index {idx_return} ({df.loc[df_row_target,"Notes"]}: {df.loc[df_row_target, "DevicePath"]})')
    else:
        print(f'Target camera {num_cam_target} not found ({df.loc[df_row_target, "Notes"]}: {df.loc[df_row_target, "DevicePath"]})')

    return idx_return, num_cam_target


def input_number(): # Indefinite blocking call until New line
    txt = ""
    while True:
        temp_key = waitKey(0) & 0xFF
        if temp_key == ord("\n") or temp_key == ord("\r"): # Enter Key
            break
        else:
            txt = txt + chr(temp_key)

    num = int(txt)
    return num
