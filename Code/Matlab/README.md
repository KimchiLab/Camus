# Matlab Code for Camus Analysis of DeepLabCut data  

Steps to analyze camus sessions in Matlab.  
	This assumes that files have been processed by the Camus DeepLabCut network (happens in background on lab GPUs currently)  

1. Copy the CamusSessions.xlsx file from OneDrive to the server: \\\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects  

1. Run CamusSessionsAnalysisOverTime.m in Matlab
	1. This script will extract and combine features for each selected mouse session
	1. Set the parameters for which files should be analyzed
	1. The script then goes through and starts calculating relevant features, such as velocity, for each mouse/injection session 
	1. At the end this script will combine features across all mice/sessions into a Merged database: CamusSessionsDbBinFeatures...
1. To add new features to the analysis over time: edit CamusSessionsFeatureExtraction.m in Matlab
	1. Make sure to change list of features and/or flags if features have changed, so that files will be reprocessed
1. To plot the results, including for various groups, you can use CamusSessionsPlannedAnalyses.m to streamline various analyses  
	1. The function can by default load up the last database file logged, but you can also specify which file to load manually
1. To export data for linear mixed effects models analysis in R, use CamusSessionsMixedEffectsModel.m  

## Possible file processing errors
You may get an error when using CamusSessionsAnalysisOverTime.m that DLC has 0 frames, resulting in a message:  
***No DLC frames, likely file not closed correctly, try resaving (e.g. with VLC), and then reanalyzing with DLC.***
If this is the case, you can usually rescue the file by resaving it using VLC. To do so:
1. Move the file and any previously DeepLabCut analysis for that file to an Archive folder. We recommend ***never*** deleting original data
1. Open VLC media player (from https://www.videolan.org/)
1. Open the Media menu and select Convert/Save
1. Add the file that needs to be converted by clicking Add or drag it into the File Selection Window
1. Click Convert/Save
1. Prolfile: Make sure Video - H.264 + MP3 (MP4) is selected
1. Click on the wrench and make sure AVI is selected, then click Save
1. Save the destination file in the original folder with the original name
1. Click Start. The status bar at the bottom will go from left to right as the file is processed.
1. Make sure DLC has processed the updated file before re-running the Matlab code
	
### Additional files
This library makes use of 
1. fit_ellipse.m by Ohad Gal from https://www.mathworks.com/matlabcentral/fileexchange/3215-fit_ellipse  
1. TaubinSVD.m from https://people.cas.uab.edu/~mosya/cl/TaubinSVD.m
