%% Identify injection and video data
name_lightdark = {'Light'};
% name_substance = {'Sal'};
name_substance = {''};
name_mouse = {};
[tbl_sub, tbl_inj] = CamusIdentifyInjections(name_substance, name_lightdark, name_mouse);
hour_post = 72; hour_pre = -0.5;
tbl_sub = CamusIdentifyVideos(tbl_sub, hour_post, hour_pre);
[~, idx_sort] = sort(tbl_sub.Substance); % Alphabetical by Substance name
tbl_sub = tbl_sub(idx_sort, :);

%% Select movies
idx_select = [6 12];
dir_name = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\CamusData';
for i_row = 1:size(tbl_sub, 1)
    if numel(tbl_sub.file_inj{i_row})
        for i_select = 1:numel(idx_select)
            fprintf('%s\n', tbl_sub.file_inj{i_row}{idx_select(i_select)}(1:end-4));
        end
    end
end
fprintf('\n');

for i_row = 1:size(tbl_sub, 1)
    if numel(tbl_sub.file_inj{i_row})
        for i_select = 1:numel(idx_select)
            fprintf('  C:\\DLC\\Camus-C-2023-08-30\\videos\\%s.avi:\n', tbl_sub.file_inj{i_row}{idx_select(i_select)}(1:end-4));
            fprintf('    crop: 0, 640, 0, 360\n');
        end
    end
end
fprintf('\n');
