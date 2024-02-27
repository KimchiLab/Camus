# -*- coding: utf-8 -*-
# Created on Wed Mar 10 08:44:03 2021
# @author: Eyal Kimchi
#
# 
# Examples:
# Anaconda Prompt
# conda activate DEEPLABCUT
# cd D:\GitHub\Camus\Code\DeepLabCut
#
# python DlcCamusAnalyzeFolders.py --project Camus-C-2023-08-30 --drive C --folder SampleVideo --subfolder N --gpu 0 --order N --videocreation Y -num_shuffle 5
# python DlcCamusAnalyzeFolders.py -p Camus-S-2023-12-14 -d C -f SampleVideo -s N -g 1 -o N -v Y -n 2
# python DlcCamusAnalyzeFolders.py -p Camus-S-2023-12-22 -d C -f SampleVideo -s N -g 0 -o N -v Y -n 1
# python DlcCamusAnalyzeFolders.py -p Camus-S-2023-12-22 -d C -f VideosToProcess -s Y -g 0 -o N -v N -n 1
#
# conda activate DEEPLABCUT
# cd C:\GitHub\Camus\Code\DeepLabCut
# python DlcCamusAnalyzeFolders.py --project Camus-S-2023-12-22 --drive C --folder SampleVideo --subfolder N --gpu 0 --order N --videocreation Y --num_shuffle 3
# python DlcCamusAnalyzeFolders.py --project Camus-S-2023-12-22 --drive C --folder VideosToProcess --subfolder Y --gpu 0 --order N --videocreation N --num_shuffle 3
# python DlcCamusAnalyzeFolders.py --project Camus-S-2023-12-22 --drive D --folder VideosToProcess --subfolder Y --gpu 0 --order N --videocreation N --num_shuffle 1
# python DlcCamusAnalyzeFolders.py --project Camus-S-2023-12-22 --drive D --folder VideosToProcess --subfolder Y --gpu 1 --order N --videocreation N --num_shuffle 1
#
# or batch command
# %windir%\system32\cmd.exe "/c C:\ProgramData\Anaconda3\Scripts\activate.bat DEEPLABCUT && python DlcCamusAnalyzeFolders.py -p Camus-S-2023-12-22 -d C -f VideosToProcess -s Y -g 0 -o N -v N -n 1
#
# To create videos
# python DlcCamusAnalyzeFolders.py --gpu 1 --csv N --videocreation Y --project Camus-S-2023-12-22 --drive C --folder \\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\DLC\SampleVideo --subfolder N --order N --num_shuffle 1

import deeplabcut
import os
from pathlib import Path
import argparse

# Options via command line interface
parser = argparse.ArgumentParser(description = "Camus DeepLabCut command line options")
parser.add_argument("-p", "--project", help="Project path within DLC folder? (default=%(default)s)", action="store", default="Camus-S-2023-12-22")
parser.add_argument("-d", "--drive", help="Drive for DLC folder? (default=%(default)s)", action="store", default="C")
parser.add_argument("-f", "--folder", help="Folder to process, can be within DLC folder, otherwise specify fully (default=%(default)s)", action="store", default="VideosToProcess")
parser.add_argument("-s", "--subfolder", help="Subfolders? Flag for whether to process videos in subfolders from a parent directory (default=%(default)s)", action="store", default='Y')
parser.add_argument("-g", "--gpu", help="GPU Index (default=%(default)d)", action="store", default=0, type=int)
parser.add_argument("-o", "--order", help="Order to process files in: n=Newest first, o=Oldest first (default=%(default)s)", action="store", default='n')
parser.add_argument("-v", "--videocreation", help="Video creation after analysis? (default=%(default)s)", action="store", default="N")
parser.add_argument("-n", "--num_shuffle", help="Number of shuffle to use? (default=%(default)d)", action="store", default=1, type=int)
parser.add_argument("-c", "--csv", help="Save data as csv? (default=%(default)s)", action="store", default="Y")
args = parser.parse_args() # Read arguments from command line

# Input parameters
drive_dlc = args.drive
idx_gpu = args.gpu # if args.gpu:  # Don't need to test since these options have defaults, and default may be 0
flag_reverse = args.order.lower() == 'n'
flag_subfolder = args.subfolder.lower() == 'y'
dir_folder_to_process = args.folder
flag_createvideo = args.videocreation.lower() == 'y'
flag_csv = args.csv.lower() == 'y'

# Folder with files to analyze: Better to do this from a local directory for now, server is very slow for large amounts of data
dir_dlc = os.path.join(drive_dlc + ':' + os.sep, 'DLC') # Local
if '\\' in dir_folder_to_process:
    dir_video_parent = dir_folder_to_process
else:
    dir_video_parent = os.path.join(dir_dlc, dir_folder_to_process)

# DeepLabCut model path
project = args.project
project_path = os.path.join(dir_dlc, project)
config_path = os.path.join(project_path, 'config.yaml')
shuffle = args.num_shuffle
num_batch = 16  # Memory maxes out even at 1, but it/sec increases from 1 (90) - 8 (160), then more slowly to 16=180. https://github.com/DeepLabCut/DeepLabCut/wiki/DOCSTRINGS#analyze_videos
n_tracks = 1  # Number of mice to look for in these files: 1 for most right of our experiments right now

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

print("Video Parent Dir:", dir_video_parent)

if flag_subfolder:
    # Go through folders and analyze most recently modified folders first
    # FYI: This function requires all files to be in subfolders
    subfolders = [f for f in Path(dir_video_parent).iterdir() if f.is_dir()]
    subfolders = sorted(subfolders, key=os.path.getmtime, reverse=flag_reverse)
else:
    subfolders = [dir_video_parent]

for i, subfolder in enumerate(reversed(subfolders)):
    if str(subfolder).find('Prob') >= 0 or str(subfolder).find('Archive') >= 0:  # Skip ProbSessions and Archive folders
        print(f'Skipping {subfolder}')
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
