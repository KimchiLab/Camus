%% Load injection data
% name_lightdark = {'Dark'};
name_lightdark = {'Light'};
name_substance = {'Sal', 'Scop', 'LPS'};
% name_substance = {'Sal', 'Scop', 'LPS'};
[tbl_sub, tbl_inj] = CamusIdentifyInjections(name_substance, name_lightdark);
tbl_sub = CamusIdentifyVideos(tbl_sub);

%% Find relevant files for each injection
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

    % Now process datetimes of each injection for this mouse
    idx_inj_mouse = find(hash_mouseid == i_mouse);
    t_inj = TimeCounter(numel(idx_inj_mouse), 1, 'Inj');
    for i_inj = 1:numel(idx_inj_mouse)
        idx_inj = idx_inj_mouse(i_inj);
        fprintf('%3d/%3d: Inj %s\n', i_inj, numel(idx_inj_mouse), tbl_sub.dts_inj(idx_inj));
        % Copy appropriate files
        if isempty(tbl_sub.file_inj{i_inj})
            fprintf('No files found!!!\n');
            continue;
        end
        t_file = TimeCounter(numel(tbl_sub.file_inj{idx_inj}), 1, 'File');
        for i_file = 1:numel(tbl_sub.file_inj{idx_inj})
            target_filename = fullfile(dir_local_sub, tbl_sub.file_inj{idx_inj}{i_file});
            % fprintf('%3d/%3d: File %s \n', i_file, numel(tbl_sub.file_inj{idx_inj}), tbl_sub.file_inj{idx_inj}{i_file});
            if ~exist(target_filename, 'file')
                copyfile(fullfile(tbl_sub.dir_vid{idx_inj}, tbl_sub.file_inj{idx_inj}{i_file}), fullfile(dir_local_sub, tbl_sub.file_inj{idx_inj}{i_file}));
            end
            t_file = t_file.UpdateStep;
        end
        t_inj = t_inj.UpdateStep;
        fprintf('%3d/%3d: End Inj %s\n', i_inj, numel(idx_inj_mouse), tbl_sub.dts_inj(idx_inj));
    end
    t_mouse = t_mouse.UpdateStep;
    fprintf('\n%3d/%3d: End Mouse %s\n', i_mouse, max(hash_mouseid), mouseid{i_mouse});
end
fprintf('\n');

