# Matlab Code for Camus Analysis of DeepLabCut data  

Steps to analyze Code for injection related sessions.  
	This assumes that files have been processed by the Camus DeepLabCut network (happens in background on lab GPUs currently)  

1. Copy the MouseColony.xlsx file from OneDrie to the server: \\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects  
1. Load CamusInjPreprocess.m in Matlab
	1. This script will combine all the individual DeepLabCut Movies
	1. Set the parameters for which files should be analyzed
	1. Run the script
		1. Combination within mouse/injection: Combine all the relevant video data for a given injection into a Merged session: CamusDlcMerge- ... Mouse and injection information
		1. Combination across mice/injections: Combines all the relevant data across all selected injections into a major file: DbCamusInjPreprocess- ... date analyzed
		
1. Run CamusInjFeatureExtraction.m in Matlab
	1. The script then goes through and starts calculating relevant features, such as velocity, for each mouse/injection session and then combines them across all mice/sessions
	1. This is the script to edit to add new features to the analyses
	
1. To plot the results, run CamusInjectionsPlotResults.m in Matlab
	
	
