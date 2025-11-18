function camus_dir = CamusDir(lab_name)

path_script = matlab.desktop.editor.getActiveFilename;
camus_dir.script = fileparts(path_script); % Location of main Camus Matlab Scripts
cd(camus_dir.script);

% Windows formatting of paths
if ~ispc
    fprintf('Currently code only formatted for Windows\n');
    return;
end

if ~exist('lab_name', 'var') || isempty(lab_name)
    lab_name = 'Kimchi';
end

switch lower(lab_name)
    case 'kimchi'
        camus_dir.spreadsheet = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects'; % Should probably move into parent
        camus_dir.parent = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus';
        camus_dir.data_parent = fullfile(camus_dir.parent, 'DataCamus');
        camus_dir.summary = fullfile(camus_dir.data_parent, 'Summary'); % Within data
        camus_dir.analysis = fullfile(camus_dir.parent, 'Analysis');
        camus_dir.fig = fullfile(camus_dir.analysis, 'Fig'); % Within Analysis
    case 'opal'
        camus_dir.spreadsheet = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Opal_Lab\kimchi_lab_recordings';
        camus_dir.parent = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Opal_Lab\kimchi_lab_recordings';
        camus_dir.data_parent = fullfile(camus_dir.parent, 'DataCamus');
        camus_dir.summary = fullfile(camus_dir.data_parent, 'Summary'); % Within data
        camus_dir.analysis = fullfile(camus_dir.parent, 'Analysis');
        camus_dir.fig = fullfile(camus_dir.analysis, 'Fig'); % Within Analysis
    otherwise
        fprintf('Lab name %s not recognized!!\n', lab_name);
end

