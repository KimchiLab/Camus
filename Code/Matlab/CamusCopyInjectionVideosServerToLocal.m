%% Load session data
% name_lightdark = {'Dark'};
% name_lightdark = {'Light'};
% name_substance = {'Sal', 'Scop', 'LPS'};
% name_substance = {'Sal', 'Scop', 'LPS'};
name_lightdark = {'Dark'};
name_substance = {};
name_mouse = {'3450', '3454'};
camus_dir = CamusDir();
dir_spreadsheet = camus_dir.spreadsheet;
[tbl_sub, tbl_session] = CamusIdentifyInjections(dir_spreadsheet, name_substance, name_lightdark, name_mouse);
tbl_sub = CamusIdentifyVideos(tbl_sub);

%% Find relevant files for each session
drive_save = 'C:';
% drive_save = 'D:';
dir_local_parent = fullfile(drive_save, '\DLC\VideosToProcess');

% Do by mouse to save some of the processing
[mouseid, ~, hash_mouseid] = unique(tbl_sub.MouseID);
t_mouse = TimeCounter(max(hash_mouseid), 1, 'Mouse');
for i_mouse = 1:max(hash_mouseid)
% for i_mouse = 1
    fprintf('\n%3d/%3d: Mouse %s\n', i_mouse, max(hash_mouseid), mouseid{i_mouse});
    % Create local subfolder if it does not exist
    dir_local_sub = fullfile(dir_local_parent, mouseid{i_mouse});
    if ~exist(dir_local_sub, 'dir')
        mkdir(dir_local_sub);
    end

    % Now process datetimes of each session for this mouse
    idx_session_mouse = find(hash_mouseid == i_mouse);
    t_session = TimeCounter(numel(idx_session_mouse), 1, 'Inj');
    for i_session = 1:numel(idx_session_mouse)
        idx_session = idx_session_mouse(i_session);
        fprintf('%3d/%3d: Inj %s\n', i_session, numel(idx_session_mouse), tbl_sub.dts_session(idx_session));
        % Copy appropriate files
        if isempty(tbl_sub.file_session{i_session})
            fprintf('No files found!!!\n');
            continue;
        end
        t_file = TimeCounter(numel(tbl_sub.file_session{idx_session}), 1, 'File');
        for i_file = 1:numel(tbl_sub.file_session{idx_session})
            target_filename = fullfile(dir_local_sub, tbl_sub.file_session{idx_session}{i_file});
            % fprintf('%3d/%3d: File %s \n', i_file, numel(tbl_sub.file_session{idx_session}), tbl_sub.file_session{idx_session}{i_file});
            if ~exist(target_filename, 'file')
                copyfile(fullfile(tbl_sub.dir_vid{idx_session}, tbl_sub.file_session{idx_session}{i_file}), fullfile(dir_local_sub, tbl_sub.file_session{idx_session}{i_file}));
            end
            t_file = t_file.UpdateStep;
        end
        t_session = t_session.UpdateStep;
    end
    t_mouse = t_mouse.UpdateStep;
end
fprintf('\n');

