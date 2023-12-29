%% Load injection data
dir_colony = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects';  % Only backups of the colony file live here
file_colony = 'MouseColony.xlsx';
inj_opts = detectImportOptions(fullfile(dir_colony, file_colony), 'Sheet', 'Injections');
inj_opts.VariableTypes{strcmpi(inj_opts.VariableNames, 'MouseID')} = 'char';
% opts.VariableTypes{strcmpi(opts.VariableNames, 'Time')} = 'datetime';  % Not sure why this doesn't work
tbl_inj = readtable(fullfile(dir_colony, file_colony), inj_opts, 'Sheet', 'Injections');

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

%% Preprocess relevant files for each injection
dir_server_parent = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\DataCamus';
max_hours = 72;
% Import option for datetimestamp csv files: 2 column file, only need 2nd
dts_opts = delimitedTextImportOptions;
dts_opts.VariableNames = {'Index', 'Timestamp'};
dts_opts.VariableTypes = {'double', 'datetime'};
dts_opts.SelectedVariableNames = {'Timestamp'}; % Don't import first column
dts_opts = setvaropts(dts_opts, 2, 'InputFormat', 'yyyyMMdd-HHmmss.SSSSSS');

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

    % Get datetimes for each file to align with inj times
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
%             continue;
        end
        tic_file = tic;
        % Find relevant files 
%         for i_file = 1:numel(idx_dts_files)
        for i_file = 1:2
            source_filename = fullfile(dir_server_sub, filename_server_sub{idx_dts_files(i_file)});
            [file_dir, file_name, file_ext] = fileparts(source_filename);
            file_dlc_csv = dir(sprintf('%sDLC*.csv', fullfile(file_dir, file_name)));
            if 1 == numel(file_dlc_csv)
                temp_tbl_dlc = DlcLoadCsv(fullfile(file_dir, file_dlc_csv.name));
                file_ts_csv = fullfile(file_dir, [file_name, '.csv']);
                temp_tbl_ts = readtable(file_ts_csv, dts_opts);
            else
                fprintf('Found %d files for %s\n', numel(file_dlc_csv), file_name);
            end
            % concatenate tables
            if ~exist('tbl_dlc', 'var')
                tbl_dlc = temp_tbl_dlc;
                dts = temp_tbl_ts.Timestamp;
            else
                tbl_dlc = [tbl_dlc; temp_tbl_dlc];
                dts = [dts; temp_tbl_ts.Timestamp];
            end
            TimeUpdate(i_file, numel(idx_dts_files), 1, tic_file);
        end
        % Clear temp var to free memory
        clear temp_tbl_ts temp_tbl_dlc;

        %% How often are points found?
        idx_p = find(contains(tbl_dlc.Properties.VariableNames, 'likelihood')); % depends on removing
        p_thresh = 0.9;
        for i_col = 1:numel(idx_p)
            fprintf('%.3f %s\n', nanmean(tbl_dlc{:, idx_p(i_col)} > p_thresh), tbl_dlc.Properties.VariableNames{idx_p(i_col)});
        end

        %% check/save/remove constant vars
        
        %% Find mouse "center", just average all valid points and carry forward or interpolate when all NaN. 
        str_mouse_center = {'Nosetip', 'EyeR', 'EyeL', 'EaroutsideR', 'EaroutsideL', 'Neck', 'CenterR', 'CenterC', 'CenterL', 'ThighR', 'ThighL', 'TailBase'};
        idx_mouse_center = find(startsWith(tbl_dlc.Properties.VariableNames, str_mouse_center, 'IgnoreCase', true));
        temp_mouse_center = tbl_dlc{:, idx_mouse_center};
        temp_mouse_center = reshape(temp_mouse_center, size(temp_mouse_center, 1), 3, numel(idx_mouse_center)/3);
        mask_invalid = temp_mouse_center(:, 3, :) < p_thresh;
        mask_invalid = repmat(mask_invalid, [1 3 1]);
        temp_mouse_center(mask_invalid) = NaN;
        MouseCenter_x = mean(squeeze(temp_mouse_center(:, 1, :)), 2, 'omitnan');
        MouseCenter_y = mean(squeeze(temp_mouse_center(:, 2, :)), 2, 'omitnan');
%         clf;
%         plot(MouseCenter_x, MouseCenter_y, '.');
%         axis equal tight;
%         set(gca, "YDir", "reverse");
        
        %% Movement/velocity
        distance = (diff(MouseCenter_x).^2 + diff(MouseCenter_y).^2) .^ 0.5;  % in units of pixels
        velocity = distance ./ seconds(diff(dts));  % in units of pixels / sec

        %% Calc position in cage
        bin_step = 20;
        bin_x = 0:bin_step:640;
        bin_y = 0:bin_step:360;
        h = histogram2(tbl_dlc.FoodHopperN_x, tbl_dlc.FoodHopperN_y, bin_x, bin_y, 'DisplayStyle','tile','ShowEmptyBins','on');
        h = histogram2(tbl_dlc.FoodHopperS_x, tbl_dlc.FoodHopperS_y, bin_x, bin_y, 'DisplayStyle','tile','ShowEmptyBins','on');
        h = histogram2(tbl_dlc.WaterSpoutTip_x, tbl_dlc.WaterSpoutTip_y, bin_x, bin_y, 'DisplayStyle','tile','ShowEmptyBins','on');
        h = histogram2(tbl_dlc.WaterSpoutBase_x, tbl_dlc.WaterSpoutBase_y, bin_x, bin_y, 'DisplayStyle','tile','ShowEmptyBins','on');
        h = histogram2(tbl_dlc.Ventilation_x, tbl_dlc.Ventilation_y, bin_x, bin_y, 'DisplayStyle','tile','ShowEmptyBins','on');
        h = histogram2(tbl_dlc.CenterC_x, tbl_dlc.CenterC_y, bin_x, bin_y, 'DisplayStyle','tile','ShowEmptyBins','on', 'Normalization', 'probability');
        h = histogram2(MouseCenter_x, MouseCenter_y, bin_x, bin_y, 'DisplayStyle','tile','ShowEmptyBins','on', 'Normalization', 'probability');
        set(gca, "YDir", "reverse");
        axis equal tight
        colorbar;
        
        %% Play "Movie" of frames
%         for i_frame = 1:size(tbl_dlc, 1)
        idx_p = find(contains(tbl_dlc.Properties.VariableNames, 'likelihood')); % depends on removing
        p_thresh = 0.9;
        clf;
        width = 640;
        height = 360;
        hold on;
        axis equal;
        axis([0 width, 0 height]);
        set(gca, 'YDir', 'reverse');
        for i_frame = 1:30:size(tbl_dlc, 1)
            cla; 
            for i_col = 1:numel(idx_p)
                if tbl_dlc{i_frame, idx_p(i_col)} > p_thresh
                    plot(tbl_dlc{i_frame, idx_p(i_col)-2}, tbl_dlc{i_frame, idx_p(i_col)-1}, '.k');
                end
            end
            title(i_frame);
            pause(0.001);
        end

        %% Save summary measures into separate file

        %% End inj
        fprintf('%3d/%3d: End Inj %s\n', i_inj, numel(idx_inj_mouse), dts_inj);
        TimeUpdate(i_inj, numel(idx_inj_mouse), 1, tic_inj);
    end
    fprintf('\n%3d/%3d: End Mouse %s\n', i_mouse, max(hash_mouseid), mouseid{i_mouse});
    TimeUpdate(i_mouse, max(hash_mouseid), 1, tic_mouse);
end
fprintf('\n');



