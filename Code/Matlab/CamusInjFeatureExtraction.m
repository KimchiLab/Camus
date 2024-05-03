%% PATHs: Go to script/code folder (vs temporarily add to path)
cd(fileparts(matlab.desktop.editor.getActiveFilename)); % Go to script directory/folder
camus_dir = CamusDir();

%% Set Parameters for which Sessions to Analyze
% name_lightdark = {}; % For all leave empty
% name_lightdark = {'Dark', 'Light'};
 name_lightdark = {'Dark'};
% name_lightdark = {'Light'};

 name_substance = {}; % For all leave empty
% name_substance = {'Sal', 'Scop', 'LPS', 'None'};
% name_substance = {'None'};
% name_substance = {'Sal'};

name_mouse = {}; % For all mice leave empty
% name_mouse = {'K0145'};


name_sex = {}; % For all mice leave empty

name_genotype = {}; % For all mice leave empty
% name_genotype = {'WT'};

% Age limits in months [min max]
age_limit_mo = [8 inf]; % For all mice leave empty or from -inf to inf, otherwise specify as number of months, e.g. = 8
% age_limit_mo = [-inf inf]; % For all mice leave empty or from -inf to inf, otherwise specify as number of months, e.g. = 8
% age_limit_mo = [8 inf];

% Dose limits in mg/kg [min max]
dose_limit_mg_kg = [0.5 inf]; % For all mice leave empty, otherwise specify as doses of interest by mix and max

% Time for analysis in units of hours surrounding injections, currently assuming integers below
hour_pre = -1;
% hour_post = 1;
% hour_post = 24;
hour_post = 72; 

%% Based on above parameters, identify injections and video files
[tbl_sub, tbl_inj] = CamusIdentifyInjections(camus_dir.spreadsheet, name_substance, name_lightdark, name_mouse, name_sex, name_genotype);

%% Begin analysis of DLC data by merged session 
% to extract usable features/data, e.g. velocity over frames/time
t_row = TimeCounter(size(tbl_sub, 1), 1, 'Row');
for i_row = 1:size(tbl_sub, 1)
    % Load relevant dlc merged data
    dir_summary = fullfile(camus_dir.data_parent, 'Summary');
    str_substance = tbl_sub.Substance{i_row};
    str_substance = matlab.lang.makeValidName(str_substance); % remove invalid char
    file_dlc = sprintf('CamusDlcMerge_%s_%s_%s_From%d_To%d.mat', tbl_sub.MouseID{i_row}, str_substance, datetime(tbl_sub.DateInj(i_row), 'Format', 'yyyyMMdd'), hour_pre, hour_post);

    fullfile_dlc = fullfile(dir_summary, file_dlc);
    if exist(fullfile_dlc, 'file')
        load(fullfile_dlc, 'tbl_dlc', 'tbl_file');
        if numel(tbl_file.dts_frame{:}) ~= size(tbl_dlc, 1)
            fprintf('!!! Mismatch frame timestamps (%d) and frame DLC eval (%d), skipping !!!\n', numel(tbl_file.dts_frame{:}), size(tbl_dlc, 1));
            continue;
        end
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
    str_part = {'Nosetip', 'EyeR', 'EyeL', 'EaroutsideR', 'EaroutsideL', 'Neck', 'CenterR', 'CenterC', 'CenterL', 'ThighR', 'ThighL', 'TailBase'};
    [MouseCenter_x, MouseCenter_y] = DlcJointPoint(tbl_dlc, str_part, p_thresh);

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
    dts_frame = tbl_file.dts_frame{1}(:); % There should only be 1 row in this table
    distance = (diff(MouseCenter_x).^2 + diff(MouseCenter_y).^2) .^ 0.5;  % in units of pixels
    velocity = distance ./ seconds(diff(dts_frame));  % in units of pixels / sec;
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
    mask_food = dist_head_hopper < 20 & dist_nosetip_hopper_x < 10;

    % Calculate distance of mouse to: water spout
    % Calculate distance of mouse (head and nose tip) to: Water Spout
    % Threshold is the mouse <x # of pixels from Water Spout
    % Find Water Spout
    str_part = {'WaterSpoutTip'};
    [WaterSpoutTip_x, WaterSpoutTip_y] = DlcJointPoint(tbl_dlc, str_part, p_thresh);
    str_part = {'Nosetip', 'EyeR', 'EyeL', 'EaroutsideR', 'EaroutsideL', 'Neck'};
    [MouseHead_x, MouseHead_y] = DlcJointPoint(tbl_dlc, str_part, p_thresh);
    % Calculate distance based on distance
    dist_head_water_spout = ( (MouseHead_x - WaterSpoutTip_x) .^ 2 + (MouseHead_y - WaterSpoutTip_y) .^ 2) .^ 0.5;
    dist_nosetip_water_spout_x = Nosetip_x - WaterSpoutTip_x;
    mask_water_spout = dist_head_water_spout < 20 & dist_nosetip_water_spout_x < 10;

    % Nesting: When is nest made?
    % Nesting: is the mouse on/in the nest?
    % Nesting: is the mouse building the nest?

    % Nestlet Interaction
    % Extract x and y coordinates for the NestletSquareCenter joint
    str_part = {'NestletSquareCenter'};
    [NestletSquareCenter_x, NestletSquareCenter_y] = DlcJointPoint(tbl_dlc, str_part, p_thresh);
    % Extract x and y coordinates for the mouse head joints
    str_part = {'Nosetip', 'EyeR', 'EyeL', 'EaroutsideR', 'EaroutsideL', 'Neck'}; %Assuming mouse uses front half of the body to make interact with the nestlet 
    [MouseHead_x, MouseHead_y] = DlcJointPoint(tbl_dlc, str_part, p_thresh);
    % Calculate distance between the NestletSquareCenter and mouse head joints
    dist_head_nestlet_square_center = ( (MouseHead_x - NestletSquareCenter_x) .^ 2 + (MouseHead_y - NestletSquareCenter_y) .^ 2) .^ 0.5;
    % Calculate distance between the Nosetip and NestletSquareCenter in the x-direction
    dist_nosetip_nestlet_square_center_x = Nosetip_x - NestletSquareCenter_x;
    % Create a mask to identify frames where the mouse head is within 20 units of the NestletSquareCenter and the Nosetip is within 10 units of the NestletSquareCenter in the x-direction
    mask_nestlet_square_center = dist_head_nestlet_square_center < 45 & dist_nosetip_nestlet_square_center_x < 25;
    
    % Rearing: When is mouse rearing: 
    % Head out of frame but lower body still in frame, esp at edge
    % Or head in frame but lower body not: standing up in center
    %str_part = {'CenterR', 'CenterC', 'CenterL', 'ThighR', 'ThighL', 'TailBase'};
    %[MouseBody_x, MouseBody_y] = DlcJointPoint(tbl_dlc, str_part, p_thresh);
    %str_part = {'Nosetip', 'EyeR', 'EyeL', 'EarinsideR', 'EarinsideL', 'EaroutsideR', 'EaroutsideL'};
    %[MouseFace_x, MouseFacey_y, num_valid_face_parts] = DlcJointPoint(tbl_dlc, str_part, p_thresh);
    %mask_face = num_valid_face_parts >= numel(str_part) - 1;
    % Mask Rear
   % mask_rear = (isnan(MouseHead_x) & ~isnan(MouseBody_x)) | ...
              %  (~isnan(MouseHead_x) & isnan(MouseBody_x)) | ...
              %  mask_face;

    % Grooming: When grooming?

    % Convert to binned values (histogram) over time
    dur_bin = minutes(1);
    dur_edges = hours(0):dur_bin:hours(hour_post);
    tbl_sub.dts_edges{i_row} = tbl_sub.dts_inj(i_row) + dur_edges;
    loc = discretize(dts_frame(2:end), tbl_sub.dts_edges{i_row});
    if numel(unique(loc(~isnan(loc)))) < numel(tbl_sub.dts_edges{i_row})-1
        missing_bins = setdiff(1:numel(tbl_sub.dts_edges{i_row})-1, unique(loc(~isnan(loc))));
        temp_add = numel(missing_bins);
        loc(end + (1:temp_add)) = missing_bins;
        velocity(end + (1:temp_add)) = NaN; 
       % mask_rear(end + (1:temp_add)) = NaN; 
        mask_food(end + (1:temp_add)) = false; 
        mask_water_spout(end + (1:temp_add)) = false;
        mask_rear = double(mask_rear); % Only single & double support NaN, not logical or int types
        mask_rear(end + (1:temp_add)) = NaN; 
        mask_food = double(mask_food); % Only single & double support NaN, not logical or int types
        mask_food(end + (1:temp_add)) = NaN; 

    end
    if numel(mask_food) == numel(loc) + 1
        mask_food = mask_food(2:end);
    end
      if numel(mask_water_spout) == numel(loc) + 1
        mask_water_spout = mask_water_spout(2:end);
    end
   % if numel(mask_rear) == numel(loc) + 1
      %  mask_rear = mask_rear(2:end);
   % end
   if numel(mask_nestlet_square_center) == numel(loc) + 1
        mask_nestlet_square_center = mask_nestlet_square_center(2:end);
    end
    tbl_sub.velocity_binned{i_row} = splitapply(@nanmean, velocity, findgroups(loc));
  %  tbl_sub.rear_binned{i_row} = splitapply(@nanmean, mask_rear, findgroups(loc));
    tbl_sub.food_binned{i_row} = splitapply(@nanmean, mask_food, findgroups(loc));
    tbl_sub.water_spout_binned{i_row} = splitapply(@nanmean, mask_water_spout, findgroups(loc));
    tbl_sub.nestlet_square_center_binned{i_row} = splitapply(@nanmean, mask_nestlet_square_center, findgroups(loc));

    % % Plot binned data
    % plot(tbl_sub.dts_edges{i_row}(2:end), tbl_sub.velocity_binned{i_row})
    % plot(tbl_sub.dts_edges{i_row}(2:end), tbl_sub.rear_binned{i_row})
    % plot(tbl_sub.dts_edges{i_row}(2:end), tbl_sub.food_binned{i_row})
    % axis tight;

    % Update timer
    t_row = t_row.UpdateStep;
end

% %% Save combined data w/Vel
file_save = sprintf('DbCamusInjPreprocessFeatures-%s.mat', DateTimestamp());
dir_summary = fullfile(camus_dir.data_parent, 'Summary');
tic;
fprintf('Saving as %s in %s...\n', file_save, dir_summary);
save(fullfile(dir_summary, file_save), '-mat', '-v7.3');
fprintf('Done %.1f sec\n', toc);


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

