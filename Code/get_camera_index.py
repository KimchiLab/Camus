# -*- coding: utf-8 -*-
"""
Created on Sat Jul 29 23:21:32 2023

@author: ekimc
"""

import os.path # To navigate paths within the OS
import re # Regular Expressions
import pandas as pd # To load csv files using pandas
from pygrabber.dshow_graph import FilterGraph # To get Windows DevicePath info for each camera

def get_camera_index():
    """ Try to identify a specific windows camera to get OpencCV index, which may not be stable """
    idx_cam_target = -1 # Default error return value
    idx_return = -1 # Default error return value

    # first find what cameras are currently connected to/registered with Windows
    # Get camera info using Windows DSHOW API from pygrabber
    graph = FilterGraph()
    try:
        device_names = graph.get_input_devices() # Get device default friendly names, may have more than 1 with same name
        device_paths = graph.get_input_device_paths() # Get DevicePath for each device, unique even if same Friendly names
    except ValueError:
        print('ERROR: No available cameras at the moment on this computer!\n')
        return idx_return, idx_cam_target

    # Strip device paths to unique part for matching with device details
    format_device_paths = []
    for temp_path in device_paths:
        temp_format = re.findall("\\\\\\\\\\?\\\(.*)#{", temp_path)
        temp_format = temp_format[0]
        temp_format = temp_format.replace("#", "\\")
        format_device_paths.append(temp_format) # Diff is lowercase vs uppercase, and # -> \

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
        
    # Fill in dataframe with active camera info
    df.insert(df.shape[1], "IndexCV2", -1)
    df.insert(df.shape[1], "Status", "Not found")
        
    # Find the target device path info among the currently registered device paths
    for i, temp_path in enumerate(format_device_paths):
        temp_match = df['DevicePath'] == temp_path.upper()
        if sum(temp_match):
            df.loc[temp_match,'IndexCV2'] = i
            df.loc[temp_match,'Status'] = "Found"
        # Check which cameras are not listed in Camus file and display them too at the end
        else:
            df = df.append({'CameraNum': len(df.index)
                            , 'DevicePath': temp_path
                            , 'Notes': device_names[i]
                            , 'IndexCV2': i
                            , 'Status': 'Plugged in, Not in file'}
                           , ignore_index = True)

    print('Choose from possible cameras:')
    for (count, device_path) in enumerate(df['DevicePath']):
        print(f'{df["CameraNum"][count]:2d} = {df["Status"][count]}: {df["Notes"][count]} ({device_path})')

    # Choose camera from list
    idx_default = df.where((df.Status == "Found") | (df.Status == "Plugged in, Not in file")).first_valid_index()
    idx_cam_target = input(f"Enter the camera index (default={idx_default}): ") or idx_default
    if isinstance(idx_cam_target, str):
        try:
            idx_cam_target = int(idx_cam_target)
        except ValueError:
            print(f'ERROR: "{idx_cam_target}" could not be converted to integer camera index')
            return idx_return, idx_cam_target
    if isinstance(idx_cam_target, int) and 0 <= idx_cam_target < len(df):
        print(f'Trying camera index = {idx_cam_target}, {df.loc[idx_cam_target, "Notes"]}: {df.loc[idx_cam_target, "DevicePath"]}')
    else:
        print(f'Camera index {idx_cam_target} not valid')
        idx_cam_target = -1 # Default error return value
        return idx_return, idx_cam_target

    # Make sure camera selected from info file is currently registered
    # Find intended target camera number and translate to devicepath (unique Windows info)
    mask = df["CameraNum"] == idx_cam_target
    # Make sure camera is in the csv info file
    if sum(mask) == 0:
        print(f'Target camera {idx_cam_target} not found in Camus info file {file_info} from {os.getcwd()}')
        return idx_return, idx_cam_target
    # If found, identify target_devicepath for the selected camera
    target_devicepath = df.loc[mask, "DevicePath"]
    target_devicepath = target_devicepath.to_string(index = False) # convert to string
    idx_return = df.IndexCV2[mask].item()

    # # Find the target device path info among the currently registered device paths
    # for i, temp_path in enumerate(format_device_paths):
    #     if temp_path.upper() == target_devicepath.upper():
    #         idx_return = i
    if idx_return >= 0:
        print(f'Target camera {idx_cam_target} found at registered index {idx_return} ({df.loc[idx_cam_target,"Notes"]}: {df.loc[idx_cam_target, "DevicePath"]})')
    else:
        print(f'Target camera {idx_cam_target} not found ({df.loc[idx_cam_target, "Notes"]}: {df.loc[idx_cam_target, "DevicePath"]})')

    return idx_return, idx_cam_target
