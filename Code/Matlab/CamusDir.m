function dir_camus = CamusDir()

path_script = matlab.desktop.editor.getActiveFilename;
dir_camus.script = fileparts(path_script); % Location of main Camus Matlab Scripts
cd(dir_camus.script);

% Windows formatting of paths
if ~ispc
    fprintf('Currently code only formatted for Windows\n');
    return;
end
dir_camus.data_parent = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\DataCamus';
dir_camus.spreadsheet = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects';

