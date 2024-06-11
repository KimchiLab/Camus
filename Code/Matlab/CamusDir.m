function camus_dir = CamusDir()

path_script = matlab.desktop.editor.getActiveFilename;
camus_dir.script = fileparts(path_script); % Location of main Camus Matlab Scripts
cd(camus_dir.script);

% Windows formatting of paths
if ~ispc
    fprintf('Currently code only formatted for Windows\n');
    return;
end
camus_dir.spreadsheet = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects'; % Should probably move into parent
camus_dir.parent = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus';
camus_dir.data_parent = fullfile(camus_dir.parent, 'DataCamus');
camus_dir.summary = fullfile(camus_dir.data_parent, 'Summary'); % Within data
camus_dir.analysis = fullfile(camus_dir.parent, 'Analysis');
camus_dir.fig = fullfile(camus_dir.analysis, 'Fig'); % Within Analysis

