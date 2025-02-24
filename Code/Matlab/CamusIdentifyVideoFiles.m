function [tbl_sub] = CamusIdentifyVideoFiles(tbl_sub, hour_post, hour_pre, dir_server_parent, dir_spreadsheet)

if ~exist('hour_post', 'var')
    hour_post = 72;
end
if ~exist('hour_pre', 'var')
    hour_pre = -0.5;
end
if ~exist('dir_server_parent', 'var')
    camus_dir = CamusDir();
    dir_server_parent = camus_dir.data_parent;
end
if ~exist('dir_spreadsheet', 'var')
    camus_dir = CamusDir();
    dir_spreadsheet = camus_dir.spreadsheet;
end


%% Load session data
if ~exist('tbl_sub', 'var')
    name_lightdark = 'Dark';
    name_substance = {'Sal', 'Scop', 'LPS'};
    % name_substance = {'Sal', 'Scop', 'LPS'};
    tbl_sub = CamusIdentifyInjections(dir_spreadsheet, name_substance, name_lightdark);
end

%% Find relevant files for each session
% Do by mouse to save some of the processing
[mouseid, ~, hash_mouseid] = unique(tbl_sub.MouseID);
for i_mouse = 1:max(hash_mouseid)
% for i_mouse = 1
    % Get files in server sub folder
    dir_server_sub = fullfile(dir_server_parent, mouseid{i_mouse});
    temp_file_server_sub = dir(fullfile(dir_server_sub, '*.avi'));
    filename_server_avi = {temp_file_server_sub.name}';
%     temp_file_server_sub = dir(fullfile(dir_server_sub, '*.csv'));
%     filename_server_csv = {temp_file_server_sub.name}';
%     filename_server_csv = filename_server_csv(~contains(filename_server_csv, 'DLC', 'IgnoreCase', true));

    % Get datetimes for each file
    tokens = regexpi(filename_server_avi, '^([A-Za-z\d]{1,6})_(\d{8})-(\d{6})_Cam(\d{1,3})', 'tokens');
    if isempty(tokens)
        fprintf('No video files found for ID %s!!!\n', mouseid{i_mouse});
        idx_session_mouse = find(hash_mouseid == i_mouse);
        for i_session = 1:numel(idx_session_mouse)
            idx_session = idx_session_mouse(i_session);
            tbl_sub.file_session{idx_session} = {};
            tbl_sub.file_csv{idx_session} = {};
            tbl_sub.dir_vid{idx_session} = {};
        end
        continue;
    end
    tokens = vertcat(tokens{:});
    tokens = vertcat(tokens{:});
    cell_id = tokens(:, 1);
    idx_cam = str2double(tokens(:, 4));
    cell_dts = [vertcat(tokens{:, 2}), vertcat(tokens{:, 3})];
    file_dts = datetime(cell_dts, 'InputFormat', 'yyyyMMddHHmmss');
    
    % Now process datetimes of each session for this mouse
    idx_session_mouse = find(hash_mouseid == i_mouse);
    for i_session = 1:numel(idx_session_mouse)
        idx_session = idx_session_mouse(i_session);
        dts_session = tbl_sub.dts_session(idx_session);
        % Time range around each session
        min_dts = dts_session + hours(hour_pre);
        max_dts = dts_session + hours(hour_post);
        mask_dts_files = min_dts <= file_dts & file_dts <= max_dts;
        mask_id = strcmpi(cell_id, tbl_sub.MouseID(idx_session));
        mask_cam = idx_cam == tbl_sub.Cage(idx_session);
        mask = mask_dts_files & mask_id & mask_cam;
        % Save appropriate file data
        tbl_sub.file_session{idx_session} = filename_server_avi(mask);
        tbl_sub.file_csv{idx_session} = strrep(tbl_sub.file_session{idx_session}, 'avi', 'csv');
        tbl_sub.dir_vid{idx_session} = dir_server_sub;
    end
end
