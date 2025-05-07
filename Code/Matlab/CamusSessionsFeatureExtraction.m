function [tbl_file, tbl_feature] = CamusSessionsFeatureExtraction(camus_dir, tbl_sub, hour_limit, flag_load_prior)

% !!! Keep updated list of current features here. 
% If they are not found in the  previous feature file, the features will need to be (re)calculated
current_features = {'dts_frame', 'MouseCenter_x', 'MouseCenter_y', 'Velocity', ...
    'Rearing', 'Feeding', 'Drinking', ...
    'NestletPresent', 'NestletLikelihood', 'NestletPresentMasked', ...
    'Nestlet_x', 'Nestlet_y', 'NestletVelocity', 'NestletVelocityMasked', 'TouchNestlet', 'TouchNestletMasked', ...
    'NestPresent', 'NestPresentNumPoint', 'NestLikelihood', 'TouchNest', ...
    'DistHeadToNestlet', 'DistHeadToNestletMasked', 'DistHeadToNest', 'DistBodyToNest', ...
    };
    % Commented out since these features are not used or validated yet
    % 'NestPresent', 'NestPresentNumPoint', 'NestLikelihood', 'NestVelocity', 'TouchNest', ...
    % 'NestCircle_x', 'NestCircle_y', 'NestCircleDiam', 'NestCircleArea', ...
    % 'NestEllipseMaxDiam', 'NestEllipseArea', ...
    % 'Thigmotaxis'};
flag_load_prev = true; % Set this to false when features are edited, even/esp if feature names don't change

% Default empty table return arguments
tbl_file = table;
tbl_feature = table;

% If called with no input arguments, then just return the current_features
if nargin == 0
    tbl_feature = array2table(zeros(0,numel(current_features)), 'VariableNames', current_features);
    return;
end

%%% Need to limit to only requesting 1 file at a time?
if size(tbl_sub, 1) ~= 1
    fprintf('!!! Error: %s currently only supports 1 Camus merge session at a time\n', mfilename);
    return;
end

for i_row = 1:size(tbl_sub, 1)
    str_substance = tbl_sub.Substance{i_row};
    str_substance = matlab.lang.makeValidName(str_substance); % remove invalid char
    file_merge_feature = sprintf('CamusMergeFeature-%s-%s-%s-From%d-To%d.mat', tbl_sub.MouseID{i_row}, str_substance, datetime(tbl_sub.DateSession(i_row), 'Format', 'yyyyMMdd'), hour_limit(1), hour_limit(2));
    if flag_load_prior 
        % Check if feature file already exists
        fullfile_dlc = fullfile(camus_dir.summary, file_merge_feature);
        if flag_load_prev && exist(fullfile_dlc, 'file')
            try
                load(fullfile_dlc, 'tbl_file', 'tbl_feature');
                if ~exist('tbl_file', 'var') || isempty(tbl_file) || ~exist('tbl_feature', 'var') || isempty(tbl_feature)
                    fprintf('No feature data in %s\n', file_merge_feature);
                    % %%% Check that all current features are present
                elseif any(0 == ismember(current_features, tbl_feature.Properties.VariableNames))
                    fprintf('Not all features present in %s, recalculating\n', file_merge_feature);
                else
                    return;
                end
            catch
                fprintf('Could not load %s, possibly due to incomplete save, reprocessing\n', fullfile_dlc);
            end
        end
    end
    
    % Get relevant dlc merged data: if not present will be created internally
    [tbl_file, tbl_dlc] = CamusSessionsPreprocessDlc(camus_dir, tbl_sub(i_row, :), hour_limit, flag_load_prior);
    if isempty(tbl_dlc)
        fprintf('!!! Error: Dlc data missing prior to merge/save %s\n', file_merge_feature);
        return;
    end
    
    % % How often are points found?
    % idx_p = find(contains(tbl_dlc.Properties.VariableNames, 'likelihood')); % depends on removing
    % p_thresh = 0.9;
    % for i_col = 1:numel(idx_p)
    %     fprintf('%.3f %s\n', mean(tbl_dlc{:, idx_p(i_col)} > p_thresh, 'omitmissing'), tbl_dlc.Properties.VariableNames{idx_p(i_col)});
    % end
    % fprintf('\n');
    
    % check/save/remove constant vars
    tbl_feature.dts_frame = tbl_file.dts_frame{:};
    
    % Find mouse "center", just average all valid points and carry forward or interpolate when all NaN
    p_thresh = 0.9;
    str_part = {'Nosetip', 'EyeR', 'EyeL', 'EaroutsideR', 'EaroutsideL', 'Neck', 'CenterR', 'CenterC', 'CenterL', 'ThighR', 'ThighL', 'TailBase'};
    % %%% Temp debugging
    % try
        [tbl_feature.MouseCenter_x, tbl_feature.MouseCenter_y] = DlcJointPoint(tbl_dlc, str_part, p_thresh);
    % catch
    %     fprintf('!!! Error: DlcJointPoint for %s\n', file_merge_feature);
    % end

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
    distance = (diff(tbl_feature.MouseCenter_x).^2 + diff(tbl_feature.MouseCenter_y).^2) .^ 0.5;  % in units of pixels
    diff_ts_frame = seconds(diff(tbl_feature.dts_frame));
    idx_zero_diff = find(diff_ts_frame == 0);
    if numel(idx_zero_diff)
        fprintf('Duration between subsequent frames was 0 for %d frames, averaged out around surrounding frames\n', numel(idx_zero_diff))
    end
    for i_zero = 1:numel(idx_zero_diff)
        if idx_zero_diff(i_zero) == 1
            idx_split = idx_zero_diff(i_zero) + 1;
        elseif idx_zero_diff(i_zero) == numel(diff_ts_frame)
            idx_split = idx_zero_diff(i_zero) - 1;
        elseif diff_ts_frame(idx_zero_diff(i_zero) - 1) > diff_ts_frame(idx_zero_diff(i_zero) + 1)
            idx_split = idx_zero_diff(i_zero) - 1;
        elseif diff_ts_frame(idx_zero_diff(i_zero) - 1) < diff_ts_frame(idx_zero_diff(i_zero) + 1)
            idx_split = idx_zero_diff(i_zero) + 1;
        else
            fprintf('Duration even or unusual around %d, so split with prior number\n', idx_zero_diff(i_zero));
            idx_split = idx_zero_diff(i_zero) - 1;
        end
        temp_val = diff_ts_frame(idx_split);
        diff_ts_frame(idx_split) = temp_val / 2;
        diff_ts_frame(idx_zero_diff(i_zero)) = temp_val / 2;
    end
    tbl_feature.Velocity = [NaN; distance ./ diff_ts_frame];  % in units of pixels / sec;
    % velocity = distance ./ seconds(diff(tbl_sub.dts_frame{i_row}));  % in units of pixels / sec
    
    % % Plot velocity over time
    % plot(dts_frame(2:end), velocity);
    % axis tight;
    % % Plot dark gray underneath where night
    % hours_lightsoff = [9 21];
    % mask_lightsoff = [0; hours_lightsoff(1) <= hour(dts_frame) & hour(dts_frame) < hours_lightsoff(2)];
    % dt_on = dts_frame(diff(mask_lightsoff) == 1);
    % dt_off = dts_frame(diff(mask_lightsoff) == -1);
    % if numel(dt_off) < numel(dt_on)
    %     dt_off(end+1) = dts_frame(end);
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
    str_part = {'FoodHopperN', 'FoodHopperS'};
    [FoodHopper_x, FoodHopper_y] = DlcJointPoint(tbl_dlc, str_part, p_thresh);
    str_part = {'Nosetip', 'EyeR', 'EyeL', 'EaroutsideR', 'EaroutsideL', 'Neck'};
    [MouseHead_x, MouseHead_y] = DlcJointPoint(tbl_dlc, str_part, p_thresh);
    str_part = {'Nosetip'};
    [Nosetip_x, Nosetip_y] = DlcJointPoint(tbl_dlc, str_part, p_thresh);
    % Calculate feeding based on distance
    dist_head_hopper = ( (MouseHead_x - FoodHopper_x) .^ 2 + (MouseHead_y - FoodHopper_y) .^ 2) .^ 0.5;
    dist_nosetip_hopper_x = Nosetip_x - FoodHopper_x;
    tbl_feature.Feeding = dist_head_hopper < 65 & dist_nosetip_hopper_x < 10;
    
    % Calculate distance of mouse to: water spout
    % Calculate distance of mouse (head and nose tip) to: Water Spout
    % Threshold is the mouse <x # of pixels from Water Spout
    % Find Water Spout
    str_part = {'WaterSpoutTip'};
    [WaterSpoutTip_x, WaterSpoutTip_y] = DlcJointPoint(tbl_dlc, str_part, p_thresh);
    % Calculate distance
    dist_head_water_spout = ( (MouseHead_x - WaterSpoutTip_x) .^ 2 + (MouseHead_y - WaterSpoutTip_y) .^ 2) .^ 0.5;
    dist_nosetip_water_spout = ( (Nosetip_x - WaterSpoutTip_x) .^ 2 + (Nosetip_y - WaterSpoutTip_y) .^ 2) .^ 0.5;
    tbl_feature.Drinking = dist_head_water_spout < 20 & dist_nosetip_water_spout < 10;
    
    % Nestlet Presence
    % Extract x and y coordinates for the NestletSquareCenter joint
    p_thresh_nest = 0.5;
    str_part = {'NestletSquareCenter'};
    [NestletSquareCenter_x, NestletSquareCenter_y, ~, part_mean_likelihood] = DlcJointPoint(tbl_dlc, str_part, p_thresh_nest);
    % Create a mask to identify frames where the nestlest is present
    tbl_feature.NestletPresent = ~isnan(NestletSquareCenter_x);
    tbl_feature.NestletLikelihood = part_mean_likelihood;
    tbl_feature.Nestlet_x = NestletSquareCenter_x;
    tbl_feature.Nestlet_y = NestletSquareCenter_y;
    distance = (diff(NestletSquareCenter_x).^2 + diff(NestletSquareCenter_y).^2) .^ 0.5;  % in units of pixels
    tbl_feature.NestletVelocity = [NaN; distance ./ diff_ts_frame];  % in units of pixels / sec;
    % Once Nestlet disappears it should not return, so mask out the rest of the record
    temp_smooth = movmean(tbl_feature.NestletLikelihood, 30*seconds(minutes(120))); % 30 = fps
    thresh_likelihood = 0.05;
    idx_gone = find(temp_smooth < thresh_likelihood, 1);
    tbl_feature.NestletPresentMasked = tbl_feature.NestletPresent;
    tbl_feature.NestletPresentMasked(idx_gone:end) = false; % should stay logical, not NaN for when gone
    tbl_feature.NestletVelocityMasked = tbl_feature.NestletVelocity;
    tbl_feature.NestletVelocityMasked(idx_gone:end) = NaN;

    % Nestlet Interaction
    % Calculate distance between the NestletSquareCenter and mouse head joints
    dist_head_nestlet_square_center = ( (MouseHead_x - NestletSquareCenter_x) .^ 2 + (MouseHead_y - NestletSquareCenter_y) .^ 2) .^ 0.5;
    % Calculate distance between the Nosetip and NestletSquareCenter in the x-direction
    dist_nosetip_nestlet_square_center_x = Nosetip_x - NestletSquareCenter_x;
    % Create a mask to identify frames where the mouse head is within 20 units of the NestletSquareCenter and the Nosetip is within 10 units of the NestletSquareCenter in the x-direction
    tbl_feature.TouchNestlet = dist_head_nestlet_square_center < 45 & dist_nosetip_nestlet_square_center_x < 25;
    tbl_feature.TouchNestletMasked = double(tbl_feature.TouchNestlet); % so as to be able to have NaN
    tbl_feature.TouchNestletMasked(idx_gone:end) = NaN; 

    % Distance to Nestlet
    tbl_feature.DistHeadToNestlet = dist_head_nestlet_square_center;
    tbl_feature.DistHeadToNestletMasked = tbl_feature.DistHeadToNestlet;
    tbl_feature.DistHeadToNestletMasked(idx_gone:end) = NaN;

    % Nesting: When is nest made?
    % Define the nest points
    nest_points = {'NestN_', 'NestNE_', 'NestE_', 'NestSE_', 'NestS_', 'NestSW_', 'NestW_', 'NestNW_'}; % need underscore to make sure NestN does not equal NestN & NestNW, etc
    [Nest_x, Nest_y, num_valid_parts, part_mean_likelihood] = DlcJointPoint(tbl_dlc, nest_points, p_thresh_nest);
    % Create a mask to identify frames where the nestlest is present
    tbl_feature.NestPresent = ~isnan(Nest_x);
    tbl_feature.NestPresentNumPoint= num_valid_parts;
    tbl_feature.NestLikelihood = part_mean_likelihood;

    % Nesting: is the mouse on/in the nest?
    % Nesting: is the mouse building the nest?
    % Calculate the distance between the mouse head and the nest points
    dist_head_nest = sqrt((MouseHead_x - Nest_x).^2 + (MouseHead_y - Nest_y).^2);
    % Calculate the x-distance between the nosetip and the nest points
    dist_nosetip_nest_x = Nosetip_x - Nest_x;
    % Calculate the 'Nest Interaction' feature
    tbl_feature.TouchNest = (dist_head_nest < 65) & (dist_nosetip_nest_x < 10);

    % Distance to Nestlet
    tbl_feature.DistHeadToNest = dist_head_nest;
    tbl_feature.DistBodyToNest = sqrt((tbl_feature.MouseCenter_x - Nest_x).^2 + (tbl_feature.MouseCenter_y - Nest_y).^2);

    % Commented out since these features are not used or validated yet
    % 'NestCircle_x', 'NestCircle_y', 'NestCircleDiam', 'NestCircleArea', ...
    % % NestArea extraction: Circle method
    % % Extract x and y coordinates of nest points
    % nest_x = nan(size(tbl_dlc, 1), numel(nest_points));
    % nest_y = nan(size(tbl_dlc, 1), numel(nest_points));
    % for i_col = 1:numel(nest_points)
    %     [nest_x(:, i_col), nest_y(:, i_col)] = DlcJointPoint(tbl_dlc, nest_points{i_col}, p_thresh);
    % end
    % NestCircle_x = nan(size(tbl_dlc, 1), 1);
    % NestCircle_y = nan(size(tbl_dlc, 1), 1);
    % NestCircle_r = nan(size(tbl_dlc, 1), 1);
    % parfor i_frame = 1:numel(NestCircle_r)
    %     temp_data = [nest_x(i_frame, :); nest_y(i_frame, :)];
    %     mask_notnan = ~isnan(temp_data);
    %     if sum(mask_notnan(1, :)) >= 3 % At least n points required to compute fit
    %         par = fit_circle_TaubinSVD([temp_data(1, mask_notnan(1, :)); temp_data(2, mask_notnan(2, :))]');
    %         if numel(par) == 3
    %             NestCircle_x(i_frame) = par(1);
    %             NestCircle_y(i_frame) = par(2);
    %             NestCircle_r(i_frame) = par(3);
    %         end
    %     end
    % end
    % tbl_feature.NestCircle_x = NestCircle_x;
    % tbl_feature.NestCircle_y = NestCircle_y;
    % distance = (diff(NestCircle_x).^2 + diff(NestCircle_y).^2) .^ 0.5;  % in units of pixels
    % tbl_feature.NestVelocity = [NaN; distance ./ seconds(diff(tbl_feature.dts_frame))];  % in units of pixels / sec;
    % tbl_feature.NestCircleDiam = NestCircle_r * 2;
    % tbl_feature.NestCircleArea = pi * (tbl_feature.NestCircleDiam/2).^2;
    % 
    % % NestArea extraction: Ellipse method
    % % Extract x and y coordinates of nest points
    % nest_max_diam = nan(size(tbl_dlc, 1), 1);
    % nest_a_diam = nan(size(tbl_dlc, 1), 1);
    % nest_b_diam = nan(size(tbl_dlc, 1), 1);
    % parfor i_frame = 1:size(tbl_dlc, 1)
    %     temp_data = [nest_x(i_frame, :); nest_y(i_frame, :)];
    %     mask_notnan = ~isnan(temp_data);
    %     if sum(mask_notnan(1, :)) >= 5 % At least n points required to compute fit
    %         ellipse_t = fit_ellipse(temp_data(1, mask_notnan(1, :)), temp_data(2, mask_notnan(2, :)));
    %         if numel(ellipse_t.long_axis) && ~isnan(ellipse_t.long_axis)
    %             nest_max_diam(i_frame) = ellipse_t.long_axis;
    %             nest_a_diam(i_frame) = ellipse_t.X0;
    %             nest_b_diam(i_frame) = ellipse_t.Y0;
    %         end
    %     end
    % end
    % % Calculate the area of the ellipses
    % tbl_feature.NestEllipseMaxDiam = nest_max_diam;
    % tbl_feature.NestEllipseArea = pi * nest_a_diam .* nest_b_diam;

    % Rearing: When is mouse rearing: 
    % Head out of frame but lower body still in frame, esp at edge
    % Or head in frame but lower body not: standing up in center
    str_part = {'CenterR', 'CenterC', 'CenterL', 'ThighR', 'ThighL', 'TailBase'};
    [MouseBody_x, MouseBody_y] = DlcJointPoint(tbl_dlc, str_part, p_thresh);
    str_part = {'Nosetip', 'EyeR', 'EyeL', 'EarinsideR', 'EarinsideL', 'EaroutsideR', 'EaroutsideL'};
    [MouseFace_x, MouseFacey_y, num_valid_face_parts] = DlcJointPoint(tbl_dlc, str_part, p_thresh);
    mask_face = num_valid_face_parts >= numel(str_part) - 1;
    % Mask Rear
    tbl_feature.Rearing = (isnan(MouseFace_x) & ~isnan(MouseBody_x)) | ...
                           (~isnan(MouseFacey_y) & isnan(MouseBody_y)) | ...
                           mask_face;

    % Grooming: When grooming?

    % Save individual sessions, process one by one to extract features in next function
    if numel(tbl_feature)
        dir_save = fullfile(camus_dir.data_parent, 'Summary');
        fprintf('Saving as %s in %s...\n', file_merge_feature, dir_save);
        tbl_file = tbl_sub(i_row, :);
        save(fullfile(dir_save, file_merge_feature), 'tbl_file', 'tbl_feature', 'hour_limit', '-mat', '-v7.3');
    end
end
