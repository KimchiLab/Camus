# Matlab Code for Camus Analysis of DeepLabCut data  

Steps to analyze Code for injection related sessions.  
	This assumes that files have been processed by the Camus DeepLabCut network (happens in background on lab GPUs currently)  

1. Copy the CamusInjection.xlsx file from OneDrie to the server: \\\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects  
1. Load CamusInjPreprocessDlc.m in Matlab
	1. This script will combine all the individual DeepLabCut Movies for each mouse-injection session
	1. Set the parameters for which files should be analyzed
	1. Run the script to combine all the relevant video data for a given injection into a Merged session: CamusDlcMerge- ... Mouse and injection information
		
1. Run CamusInjFeatureExtraction.m in Matlab
	1. This is the script to edit to add new features to the analyses
	1. The script then goes through and starts calculating relevant features, such as velocity, for each mouse/injection session 
	1. At the end this script will combine features across all mice/sessions
	
1. To plot the results, run CamusInjectionsPlotResults.m in Matlab
	
	
