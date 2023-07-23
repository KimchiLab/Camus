from pygrabber.dshow_graph import FilterGraph
import re
import pandas as pd
import os.path

# Default return value
def CamusIndex():
    idx = -1
    
    # Get camera info using Windows DSHOW API from pygrabber
    graph = FilterGraph()
    devices = graph.get_input_devices() # Get device default friendly names
    device_paths = graph.get_input_device_paths() # Get DevicePath for each device, unique even if same Friendly names
    
    # Strip device path to unique part for matching with device details
    format_device_paths = []
    for temp_path in device_paths:
        # print(re.findall("mi_00#([\d&a-zA-Z]*)#{", temp_path))
        # print(i, re.findall("\\\\\\\\\\?\\\(.*)#{", temp_path)) # Diff is lowercase vs uppercase, and # -> \
        temp_format = re.findall("\\\\\\\\\\?\\\(.*)#{", temp_path)
        temp_format = temp_format[0]
        temp_format = temp_format.replace("#", "\\")
        format_device_paths.append(temp_format) # Diff is lowercase vs uppercase, and # -> \
    
    # Load Camera and Device Path Info
    file_info = r'CamusInfo.csv'
    if os.path.isfile(file_info):
        df = pd.read_csv(file_info)
    else:
        print("Camus info file %s was not found in %s" % (file_info, os.getcwd()))
        return idx
    
    # Choose camera
    target_cam_num = 0 # Make sure this is in the info file
    # Find intended target camera number and translate to devicepath (unique Windows info)
    mask = df["CameraNum"] == target_cam_num
    # Make sure camera is in the csv info file
    if sum(mask) == 0:
        print("Target camera %d not found in Camus info file %s was not found in %s" % (target_cam_num, file_info, os.getcwd()))
        return idx
    
    target_devicepath = df["DevicePath"][mask]
    target_devicepath = target_devicepath.to_string(index = False) # convert to string
    
    # Find the target device path info among the current possible paths
    for i, temp_path in enumerate(format_device_paths):
        if temp_path.upper() == target_devicepath.upper():
            idx = i
    
    if idx == -1:
        print("Target camera %d not found" % (target_cam_num))
    else:
        print("Target camera %d found at index %d" % (target_cam_num, idx))
    return idx
    
