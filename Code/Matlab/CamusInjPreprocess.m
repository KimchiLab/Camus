%% Identify injection and video data
name_lightdark = 'Dark';
name_substance = {'Sal', 'Scop', 'LPS'};
% name_substance = {'Sal'};
% name_mouse = {'3498'};
name_mouse = {}; % For all mice leave empty
[tbl_sub, tbl_inj] = CamusIdentifyInjections(name_substance, name_lightdark, name_mouse);
hour_pre = -0.5;
% hour_post = 24;
hour_post = 72; 

tbl_sub = CamusIdentifyVideos(tbl_sub, hour_post, hour_pre);
tbl_sub = sortrows(tbl_sub, {'MouseID', 'Substance'});

%% Load Camus frame timestamp info from csv
tbl_sub = CamusIdentifyFrameTimestamps(tbl_sub);

%% Load DLC data for each row/injection
dir_server_parent = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\DataCamus';
t_row = TimeCounter(size(tbl_sub, 1), 1, 'Row');
for i_row = 1:size(tbl_sub, 1)
    dir_server_sub = fullfile(dir_server_parent, tbl_sub.MouseID{i_row});
    cell_file_avi = tbl_sub.file_inj{i_row};
    num_file_avi = numel(cell_file_avi);
    cell_table = cell(num_file_avi, 1);
    fprintf('\n%3d/%3d: Mouse %s (%d files)\n', i_row, size(tbl_sub, 1), tbl_sub.MouseID{i_row}, num_file_avi);
    t_file = TimeCounter(numel(tbl_sub.file_csv{i_row}), 1, 'File');
    for i_file = 1:num_file_avi  % No major speedup with parfor, neither on first loop nor second, and on third cache-ing? dominates
        source_filename = fullfile(dir_server_sub, cell_file_avi{i_file});
        [file_dir, file_name, file_ext] = fileparts(source_filename);
        file_dlc_csv = dir(sprintf('%sDLC*.csv', fullfile(file_dir, file_name)));
        if 1 == numel(file_dlc_csv)
            cell_table{i_file} = DlcLoadCsv(fullfile(file_dir, file_dlc_csv.name));
            % Keep track of which file each row came from
            num_frame_dlc = size(cell_table{i_file}, 1);
            cell_table{i_file}.File = repmat(i_file, num_frame_dlc, 1);
            cell_table{i_file} = cell_table{i_file}(:, ['File', cell_table{i_file}.Properties.VariableNames(~strcmp(cell_table{i_file}.Properties.VariableNames, 'File'))]);
            % Resolve any mismatches here
            mask_frame_file_csv = tbl_sub.idx_vid_for_frame{i_row} == i_file;
            num_frame_csv = sum(mask_frame_file_csv);
            if num_frame_csv ~= num_frame_dlc
                fprintf('!!! Frame Mismatch: %s (Row %d, File %d): %d Camus, %d DLC\n', tbl_sub.file_inj{i_row}{i_file}, i_row, i_file, num_frame_csv, num_frame_dlc);
                % Resolve by dropping extra timestamps?
                % DLC sometimes can not read some movie files -> recoding files helps -> but still misses some frames?
                % If could figure out which ones, then drop just them
                % Otherwise would have to do so with some uncertainty
                if num_frame_csv > num_frame_dlc
                    num_diff = abs(num_frame_csv - num_frame_dlc);
                    fprintf('DLC missed frames. Reanalyze with DLC, perhaps after recoding movie file, but removing frames for now\n');
                    idx_frame_file = find(mask_frame_file_csv);
                    idx_remove = round(linspace(1, num_frame_csv, num_diff+1));
                    idx_remove = idx_remove(2:end);
                    col_adjust = {'dts_frame', 'idx_frame_in_vid', 'idx_vid_for_frame'};
                    for i_adjust = 1:numel(col_adjust)
                        tbl_sub.(col_adjust{i_adjust}){i_row}(idx_frame_file(idx_remove)) = [];
                    end
                else
                    num_diff = abs(num_frame_csv - num_frame_dlc);
                    fprintf('DLC has extra frames?! Removing extra frames for now\n');
                    idx_remove = round(linspace(1, num_frame_dlc, num_diff+1));
                    idx_remove = idx_remove(2:end);
                    cell_table{i_file}(idx_remove, :) = [];
                end
            end
        else
            fprintf('Found %d files for %s\n', numel(file_dlc_csv), file_name);
        end
        t_file = t_file.UpdateStep;
    end
    % tbl_dlc = vertcat(cell_table{:}); % Out of memory with 64GB at file 36/92. Max would be 128 on current analysis machine: 4 x DDR DIMM sockets supporting up to 128 GB (32 GB single DIMM capacity) of system memory 
    % Need to save individual sessions locally, process one by one elsewhere
    tbl_dlc = vertcat(cell_table{:});
    clear cell_table;
    if numel(tbl_dlc)
        str_substance = tbl_sub.Substance{i_row};
        str_substance = matlab.lang.makeValidName(str_substance); % remove invalid char
        % str_substance(str_substance == '_') = '-';
        file_save = sprintf('CamusDlcMerge-%s-%s-%s.mat', tbl_sub.MouseID{i_row}, str_substance, datetime(tbl_sub.DateInj(i_row), 'Format', 'yyyyMMdd'));
        dir_save = fullfile(dir_server_parent, 'Summary');
        fprintf('Saving as %s in %s...\n', file_save, dir_save);
        tbl_file = tbl_sub(i_row, :);
        save(fullfile(dir_save, file_save), 'tbl_file', 'hour_pre', 'hour_post', 'tbl_dlc', '-mat', '-v7.3');
        clear tbl_dlc tbl_file;
    end
    t_row = t_row.UpdateStep;
end

% Save combined data
file_save = sprintf('DbCamusInjPreprocess-%s.mat', DateTimestamp());
dir_summary = fullfile(dir_server_parent, 'Summary');
tic;
fprintf('Saving as %s in %s ...\n', file_save, dir_summary);
save(fullfile(dir_summary, file_save), '-mat', '-v7.3');
fprintf('Done %.1f sec', toc);


%% Begin analysis of merged DLC data by session
t_row = TimeCounter(size(tbl_sub, 1), 1, 'Row');
for i_row = 1:size(tbl_sub, 1)
    % Load relevant dlc summary data
    dir_summary = fullfile(dir_server_parent, 'Summary');
    str_substance = tbl_sub.Substance{i_row};
    str_substance = matlab.lang.makeValidName(str_substance); % remove invalid char
    file_dlc = sprintf('CamusDlcMerge-%s-%s-%s.mat', tbl_sub.MouseID{i_row}, str_substance, datetime(tbl_sub.DateInj(i_row), 'Format', 'yyyyMMdd'));
    fullfile_dlc = fullfile(dir_summary, file_dlc);
    if exist(fullfile_dlc, 'file')
        load(fullfile_dlc, 'tbl_dlc');
    else
        continue;
    end
    if isempty(tbl_dlc)
        fprintf('No dlc data in %s\n', file_dlc);
        continue;
    end

    % % How often are points found?
    % idx_p = find(contains(tbl_dlc.Properties.VariableNames, 'likelihood')); % depends on removing
    % p_thresh = 0.9;
    % for i_col = 1:numel(idx_p)
    %     fprintf('%.3f %s\n', mean(tbl_dlc{:, idx_p(i_col)} > p_thresh, 'omitmissing'), tbl_dlc.Properties.VariableNames{idx_p(i_col)});
    % end
    % fprintf('\n');

    % check/save/remove constant vars

    % Find mouse "center", just average all valid points and carry forward or interpolate when all NaN. 
    p_thresh = 0.9;
    str_mouse_center = {'Nosetip', 'EyeR', 'EyeL', 'EaroutsideR', 'EaroutsideL', 'Neck', 'CenterR', 'CenterC', 'CenterL', 'ThighR', 'ThighL', 'TailBase'};
    idx_mouse_center = find(startsWith(tbl_dlc.Properties.VariableNames, str_mouse_center, 'IgnoreCase', true));
    temp_mouse_center = tbl_dlc{:, idx_mouse_center};
    temp_mouse_center = reshape(temp_mouse_center, size(temp_mouse_center, 1), 3, numel(idx_mouse_center)/3);
    mask_invalid = temp_mouse_center(:, 3, :) < p_thresh;
    mask_invalid = repmat(mask_invalid, [1 3 1]);
    temp_mouse_center(mask_invalid) = NaN;
    MouseCenter_x = mean(squeeze(temp_mouse_center(:, 1, :)), 2, 'omitnan');
    MouseCenter_y = mean(squeeze(temp_mouse_center(:, 2, :)), 2, 'omitnan');

    % % Plot mouse position using dots
    % clf;
    % h_plot = plot(MouseCenter_x, MouseCenter_y, '.');
    % set(h_plot, 'MarkerSize', 1);
    % axis equal tight;
    % set(gca, "YDir", "reverse");

    % % Plot position in cage using histogram
    % bin_step = 20;
    % bin_x = 0:bin_step:640;
    % bin_y = 0:bin_step:360;
    % % h = histogram2(tbl_dlc.FoodHopperN_x, tbl_dlc.FoodHopperN_y, bin_x, bin_y, 'DisplayStyle','tile','ShowEmptyBins','on');
    % % h = histogram2(tbl_dlc.FoodHopperS_x, tbl_dlc.FoodHopperS_y, bin_x, bin_y, 'DisplayStyle','tile','ShowEmptyBins','on');
    % % h = histogram2(tbl_dlc.WaterSpoutTip_x, tbl_dlc.WaterSpoutTip_y, bin_x, bin_y, 'DisplayStyle','tile','ShowEmptyBins','on');
    % % h = histogram2(tbl_dlc.WaterSpoutBase_x, tbl_dlc.WaterSpoutBase_y, bin_x, bin_y, 'DisplayStyle','tile','ShowEmptyBins','on');
    % % h = histogram2(tbl_dlc.Ventilation_x, tbl_dlc.Ventilation_y, bin_x, bin_y, 'DisplayStyle','tile','ShowEmptyBins','on');
    % % h = histogram2(tbl_dlc.CenterC_x, tbl_dlc.CenterC_y, bin_x, bin_y, 'DisplayStyle','tile','ShowEmptyBins','on', 'Normalization', 'probability');
    % h = histogram2(MouseCenter_x, MouseCenter_y, bin_x, bin_y, 'DisplayStyle','tile','ShowEmptyBins','on', 'Normalization', 'probability');
    % clim([0 0.01]);
    % set(gca, "YDir", "reverse");
    % axis equal tight
    % colorbar;

    % Movement/velocity
    distance = (diff(MouseCenter_x).^2 + diff(MouseCenter_y).^2) .^ 0.5;  % in units of pixels
    velocity = distance ./ seconds(diff(tbl_sub.dts_frame{i_row}));  % in units of pixels / sec

    % % Plot velocity over time
    % plot(tbl_sub.dts_frame{i_row}(2:end), velocity);
    % axis tight;
    % % Plot dark gray underneath where night
    % hours_lightsoff = [9 21];
    % mask_lightsoff = [0; hours_lightsoff(1) <= hour(tbl_sub.dts_frame{i_row}(:)) & hour(tbl_sub.dts_frame{i_row}(:)) < hours_lightsoff(2)];
    % dt_on = tbl_sub.dts_frame{i_row}(diff(mask_lightsoff) == 1);
    % dt_off = tbl_sub.dts_frame{i_row}(diff(mask_lightsoff) == -1);
    % if numel(dt_off) < numel(dt_on)
    %     dt_off(end+1) = tbl_sub.dts_frame{i_row}(end);
    % end
    % % datenum_on = datenum(dt_on);
    % % datenum_off = datenum(dt_off);
    % for i_patch = 1:numel(dt_on)
    %     y_lim = ylim(gca);
    %     % h_patch = patch(gca, [repmat(datenum_on(i_patch), 1, 2), repmat(datenum_off(i_patch), 1, 2)], [y_lim(1), repmat(y_lim(2), 1, 2), y_lim(1)], repmat(0.5, 1, 3));
    %     h_patch = patch(gca, [repmat(dt_on(i_patch), 1, 2), repmat(dt_off(i_patch), 1, 2)], [y_lim(1), repmat(y_lim(2), 1, 2), y_lim(1)], repmat(0.5, 1, 3));
    %     set(h_patch, 'EdgeColor', 'none');
    %     h_patch.FaceAlpha = 0.3;
    % end

    % Convert to histogram over time
    dur_bin = minutes(10);
    dur_edges = hours(0):dur_bin:hours(hour_post);
    tbl_sub.dts_edges{i_row} = tbl_sub.dts_inj(i_row) + dur_edges;
    loc = discretize(tbl_sub.dts_frame{i_row}(2:end), tbl_sub.dts_edges{i_row});
    if max(loc) < numel(tbl_sub.dts_edges{i_row})-1
        temp_add = numel(max(loc)+1:numel(tbl_sub.dts_edges{i_row})-1);
        loc(end + (1:temp_add)) = max(loc)+1:numel(tbl_sub.dts_edges{i_row})-1;
        velocity(end + (1:temp_add)) = NaN; 
    end
    tbl_sub.velocity_binned{i_row} = splitapply(@nanmean, velocity, findgroups(loc));
    t_row = t_row.UpdateStep;
end

% Save combined data w/Vel
file_save = sprintf('DbCamusInjPreprocessVel-%s.mat', DateTimestamp());
dir_summary = fullfile(dir_server_parent, 'Summary');
tic;
fprintf('Saving as %s in %s...\n', file_save, dir_summary);
save(fullfile(dir_summary, file_save), '-mat', '-v7.3');
fprintf('Done %.1f sec', toc);


%% Plot subsets of velocity data
% For 1 WT mouse: Plot Saline vs. Scopolamine
% For 1 WT mouse: Plot LPS EColi vs. LPS Salmonella
% For saline: Plot WT: M vs F mice
% For saline: Plot M: WT vs 5xFAD mice
% For saline: Plot F: WT vs 5xFAD mice

% name_lightdark = 'Dark';
% name_substance = {'Sal', 'Scop', 'LPS'};
% name_substance = {'Sal'};
% name_mouse = {'3498'};
% name_mouse = {}; % For all mice leave empty

mask = true(size(tbl_sub, 1), 1);
mask_mouse = strcmpi(tbl_sub.MouseID, '3450');
mask = mask & mask_mouse;
idx_mask = find(mask);

clf;
hold on;
clear h_plot;
for i_mask = 1:numel(idx_mask)
    i_row = idx_mask(i_mask);
    h_plot(i_mask) = plot(tbl_sub.dts_edges{i_row}(1:end-1) - tbl_sub.dts_inj(i_row), tbl_sub.velocity_binned{i_row});
    axis tight;
end


%%

    % Plot dark gray underneath where night
    hours_lightsoff = [9 21];
    mask_lightsoff = [0; hours_lightsoff(1) <= hour(dts_edges(:)) & hour(dts_edges(:)) < hours_lightsoff(2)];
    dt_on = dts_edges(diff(mask_lightsoff) == 1) - tbl_sub.dts_inj(i_row);
    dt_off = dts_edges(diff(mask_lightsoff) == -1) - tbl_sub.dts_inj(i_row);
    if numel(dt_off) < numel(dt_on)
        dt_off(end+1) = dts_edges(end) - tbl_sub.dts_inj(i_row);
    end
    % datenum_on = datenum(dt_on);
    % datenum_off = datenum(dt_off);
    for i_patch = 1:numel(dt_on)
        y_lim = ylim(gca);
        % h_patch = patch(gca, [repmat(datenum_on(i_patch), 1, 2), repmat(datenum_off(i_patch), 1, 2)], [y_lim(1), repmat(y_lim(2), 1, 2), y_lim(1)], repmat(0.5, 1, 3));
        h_patch = patch(gca, [repmat(dt_on(i_patch), 1, 2), repmat(dt_off(i_patch), 1, 2)], [y_lim(1), repmat(y_lim(2), 1, 2), y_lim(1)], repmat(0.5, 1, 3));
        set(h_patch, 'EdgeColor', 'none');
        h_patch.FaceAlpha = 0.1;
    end

    % %% Play "Movie" of frames
    % idx_p = find(contains(tbl_dlc.Properties.VariableNames, 'likelihood')); % depends on removing
    % p_thresh = 0.9;
    % clf;
    % width = 640;
    % height = 360;
    % hold on;
    % axis equal;
    % axis([0 width, 0 height]);
    % set(gca, 'YDir', 'reverse');
    % for i_frame = 1:30:size(tbl_dlc, 1)
    %     cla; 
    %     for i_col = 1:numel(idx_p)
    %         if tbl_dlc{i_frame, idx_p(i_col)} > p_thresh
    %             plot(tbl_dlc{i_frame, idx_p(i_col)-2}, tbl_dlc{i_frame, idx_p(i_col)-1}, '.k');
    %         end
    %     end
    %     title(i_frame);
    %     pause(0.001);
    % end

    % Save summary measures into separate file

%     %% End inj
%     fprintf('%3d/%3d: End Inj %s\n', i_inj, numel(idx_inj_mouse), dts_inj);
%     TimeUpdate(i_inj, numel(idx_inj_mouse), 1, tic_inj);
% end
% fprintf('\n%3d/%3d: End Mouse %s\n', i_mouse, max(hash_mouseid), mouseid{i_mouse});
% TimeUpdate(i_mouse, max(hash_mouseid), 1, tic_mouse);

% Format plot
colors = {ColorPicker('darkblue'); ColorPicker('blue'); ColorPicker('medgray'); ColorPicker('red')};
for i_plot = 1:numel(h_plot)
    h_plot(i_plot).Color = colors{i_plot};
end
set(h_plot, 'LineWidth', 1.5);
legend(h_plot, tbl_sub.Substance, 'Location', 'Northwest', 'Box', 'off');
str_title = sprintf('%s Injections', tbl_sub.MouseID{i_row});
if dur_bin < minutes(1)
    str_title = sprintf('%s (%d sec bins)', tbl_sub.MouseID{i_row}, seconds(dur_bin));
elseif dur_bin < hours(1)
    str_title = sprintf('%s (%d min bins)', tbl_sub.MouseID{i_row}, minutes(dur_bin));
else
    str_title = sprintf('%s (%d hr bins)', tbl_sub.MouseID{i_row}, hours(dur_bin));
end
title(str_title);
xlabel('Time since injection (h:mm)')
ax=gca;
ax.XAxis.TickLabelFormat = 'hh:mm';
ylabel('Velocity (pixels/sec)');
