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
        # print(f'{df["CameraNum"][count]:2d} = {df["Status"][count]}: {df["Notes"][count]} ({device_path})')
        print((f'Camera # {df["CameraNum"][count]:2d} = '
               f'{df["Status"][count]}: '
               f'{df["Notes"][count]} '
               f'(Path= {device_path}) '
               f'(temp index= {df["IndexCV2"][count]:2d})'))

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
