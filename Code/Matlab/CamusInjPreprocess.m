%% Load injection data
dir_colony = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects';  % Only backups of the colony file live here
file_colony = 'MouseColony.xlsx';
opts = detectImportOptions(fullfile(dir_colony, file_colony), 'Sheet', 'Injections');
opts.VariableTypes{strcmpi(opts.VariableNames, 'MouseID')} = 'char';
% opts.VariableTypes{strcmpi(opts.VariableNames, 'Time')} = 'datetime';  % Not sure why this doesn't work
tbl_inj = readtable(fullfile(dir_colony, file_colony), opts, 'Sheet', 'Injections');

%% Find relevant injections
mask_include = true(size(tbl_inj, 1), 1);
mask_include = mask_include & strcmpi(tbl_inj.LightDark, 'Dark'); 
mask_include = mask_include & tbl_inj.Problem ~= 1; 
% mask_include = mask_include & ~strcmpi(tbl_inj.Substance, 'None'); 
% mask_include = mask_include & startsWith(tbl_inj.Substance, 'LPS');
% mask_include = mask_include & (startsWith(tbl_inj.Substance, 'Sal') | startsWith(tbl_inj.Substance, 'Scop'));
% mask_include = mask_include & startsWith(tbl_inj.Substance, 'LPS: E.Coli');
% mask_include = mask_include & startsWith(tbl_inj.Substance, 'LPS: Salmonella');
% mask_include = mask_include & startsWith(tbl_inj.Substance, 'Scop');
mask_include = mask_include & startsWith(tbl_inj.Substance, 'Sal');
tbl_sub = tbl_inj(mask_include, :);

%% Convert injection dates & times to datetimes
for i_row = 1:size(tbl_sub, 1)
    tbl_sub.dts_inj(i_row) = datetime(tbl_sub.Time(i_row)*60*60*24+1, 'ConvertFrom', 'epochtime', 'Epoch', tbl_sub.DateInj(i_row));
end

%% Preprocessrelevant files for each injection
dir_server_parent = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\DataCamus';
max_hours = 72;

% Do by mouse to save some of the processing
[mouseid, ~, hash_mouseid] = unique(tbl_sub.MouseID);
tic_mouse = tic;
for i_mouse = 1:max(hash_mouseid)
% for i_mouse = 1
    fprintf('\n%3d/%3d: Mouse %s\n', i_mouse, max(hash_mouseid), mouseid{i_mouse});

    % Get files in server sub folder
    dir_server_sub = fullfile(dir_server_parent, mouseid{i_mouse});
    file_server_sub = dir(fullfile(dir_server_sub, '*.avi'));
    filename_server_sub = {file_server_sub.name}';

    % Get datetimes for each file
    tokens = regexpi(filename_server_sub, '^([A-Za-z\d]{1,5})_(\d{8})-(\d{6})_Cam(\d{1,3})', 'tokens');
    if isempty(tokens)
        fprintf('No files found!!!\n');
        continue;
    end
    tokens = vertcat(tokens{:});
    tokens = vertcat(tokens{:});
    cell_dts = [vertcat(tokens{:, 2}), vertcat(tokens{:, 3})];
    file_dts = datetime(cell_dts, 'InputFormat', 'yyyyMMddHHmmss');

    % Now process datetimes of each injection for this mouse
    idx_inj_mouse = find(hash_mouseid == i_mouse);
    tic_inj = tic;
    for i_inj = 1:numel(idx_inj_mouse)
        idx_inj = idx_inj_mouse(i_inj);
        dts_inj = tbl_sub.dts_inj(idx_inj);
        fprintf('%3d/%3d: Inj %s\n', i_inj, numel(idx_inj_mouse), dts_inj);
        % Time range around each injection
        min_dts = dts_inj - hours(1);
        max_dts = dts_inj + hours(max_hours);
        idx_dts_files = find(min_dts <= file_dts & file_dts <= max_dts);
        % Copy appropriate files
        if isempty(idx_dts_files)
            fprintf('No files found!!!\n');
            continue;
        end
        tic_file = tic;
        % Find relevant files 
        for i_file = 1:numel(idx_dts_files)
            source_filename = fullfile(dir_server_sub, filename_server_sub{idx_dts_files(i_file)});
            [file_dir, file_name, file_ext] = fileparts(source_filename);
            file_dlc_csv = dir(sprintf('%sDLC*.csv', fullfile(file_dir, file_name)));
            if 1 == numel(file_dlc_csv)
                temp_tbl_ts = readtable(fullfile(file_dir, [file_name, '.csv']));
                temp_tbl_dlc = DlcLoadCsv(fullfile(file_dir, file_dlc_csv.name));
            else
                fprintf('Found %d files for %s\n', numel(file_dlc_csv), file_name);
            end
            % concatenate tables
            if ~exist('tbl_dlc', 'var')
                tbl_dlc = temp_tbl_dlc;
                tbl_ts = temp_tbl_ts;
            else
                tbl_dlc = [tbl_dlc; temp_tbl_dlc];
                tbl_ts = [tbl_ts; temp_tbl_ts];
            end
            TimeUpdate(i_file, numel(idx_dts_files), 1, tic_file);
            1;
        end
        1;
        % Find center mouse, just average all valid points and carry forward or interpolate when all NaN. 
        % Then calc position in cage
        % Movement/velocity
        % Save summary measures into separate file
        fprintf('%3d/%3d: End Inj %s\n', i_inj, numel(idx_inj_mouse), dts_inj);
        TimeUpdate(i_inj, numel(idx_inj_mouse), 1, tic_inj);
    end
    fprintf('\n%3d/%3d: End Mouse %s\n', i_mouse, max(hash_mouseid), mouseid{i_mouse});
    TimeUpdate(i_mouse, max(hash_mouseid), 1, tic_mouse);
end
fprintf('\n');



