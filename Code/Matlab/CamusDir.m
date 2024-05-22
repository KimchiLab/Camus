function camus_dir = CamusDir()

path_script = matlab.desktop.editor.getActiveFilename;
camus_dir.script = fileparts(path_script); % Location of main Camus Matlab Scripts
cd(camus_dir.script);

% Windows formatting of paths
if ~ispc
    fprintf('Currently code only formatted for Windows\n');
    return;
end
camus_dir.data_parent = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\DataCamus';
camus_dir.spreadsheet = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects';
camus_dir.summary = fullfile(camus_dir.data_parent, 'Summary');
camus_dir.analysis = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\Analysis';
camus_dir.fig = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\Analysis\Fig';

