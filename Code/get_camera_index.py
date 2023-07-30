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

    # first find what cameras are registered with Windows
    # Get camera info using Windows DSHOW API from pygrabber
    graph = FilterGraph()
    device_names = graph.get_input_devices() # Get device default friendly names, may have more than 1 with same name
    device_paths = graph.get_input_device_paths() # Get DevicePath for each device, unique even if same Friendly names

    # Strip device paths to unique part for matching with device details
    format_device_paths = []
    for temp_path in device_paths:
        temp_format = re.findall("\\\\\\\\\\?\\\(.*)#{", temp_path)
        temp_format = temp_format[0]
        temp_format = temp_format.replace("#", "\\")
        format_device_paths.append(temp_format) # Diff is lowercase vs uppercase, and # -> \

    # Check if there is saved Camera and Device Path Info
    file_info = r'CamusInfo.csv'
    flag_file_info_found = os.path.isfile(file_info)
    if flag_file_info_found:
        print(f'Camera Selection: file {file_info} found')
        df = pd.read_csv(file_info)
        df.insert(df.shape[1], "IndexCV2", -1)
        df.insert(df.shape[1], "Status", "Not found")
        for (count, device_path) in enumerate(df['DevicePath']):
            # Find the target device path info among the currently registered device paths
            for i, temp_path in enumerate(format_device_paths):
                if temp_path.upper() == device_path.upper():
                    df["IndexCV2"][count] = i
                    df["Status"][count] = "Found"
                    break
            print(f'{df["CameraNum"][count]:2d} = {df["Status"][count]}: {df["Notes"][count]} ({device_path})')
                
        # Choose camera from list
        idx_default = df.Status.where(df.Status == "Found").first_valid_index()
        idx_cam_target = input(f"Enter the camera index (default={idx_default}): ") or idx_default
        if isinstance(idx_cam_target, str):
            idx_cam_target = int(idx_cam_target)
        if isinstance(idx_cam_target, int) and 0 <= idx_cam_target <= len(df):
            print(f'Trying camera index = {idx_cam_target}, {df["Notes"][idx_cam_target]}: {df["DevicePath"][idx_cam_target]}')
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
        target_devicepath = df["DevicePath"][mask]
        target_devicepath = target_devicepath.to_string(index = False) # convert to string
        idx_return = df.IndexCV2[mask].item()

        # # Find the target device path info among the currently registered device paths
        # for i, temp_path in enumerate(format_device_paths):
        #     if temp_path.upper() == target_devicepath.upper():
        #         idx_return = i
        if idx_return >= 0:
            print(f'Target camera {idx_cam_target} found at registered index {idx_return} ({df["Notes"][idx_cam_target]}: {df["DevicePath"][idx_cam_target]})')
        else:
            print(f'Target camera {idx_cam_target} not found ({df["Notes"][idx_cam_target]}: {df["DevicePath"][idx_cam_target]})')

    else:
        print(f'Camera Selection: Camus info file {file_info} was not found in {os.getcwd()}')
        print('Choose from currently registered cameras:')
        for (count, device_name) in enumerate(device_names):
            print(f'{count:2d}: {device_name}')
            
        idx_default = 0
        idx_cam_target = input(f'Enter the camera index (default={idx_default}): ') or idx_default
        if isinstance(idx_cam_target, str):
            idx_cam_target = int(idx_cam_target)
        if 0<= idx_cam_target <= len(device_names):
            print(f'Using camera index = {idx_cam_target}, {device_names[idx_cam_target]}')
            idx_return = idx_cam_target
        else:
            print(f'Camera index {idx_cam_target} not valid')
    return idx_return, idx_cam_target
