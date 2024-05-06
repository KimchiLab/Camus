# Matlab Code for Camus Analysis of DeepLabCut data  

Steps to analyze Code for injection related sessions.  
	This assumes that files have been processed by the Camus DeepLabCut network (happens in background on lab GPUs currently)  

1. Copy the CamusInjection.xlsx file from OneDrie to the server: \\\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects  
1. Load CamusInjAnalysisOverTime.m in Matlab
	1. This script will extract and combine features for each selection mouse-injection session
	1. Set the parameters for which files should be analyzed
	1. The script then goes through and starts calculating relevant features, such as velocity, for each mouse/injection session 
	1. At the end this script will combine features across all mice/sessions for a given injection into a Merged database: CamusInjDbBinFeatures...
1. To plot the results, run CamusInjectionsPlotResults.m in Matlab
	1. The function will by default load up the last database file logged, but you can also specify which file to load manually
1. To add new features to the analysis over time: edit CamusInjFeatureExtraction.m in Matlab
	1. Make sure to change list of features and/or flags if features have changed, so that files will be reprocessed

	
