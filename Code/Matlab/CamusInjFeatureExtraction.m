%% Set Parameters for which Sessions to Analyze
name_lightdark = {'Dark', 'Light'};
% name_lightdark = {'Dark'};
% name_lightdark = {'Light'};

name_substance = {'Sal', 'Scop', 'LPS', 'None'};
% name_substance = {'None'};
% name_substance = {'Sal', 'Scop'};

name_mouse = {}; % For all mice leave empty
% name_mouse = {'3488'};

% Time for analysis in units of hours surrounding injections
hour_pre = -0.5;
% hour_post = 1; 
% hour_post = 24;
hour_post = 72; 


%% Go to script/code folder (vs temporarily add to path)
path_script = matlab.desktop.editor.getActiveFilename;
dir_script = fileparts(path_script);
cd(dir_script);
dir_server_parent = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\DataCamus';

%% Based on above parameters, identify injections and video files
[tbl_sub, tbl_inj] = CamusIdentifyInjections(name_substance, name_lightdark, name_mouse);
tbl_sub = sortrows(tbl_sub, {'MouseID', 'Substance'});

%% Begin analysis of merged DLC data by session 
% to extract usable features/data, e.g. velocity over frames/time
t_row = TimeCounter(size(tbl_sub, 1), 1, 'Row');
for i_row = 1:size(tbl_sub, 1)
    % Load relevant dlc merged data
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

    % Find mouse "center", just average all valid points and carry forward or interpolate when all NaN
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

    % Calculate distance of mouse (center? or nose and/or eyes?) to: hopper
    % Threshold is the mouse <x # of pixels from hopper
    % Find Hopper
    p_thresh = 0.9;
    str_part = {'FoodHopperN', 'FoodHopperS'};
    idx_part = find(startsWith(tbl_dlc.Properties.VariableNames, str_part, 'IgnoreCase', true));
    temp_part = tbl_dlc{:, idx_part};
    temp_part = reshape(temp_part, size(temp_part, 1), 3, numel(idx_part)/3);
    mask_invalid = temp_part(:, 3, :) < p_thresh;
    mask_invalid = repmat(mask_invalid, [1 3 1]);
    temp_part(mask_invalid) = NaN;
    temp_x = mean(squeeze(temp_part(:, 1, :)), 2, 'omitnan');
    temp_y = mean(squeeze(temp_part(:, 2, :)), 2, 'omitnan');
    FoodHopper_x = temp_x;
    FoodHopper_y = temp_y;
    
    str_part = {'Nosetip'};
    idx_part = find(startsWith(tbl_dlc.Properties.VariableNames, str_part, 'IgnoreCase', true));
    temp_part = tbl_dlc{:, idx_part};
    temp_part = reshape(temp_part, size(temp_part, 1), 3, numel(idx_part)/3);
    mask_invalid = temp_part(:, 3, :) < p_thresh;
    mask_invalid = repmat(mask_invalid, [1 3 1]);
    temp_part(mask_invalid) = NaN;
    temp_x = mean(squeeze(temp_part(:, 1, :)), 2, 'omitnan');
    temp_y = mean(squeeze(temp_part(:, 2, :)), 2, 'omitnan');
    Nosetip_x = temp_x;
    Nosetip_y = temp_y;
    
    % Shrink Hopper coordinates to 1 point over all time
    FoodHopper_x = mean([FoodHopperN_x, FoodHopperS_x]);
    FoodHopper_y = mean([FoodHopperN_y, FoodHopperS_y]);
    % Calculate feeding based on distance
    dist_head_hopper = ( (MouseHead_x - FoodHopper_x) .^ 2 + (MouseHead_y - FoodHopper_y) .^ 2) .^ 0.5;
    dist_nosetip_hopper_x = Nosetip_x - FoodHopper_x;
    mask_feeding = dist_head_hopper < 65 & dist_nosetip_hopper_x < 10;





    % Calculate distance of mouse to: water spout

    % Nesting: When is nest made?
    % Nesting: is the mouse on/in the nest?
    % Nesting: is the mouse building the nest?


    
    % Rearing: When is mouse rearing: 
    % Head out of frame but lower body still in frame, esp at edge
    % Or head in frame but lower body not: standing up in center

    % Convert to binned values (histogram) over time
    dur_bin = minutes(1);
    dur_edges = hours(0):dur_bin:hours(hour_post);
    tbl_sub.dts_edges{i_row} = tbl_sub.dts_inj(i_row) + dur_edges;
    loc = discretize(tbl_sub.dts_frame{i_row}(2:end), tbl_sub.dts_edges{i_row});
    if numel(unique(loc(~isnan(loc)))) < numel(tbl_sub.dts_edges{i_row})-1
        missing_bins = setdiff(1:numel(tbl_sub.dts_edges{i_row})-1, unique(loc(~isnan(loc))));
        temp_add = numel(missing_bins);
        loc(end + (1:temp_add)) = missing_bins;
        velocity(end + (1:temp_add)) = NaN; 
    end
    tbl_sub.velocity_binned{i_row} = splitapply(@nanmean, velocity, findgroups(loc));

    % Update timer
    t_row = t_row.UpdateStep;
end

% %% Save combined data w/Vel
file_save = sprintf('DbCamusInjPreprocessFeatures-%s.mat', DateTimestamp());
dir_summary = fullfile(dir_server_parent, 'Summary');
tic;
fprintf('Saving as %s in %s...\n', file_save, dir_summary);
save(fullfile(dir_summary, file_save), '-mat', '-v7.3');
fprintf('Done %.1f sec', toc);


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

