%% PATHs: Go to script/code folder (vs temporarily add to path)
cd(fileparts(matlab.desktop.editor.getActiveFilename)); % Go to script directory/folder
camus_dir = CamusDir();

%% Set Parameters for which Sessions to Analyze
name_lightdark = {}; % For all leave empty
% name_lightdark = {'Dark', 'Light'};
% name_lightdark = {'Dark'};
% name_lightdark = {'Light'};

% name_substance = {}; % For all leave empty
% name_substance = {'Sal', 'Scop', 'LPS', 'None'};
name_substance = {'None'};
% name_substance = {'Sal', 'Scop'};

name_mouse = {}; % For all mice leave empty
% name_mouse = {'3452'};

name_sex = {}; % For all mice leave empty

name_genotype = {}; % For all mice leave empty
% name_genotype = {'WT'};

% Age limits in months [min max]
age_limit_mo = []; % For all mice leave empty or from -inf to inf, otherwise specify as number of months, e.g. = 8
% age_limit_mo = [-inf inf]; % For all mice leave empty or from -inf to inf, otherwise specify as number of months, e.g. = 8
% age_limit_mo = [8 inf];

% Dose limits in mg/kg [min max]
dose_limit_mg_kg = [-inf inf]; % For all mice leave empty, otherwise specify as doses of interest by mix and max

% Time for analysis in units of hours surrounding injections, currently assuming integers below
hour_limit = [-1 72];

%% Based on above parameters, identify injections and video files
[tbl_sub, tbl_inj] = CamusIdentifyInjections(camus_dir.spreadsheet, name_substance, name_lightdark, name_mouse, name_sex, name_genotype);

%% Begin analysis of DLC data to extract usable features/data, e.g. velocity over frames/time
t_row = TimeCounter(size(tbl_sub, 1), 1, 'Camus Inj Row');
for i_row = 1:size(tbl_sub, 1)
    [tbl_file, tbl_feature] = CamusInjFeatureExtraction(camus_dir, tbl_sub(i_row, :), hour_limit);

    % Convert to binned values (histogram) over time
    dur_bin = minutes(1);
    dur_edges = hours(0):dur_bin:hours(hour_limit(2));
    tbl_sub.dts_edges{i_row} = tbl_sub.dts_inj(i_row) + dur_edges;
    loc = discretize(dts_frame(2:end), tbl_sub.dts_edges{i_row});
    if numel(unique(loc(~isnan(loc)))) < numel(tbl_sub.dts_edges{i_row})-1
        missing_bins = setdiff(1:numel(tbl_sub.dts_edges{i_row})-1, unique(loc(~isnan(loc))));
        temp_add = numel(missing_bins);
        loc(end + (1:temp_add)) = missing_bins;
        velocity(end + (1:temp_add)) = NaN; 
        mask_rear = double(mask_rear); % Only single & double support NaN, not logical or int types
        mask_rear(end + (1:temp_add)) = NaN; 
        mask_food = double(mask_food); % Only single & double support NaN, not logical or int types
        mask_food(end + (1:temp_add)) = NaN; 
        mask_water_spout = double(mask_water_spout); % Only single & double support NaN, not logical or int types
        mask_water_spout(end + (1:temp_add)) = NaN; 
        mask_nestlet_square_center = double(mask_nestlet_square_center); % Only single & double support NaN, not logical or int types
        mask_nestlet_square_center(end + (1:temp_add)) = NaN; 
    end
    if numel(mask_food) == numel(loc) + 1
        mask_food = mask_food(2:end);
    end
    if numel(mask_rear) == numel(loc) + 1
        mask_rear = mask_rear(2:end);
    end
    if numel(mask_water_spout) == numel(loc) + 1
        mask_water_spout = mask_water_spout(2:end);
    end
    if numel(mask_nestlet_square_center) == numel(loc) + 1
        mask_nestlet_square_center = mask_nestlet_square_center(2:end);
    end
    tbl_sub.velocity_binned{i_row} = splitapply(@nanmean, velocity, findgroups(loc));
    tbl_sub.rear_binned{i_row} = splitapply(@nanmean, mask_rear, findgroups(loc));
    tbl_sub.food_binned{i_row} = splitapply(@nanmean, mask_food, findgroups(loc));
    tbl_sub.water_binned{i_row} = splitapply(@nanmean, mask_water_spout, findgroups(loc));
    tbl_sub.nestlet_interact_binned{i_row} = splitapply(@nanmean, mask_nestlet_square_center, findgroups(loc));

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

