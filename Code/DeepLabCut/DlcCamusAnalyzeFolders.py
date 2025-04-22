# -*- coding: utf-8 -*-
# Created on Wed Mar 10 08:44:03 2021
# @author: Eyal Kimchi
#
# Examples:
# Anaconda Prompt
# conda activate DEEPLABCUT
# cd C:\GitHub\Camus\Code\DeepLabCut
# cd D:\GitHub\Camus\Code\DeepLabCut
#
# python DlcCamusAnalyzeFolders.py --project C:\DLC\Camus-S-2023-12-22 --folder VideosToProcess --subfolder Y --gpu 0 --order R --videocreation N --num_shuffle -1 --csv Y --yaml config.yaml
# python \GitHub\Camus\Code\DeepLabCut\DlcCamusAnalyzeFolders.py --project \\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\DLC\Camus-S-2023-12-22 --folder \\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\DataCamus --subfolder Y --gpu 0 --order R --videocreation N --num_shuffle -1 --csv Y --yaml config.yaml
# or batch command
# %windir%\system32\cmd.exe "/c C:\ProgramData\Anaconda3\Scripts\activate.bat DEEPLABCUT && python DlcCamusAnalyzeFolders.py --project \\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\DLC\Camus-S-2023-12-22 --folder \\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\DataCamus\TEST --subfolder N --gpu 0 --order R --videocreation N --num_shuffle -1 --csv Y --yaml config.yaml"

import deeplabcut
import os
from pathlib import Path
import argparse
import re
import random

# Options via command line interface
parser = argparse.ArgumentParser(description = "Camus DeepLabCut command line options")
parser.add_argument("-p", "--project", help="Project path/path to config.yaml file? (default=%(default)s)", action="store", default=r"\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\DLC\Camus-S-2023-12-22")
parser.add_argument("-l", "--filelist", help="List of files to process, specified in a text file (default=%(default)s)", action="store", default="")
parser.add_argument("-f", "--folder", help="Folder to process, can be at same level of project folder, otherwise specify fully (default=%(default)s)", action="store", default="VideosToProcess")
parser.add_argument("-s", "--subfolder", help="Subfolders? Flag for whether to process videos in subfolders from a parent directory (default=%(default)s)", action="store", default=1)
parser.add_argument("-g", "--gpu", help="GPU Index (default=%(default)d)", action="store", default=0, type=int)
parser.add_argument("-o", "--order", help="Order to process files in: n=Newest first, o=Oldest first, r=Random order (default=%(default)s)", action="store", default='n')
parser.add_argument("-v", "--videocreation", help="Video creation after analysis? (default=%(default)s)", action="store", default="N")
parser.add_argument("-n", "--num_shuffle", help="Number of shuffle to use? (default=%(default)d, -1=newest)", action="store", default=-1, type=int)
parser.add_argument("-c", "--csv", help="Save data as csv? (default=%(default)s)", action="store", default="Y")
parser.add_argument("-y", "--yaml", help="Filename of config.yaml file (default=%(default)s)", action="store", default="config.yaml")
args = parser.parse_args() # Read arguments from command line

# Input parameters
idx_gpu = args.gpu # if args.gpu:  # Don't need to test since these options have defaults, and default may be 0
num_level_subfolder = args.subfolder
dir_folder_to_process = args.folder
path_project = args.project
flag_createvideo = args.videocreation.lower() == 'y'
flag_csv = args.csv.lower() == 'y'
file_config_yaml = args.yaml
order_sort = args.order.lower()
file_list = args.filelist

# DeepLabCut model path
num_batch = 16  # Memory maxes out even at 1, but it/sec increases from 1 (90) - 8 (160), then more slowly to 16=180. https://github.com/DeepLabCut/DeepLabCut/wiki/DOCSTRINGS#analyze_videos
n_tracks = 1  # Number of mice to look for in these files: 1 for most right of our experiments right now
config_path = os.path.join(path_project, file_config_yaml)
print(f"Config file path: {config_path}")
shuffle = args.num_shuffle
if shuffle == -1:
    dir_iteration = [f for f in Path(os.path.join(path_project, 'dlc-models')).iterdir() if f.is_dir()]
    dir_iteration = sorted(dir_iteration, key=os.path.getmtime, reverse=True)
    dir_iteration = dir_iteration[0]
    print(f"Iteration = {dir_iteration}")
    dir_shuffle = [f for f in Path(dir_iteration).iterdir() if f.is_dir()]
    dir_shuffle = sorted(dir_shuffle, reverse=True)
    dir_shuffle = dir_shuffle[0]
    print(f"Shuffle = {dir_shuffle}")
    shuffle = int(re.match('.*?shuffle([0-9]+)$', str(dir_shuffle)).group(1));
print(f"Shuffle = {shuffle}")

# Check if processing a file list or by folders
if file_list:
    print(f"Using file list {file_list}")
    # open the file in read mode, read, close
    file_txt = open(file_list, "r") 
    txt = file_txt.read() 
    file_txt.close() 
    list_files = txt.split("\n") 
    if order_sort == 'n': # Alphabetical, since don't have time here
        list_files = sorted(list_files, reverse=False)
    elif order_sort == 'o': # Oldest first
        list_files = sorted(list_files, reverse=True)
    elif order_sort == 'r': # Random Order
        list_files = sorted(list_files, key=lambda x: random.random())    
    else: # Original file order
        list_files = list_files

    for vtype in ['.avi']:
        deeplabcut.analyze_videos(config_path, list_files, shuffle=shuffle, videotype=vtype, save_as_csv=flag_csv, auto_track=True, n_tracks=n_tracks, batchsize=num_batch, gputouse=idx_gpu)  # Will save intermediate files in same folder the avi is
        if flag_createvideo:
            deeplabcut.create_labeled_video(config_path, list_files, videotype=vtype, shuffle=shuffle) # Create a video labeled with all the detections stored in a '*_full.pickle' file.  # Single animal, https://github.com/DeepLabCut/DeepLabCut/blob/main/docs/standardDeepLabCut_UserGuide.md
else:
    # Folder with files to analyze: Better to do this from a local directory?, server could be slow for large amounts of data?
    if '\\' in dir_folder_to_process or ':' in dir_folder_to_process:
        dir_video_parent = dir_folder_to_process
    else:
        dir_video_parent = os.path.abspath(os.path.join(path_project, os.pardir))
        dir_video_parent = os.path.join(dir_video_parent, dir_folder_to_process)
    print("Video Parent Dir:", dir_video_parent)

    # DLC output saving:
    # Saving in original directory? Yes.
        # Note: Did not do this for PolleyLab due to .avi.txt files which were problematic: 
            # First they are processed due to being .avi.txt
            # Then they are reprocessed as the saved data file, which has .avi in the middle of the filename
            # Ideally DLC would just look at final .ext, but this involved multiple layers of issues
    # Save in SubDir in original directory? Previous best compromise
        # Extra step-- doesn't seem like it should be necessary
        # Still complicated to create labeled movies, though easier intermediate step since close by
    # Saving in separate/DLC data only dir?
        # dir_dlc_save = os.path.join(dir_dlc, 'DataDLC') 
        # Number of data files gets too large/unwieldy due to too many files in DLC directory, maginified by multiple files
        # Also gets hard to create labeled videos, which expect original video and result to be in same dir
        
    def get_subfolders(parent_folder, num_levels):
        subfolders = [parent_folder]  # Include the parent folder itself
        current_level = [parent_folder]
        for _ in range(num_levels):
            next_level = []
            for folder in current_level:
                try:
                    dirs = [os.path.join(folder, d) for d in os.listdir(folder) if os.path.isdir(os.path.join(folder, d))]
                    next_level.extend(dirs)
                except PermissionError:
                    print(f"Permission denied: {folder}")
            subfolders.extend(next_level)
            current_level = next_level
        return subfolders

    # Example usage
    n_levels = int(num_level_subfolder) if num_level_subfolder.isdigit() else 1
    subfolders = get_subfolders(dir_video_parent, n_levels)
    print(f"Found {len(subfolders)} subfolders within {n_levels} levels.")

    # Go through folders and analyze most recently modified folders first
    # FYI: This function requires all files to be in subfolders
    if order_sort == 'n': # Newest first
        subfolders = sorted(subfolders, key=os.path.getmtime, reverse=True)
    elif order_sort == 'o': # Oldest first
        subfolders = sorted(subfolders, key=os.path.getmtime, reverse=False)
    elif order_sort == 'r': # Random Order
        subfolders = sorted(subfolders, key=lambda x: random.random())    
    else: # Alphabetical
        subfolders = sorted(subfolders)

    for i, subfolder in enumerate(subfolders):
        if str(subfolder).find('Prob') >= 0 or str(subfolder).find('Archive') >= 0 or str(subfolder).find('Summary') >= 0 or str(subfolder).upper().find('TEST') >= 0:  # Skip ProbSessions and Archive folders
            print(f'\nSubFolder {i+1}/{len(subfolders)}: Skipping {subfolder}')
        else:
            print(f'\nSubFolder {i+1}/{len(subfolders)}: {subfolder}')
            for vtype in ['.avi']:
                dir_dlc_save = subfolder
                # dir_dlc_save = os.path.join(subfolder, 'DataDLC')
                deeplabcut.analyze_videos(config_path, [subfolder], shuffle=shuffle, videotype=vtype, save_as_csv=flag_csv, destfolder=dir_dlc_save, auto_track=True, n_tracks=n_tracks, batchsize=num_batch, gputouse=idx_gpu)  # https://github.com/DeepLabCut/DeepLabCut/blob/main/deeplabcut/gui/tabs/analyze_videos.py
                if flag_createvideo:
                    # dir_dlc_save_video = os.path.join(subfolder, 'DataDLC') # Unfortunately does not play nicely, expects it to be in same directory regardless
                    # deeplabcut.create_video_with_all_detections(config_path, [subfolder], videotype=vtype, shuffle=shuffle, destfolder=dir_dlc_save) # Create a video labeled with all the detections stored in a '*_full.pickle' file.  # Multi animal
                    # deeplabcut.create_labeled_video(config_path, [subfolder], videotype=vtype, shuffle=shuffle, destfolder=dir_dlc_save, draw_skeleton=True) # Create a video labeled with all the detections stored in a '*_full.pickle' file.  # Single animal, https://github.com/DeepLabCut/DeepLabCut/blob/main/docs/standardDeepLabCut_UserGuide.md
                    deeplabcut.create_labeled_video(config_path, [subfolder], videotype=vtype, shuffle=shuffle, destfolder=dir_dlc_save) # Create a video labeled with all the detections stored in a '*_full.pickle' file.  # Single animal, https://github.com/DeepLabCut/DeepLabCut/blob/main/docs/standardDeepLabCut_UserGuide.md

print("Done")
