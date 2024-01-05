%% Identify injection and video data
name_lightdark = 'Dark';
% name_substance = {'Sal', 'Scop', 'LPS'};
name_substance = {'Sal'};
name_mouse = {'3450'};
% name_mouse = {};
[tbl_sub, tbl_inj] = CamusIdentifyInjections(name_substance, name_lightdark, name_mouse);
hour_pre = -0.5;
hour_post = 24; 
% hour_post = 72; 

tbl_sub = CamusIdentifyVideos(tbl_sub, hour_post, hour_pre);
[~, idx_sort] = sort(tbl_sub.Substance); % Alphabetical by Substance name
tbl_sub = tbl_sub(idx_sort, :);

%% Load Camus frame timestamp info from csv
tbl_sub = CamusIdentifyFrameTimestamps(tbl_sub);

%% Load DLC data for each row/injection
dir_server_parent = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\DataCamus';
tic_row = tic;
for i_row = 1:size(tbl_sub, 1)
    dir_server_sub = fullfile(dir_server_parent, tbl_sub.MouseID{i_row});
    cell_file_avi = tbl_sub.file_inj{i_row};
    num_file_avi = numel(cell_file_avi);
    cell_table = cell(num_file_avi, 1);
    fprintf('\n%3d/%3d: Mouse %s (%d files)\n', i_row, size(tbl_sub, 1), tbl_sub.MouseID{i_row}, num_file_avi);
    tic_file = tic;
    for i_file = 1:num_file_avi  % No major speedup with parfor, neither on first loop nor second, and on third cache-ing? dominates
        source_filename = fullfile(dir_server_sub, cell_file_avi{i_file});
        [file_dir, file_name, file_ext] = fileparts(source_filename);
        file_dlc_csv = dir(sprintf('%sDLC*.csv', fullfile(file_dir, file_name)));
        if 1 == numel(file_dlc_csv)
            cell_table{i_file} = DlcLoadCsv(fullfile(file_dir, file_dlc_csv.name));
        else
            fprintf('Found %d files for %s\n', numel(file_dlc_csv), file_name);
        end
        TimeUpdate(i_file, num_file_avi, 1, tic_file);
    end
end

%% Preprocess data fro analysis
%         % concatenate tables
%         if ~exist('tbl_dlc', 'var')
%             tbl_dlc = temp_tbl_dlc;
%         else
%             tbl_dlc = [tbl_dlc; temp_tbl_dlc];
%         end
%     % Clear temp var to free memory
%     clear temp_tbl_ts temp_tbl_dlc;

%     %% How often are points found?
%     idx_p = find(contains(tbl_dlc.Properties.VariableNames, 'likelihood')); % depends on removing
%     p_thresh = 0.9;
%     for i_col = 1:numel(idx_p)
%         fprintf('%.3f %s\n', nanmean(tbl_dlc{:, idx_p(i_col)} > p_thresh), tbl_dlc.Properties.VariableNames{idx_p(i_col)});
%     end
% 
%     %% check/save/remove constant vars
%     
%     %% Find mouse "center", just average all valid points and carry forward or interpolate when all NaN. 
%     str_mouse_center = {'Nosetip', 'EyeR', 'EyeL', 'EaroutsideR', 'EaroutsideL', 'Neck', 'CenterR', 'CenterC', 'CenterL', 'ThighR', 'ThighL', 'TailBase'};
%     idx_mouse_center = find(startsWith(tbl_dlc.Properties.VariableNames, str_mouse_center, 'IgnoreCase', true));
%     temp_mouse_center = tbl_dlc{:, idx_mouse_center};
%     temp_mouse_center = reshape(temp_mouse_center, size(temp_mouse_center, 1), 3, numel(idx_mouse_center)/3);
%     mask_invalid = temp_mouse_center(:, 3, :) < p_thresh;
%     mask_invalid = repmat(mask_invalid, [1 3 1]);
%     temp_mouse_center(mask_invalid) = NaN;
%     MouseCenter_x = mean(squeeze(temp_mouse_center(:, 1, :)), 2, 'omitnan');
%     MouseCenter_y = mean(squeeze(temp_mouse_center(:, 2, :)), 2, 'omitnan');
% %         clf;
% %         plot(MouseCenter_x, MouseCenter_y, '.');
% %         axis equal tight;
% %         set(gca, "YDir", "reverse");
%     
%     %% Movement/velocity
%     distance = (diff(MouseCenter_x).^2 + diff(MouseCenter_y).^2) .^ 0.5;  % in units of pixels
%     velocity = distance ./ seconds(diff(dts));  % in units of pixels / sec
% 
%     %% Calc position in cage
%     bin_step = 20;
%     bin_x = 0:bin_step:640;
%     bin_y = 0:bin_step:360;
%     h = histogram2(tbl_dlc.FoodHopperN_x, tbl_dlc.FoodHopperN_y, bin_x, bin_y, 'DisplayStyle','tile','ShowEmptyBins','on');
%     h = histogram2(tbl_dlc.FoodHopperS_x, tbl_dlc.FoodHopperS_y, bin_x, bin_y, 'DisplayStyle','tile','ShowEmptyBins','on');
%     h = histogram2(tbl_dlc.WaterSpoutTip_x, tbl_dlc.WaterSpoutTip_y, bin_x, bin_y, 'DisplayStyle','tile','ShowEmptyBins','on');
%     h = histogram2(tbl_dlc.WaterSpoutBase_x, tbl_dlc.WaterSpoutBase_y, bin_x, bin_y, 'DisplayStyle','tile','ShowEmptyBins','on');
%     h = histogram2(tbl_dlc.Ventilation_x, tbl_dlc.Ventilation_y, bin_x, bin_y, 'DisplayStyle','tile','ShowEmptyBins','on');
%     h = histogram2(tbl_dlc.CenterC_x, tbl_dlc.CenterC_y, bin_x, bin_y, 'DisplayStyle','tile','ShowEmptyBins','on', 'Normalization', 'probability');
%     h = histogram2(MouseCenter_x, MouseCenter_y, bin_x, bin_y, 'DisplayStyle','tile','ShowEmptyBins','on', 'Normalization', 'probability');
%     set(gca, "YDir", "reverse");
%     axis equal tight
%     colorbar;
%     
%     %% Play "Movie" of frames
% %         for i_frame = 1:size(tbl_dlc, 1)
%     idx_p = find(contains(tbl_dlc.Properties.VariableNames, 'likelihood')); % depends on removing
%     p_thresh = 0.9;
%     clf;
%     width = 640;
%     height = 360;
%     hold on;
%     axis equal;
%     axis([0 width, 0 height]);
%     set(gca, 'YDir', 'reverse');
%     for i_frame = 1:30:size(tbl_dlc, 1)
%         cla; 
%         for i_col = 1:numel(idx_p)
%             if tbl_dlc{i_frame, idx_p(i_col)} > p_thresh
%                 plot(tbl_dlc{i_frame, idx_p(i_col)-2}, tbl_dlc{i_frame, idx_p(i_col)-1}, '.k');
%             end
%         end
%         title(i_frame);
%         pause(0.001);
%     end
% 
%     %% Save summary measures into separate file
% 
%     %% End inj
%     fprintf('%3d/%3d: End Inj %s\n', i_inj, numel(idx_inj_mouse), dts_inj);
%     TimeUpdate(i_inj, numel(idx_inj_mouse), 1, tic_inj);
% end
% fprintf('\n%3d/%3d: End Mouse %s\n', i_mouse, max(hash_mouseid), mouseid{i_mouse});
% TimeUpdate(i_mouse, max(hash_mouseid), 1, tic_mouse);

