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

	
### Additional files
This library makes use of 
1. fit_ellipse.m by Ohad Gal from https://www.mathworks.com/matlabcentral/fileexchange/3215-fit_ellipse  
1. TaubinSVD.m from https://people.cas.uab.edu/~mosya/cl/TaubinSVD.m
