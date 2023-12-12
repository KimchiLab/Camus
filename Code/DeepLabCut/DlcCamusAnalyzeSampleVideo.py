# -*- coding: utf-8 -*-
"""
Created on Wed Mar 10 08:44:03 2021
@author: Eyal Kimchi
"""

import deeplabcut
import os
from pathlib import Path

# prefix = r'\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\DLC'  # Server
prefix = r'C:\DLC'  # Local
project = 'Camus-C-2023-08-30'
project_path = os.path.join(prefix,project)
config_path = os.path.join(project_path,'config.yaml')
shuffle = 4  # ResNet50: 500 frames
num_batch = 16  # Memory maxes out even at 1, but it/sec increases from 1 (90) - 8 (160), then more slowly to 16=180. https://github.com/DeepLabCut/DeepLabCut/wiki/DOCSTRINGS#analyze_videos
idx_gpu = 0  # https://github.com/DeepLabCut/DeepLabCut/wiki/DOCSTRINGS#analyze_videos
flag_create_video = True

dir_grandparent = r'\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus' # Server
dir_grandparent = r'C:\DLC' # Local
dir_video_parent = os.path.join(dir_grandparent, 'SampleVideo')
# DLC output saving:
# Saving in separate/DLC data only dir?
    # dir_dlc_save = os.path.join(dir_grandparent, 'DataDLC') 
    # Number of data files gets too large/unwieldy due to too many files in DLC directory, maginified by multiple files
    # Also gets hard to create labeled videos, which expect original video and result to be in same dir
# Saving in original directory?
    # .avi.txt files are very problematic: 
        # First they are processed due to being .avi.txt
        # Then they are reprocessed as the saved data file, which has .avi in the middle of the filename
    # Ideally DLC would just look at final .ext, but this is unlikely to be incorporated any time soon, and many sharing
# Save in SubDir in original directory? Likely best compromise for now...
    # Extra step-- doesn't seem like it should be necessary
    # Still complicated to create labeled movies, though easier intermediate step since close by

print("Video Parent Dir:", dir_video_parent)
# Go through folders and analyze most recently modified folders first
for vtype in ['.avi']:
    dir_dlc_save = os.path.join(dir_video_parent, 'DataDLC')
    # deeplabcut.analyze_videos(config_path, [dir_video_parent], shuffle=shuffle, videotype=vtype, save_as_csv=True, destfolder=dir_dlc_save, auto_track=True, n_tracks=1, batchsize=num_batch, gputouse=idx_gpu, dynamic=(True, .5, 10))  # Not clearly faster with dynamic cropping
    deeplabcut.analyze_videos(config_path, [dir_video_parent], videotype=vtype, shuffle=shuffle, gputouse=idx_gpu, save_as_csv=True, destfolder=dir_dlc_save, batchsize=num_batch, auto_track=True, n_tracks=1)  # https://github.com/DeepLabCut/DeepLabCut/blob/main/deeplabcut/gui/tabs/analyze_videos.py
    # deeplabcut.analyze_videos_converth5_to_csv(videos,listofvideos=True,)
    # deeplabcut.create_video_with_all_detections(config_path, videos=videos, videotype=videotype, shuffle=shuffle,)
    if flag_create_video:
        deeplabcut.create_video_with_all_detections(config_path, [dir_dlc_save], videotype=vtype, shuffle=shuffle, destfolder=dir_dlc_save) # Create a video labeled with all the detections stored in a '*_full.pickle' file.
